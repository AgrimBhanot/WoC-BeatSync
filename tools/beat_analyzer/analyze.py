#!/usr/bin/env python3
"""BeatSync beat analyzer.

Turns an audio file into a rhythm-game chart: beats, downbeats, and notes that
land on what you actually hear (drum hits, melody notes, chord stabs), snapped
to the song's beat grid the way hand-made charts in games like Magic Tiles are.

Usage:
    python analyze.py song.mp3 song.chart.json

How it works:
1. Beat tracking. Uses "Beat This!" (a neural beat tracker, much more accurate)
   if it is installed, otherwise librosa's dynamic-programming beat tracker. The
   beat grid is then nudged so beats sit on the actual drum attacks.
2. Onset detection. SuperFlux-style spectral flux finds every attack (a note
   or hit starting). Each onset gets a strength relative to the loudness of the
   surrounding few seconds, so quiet verses still get notes.
3. Quantisation. Onsets are snapped to the beat grid (beats, 8ths, 16ths and
   triplets). Each note remembers how "important" its grid position is.
4. Lanes and holds. The lane (low/high) follows the melody: a note whose pitch
   centre is higher than the previous note goes up. Long sustained notes with
   nothing else happening become hold notes.
5. Difficulty charts. easy/medium/hard each pick a subset of notes with a minimum
   spacing, preferring strong notes on strong beats.

The output is JSON; see build_chart() for the format.
"""
from __future__ import annotations

import argparse
import json
import math
import os
import sys
import time
import warnings

import numpy as np

warnings.filterwarnings("ignore")

SR = 22050
HOP = 256
FRAME_TIME = HOP / SR
# The spectral-flux peak comes ~23 ms after the real attack (measured on
# synthetic songs with known hit times). Subtracted from every detected time.
ONSET_LATENCY = 0.023

# Per difficulty: which grid levels may hold notes, the minimum time between
# notes, how strong a note must be, whether hold notes are kept, and the most
# notes per second on average (the strongest notes win).
DIFFICULTIES = {
    "easy":   {"max_level": 1, "min_gap": 0.42, "min_strength": 0.30, "holds": True, "max_rate": 1.1},
    "medium": {"max_level": 2, "min_gap": 0.26, "min_strength": 0.22, "holds": True, "max_rate": 2.0},
    "hard":   {"max_level": 3, "min_gap": 0.14, "min_strength": 0.12, "holds": True, "max_rate": 3.6},
}

# Grid positions inside one beat and their level (0 = on the beat, 1 = 8th note,
# 2 = 16th note, 3 = triplet). Lower levels are kept on easier difficulties.
GRID = [(0.0, 0), (0.5, 1), (0.25, 2), (0.75, 2), (1 / 3, 3), (2 / 3, 3)]


def log(msg: str) -> None:
    print(msg, file=sys.stderr, flush=True)


# --------------------------------------------------------------------------- beats
def track_beats(y: np.ndarray, path: str, onset_env: np.ndarray, strong_onsets: np.ndarray):
    """Returns (beats, downbeats, tracker_name). Times in seconds."""
    try:
        from beat_this.inference import File2Beats  # type: ignore

        import torch  # type: ignore

        device = "cuda" if torch.cuda.is_available() else "cpu"
        beats, downbeats = File2Beats(checkpoint_path="final0", device=device, dbn=False)(path)
        beats = np.asarray(beats, dtype=float)
        downbeats = np.asarray(downbeats, dtype=float)
        if len(beats) > 8:
            return beats, downbeats, "beat_this"
    except Exception as exc:  # not installed or failed: fall back to librosa
        if not isinstance(exc, ImportError):
            log(f"Beat This! failed ({exc}), using librosa")

    return librosa_beats(onset_env, strong_onsets), None, "librosa"


def grid_fit(beats: np.ndarray, onsets: np.ndarray, tol: float = 0.035) -> float:
    """How well a beat grid explains the strong attacks: F-measure between the
    8th-note grid of the beats and the attacks. The right tempo scores highest;
    double tempo loses precision, half or 2/3 tempo loses recall."""
    if len(beats) < 4 or len(onsets) == 0:
        return 0.0
    halves = beats[:-1] + np.diff(beats) / 2
    grid = np.sort(np.concatenate([beats, halves]))
    lo, hi = onsets.min() - tol, onsets.max() + tol
    grid = grid[(grid >= lo) & (grid <= hi)]
    if len(grid) == 0:
        return 0.0
    near_grid = np.abs(onsets[:, None] - grid[None, :]).min(axis=1) <= tol
    near_onset = np.abs(grid[:, None] - onsets[None, :]).min(axis=1) <= tol
    recall, precision = near_grid.mean(), near_onset.mean()
    return 2 * precision * recall / (precision + recall + 1e-9)


def librosa_beats(onset_env: np.ndarray, strong_onsets: np.ndarray) -> np.ndarray:
    """librosa's beat tracker often locks onto 1/2x, 2x or 2/3x the real tempo.
    Run it with several starting tempos and keep the grid that fits best."""
    import librosa

    best, best_score = None, -1.0
    for start_bpm in (75, 90, 105, 120, 135, 150, 170):
        _, beats = librosa.beat.beat_track(
            onset_envelope=onset_env, sr=SR, hop_length=HOP, units="time",
            start_bpm=start_bpm, tightness=120, trim=False,
        )
        beats = np.asarray(beats, dtype=float)
        if len(beats) < 8:
            continue
        bpm = 60.0 / float(np.median(np.diff(beats)))
        # mild preference for common game tempos (80-160 BPM)
        prior = math.exp(-0.5 * (math.log2(bpm / 120.0) / 0.9) ** 2)
        score = grid_fit(beats, strong_onsets) * (0.85 + 0.15 * prior)
        if score > best_score:
            best, best_score = beats, score
    return prefer_playable_tempo(best, strong_onsets)


def prefer_playable_tempo(beats: np.ndarray, strong_onsets: np.ndarray) -> np.ndarray:
    """Slow songs are often tracked at half the tempo people tap along to (and
    very fast ones at double). If the doubled/halved grid fits the attacks
    almost as well, use it: the beat then matches what the player feels."""
    bpm = 60.0 / float(np.median(np.diff(beats)))
    fit = grid_fit(beats, strong_onsets)
    if bpm < 90:
        doubled = np.sort(np.concatenate([beats, beats[:-1] + np.diff(beats) / 2]))
        if grid_fit(doubled, strong_onsets) >= 0.8 * fit:
            return doubled
    elif bpm > 180:
        halved = beats[::2]
        if grid_fit(halved, strong_onsets) >= 0.9 * fit:
            return halved
    return beats


def align_beats_to_onsets(beats: np.ndarray, onset_times: np.ndarray) -> np.ndarray:
    """Shifts the whole beat grid by the median distance to the nearest attack,
    then moves each beat onto an attack if one is very close."""
    if len(onset_times) == 0 or len(beats) == 0:
        return beats
    idx = np.clip(np.searchsorted(onset_times, beats), 1, len(onset_times) - 1)
    prev, nxt = onset_times[idx - 1], onset_times[idx]
    nearest = np.where(np.abs(beats - prev) < np.abs(beats - nxt), prev, nxt)
    diff = nearest - beats
    close = np.abs(diff) < 0.07
    if close.sum() >= max(4, len(beats) // 5):
        beats = beats + float(np.median(diff[close]))
    # local touch-up: snap individual beats that are within 25 ms of an attack
    idx = np.clip(np.searchsorted(onset_times, beats), 1, len(onset_times) - 1)
    prev, nxt = onset_times[idx - 1], onset_times[idx]
    nearest = np.where(np.abs(beats - prev) < np.abs(beats - nxt), prev, nxt)
    snap = np.abs(nearest - beats) < 0.025
    beats = np.where(snap, nearest, beats)
    return np.maximum.accumulate(beats)


def regularize_beats(beats: np.ndarray, duration: float) -> np.ndarray:
    """Fills small holes in the beat sequence and extends it to the whole song."""
    if len(beats) < 4:
        return beats
    ibi = np.diff(beats)
    med = float(np.median(ibi))
    out = [beats[0]]
    for b in beats[1:]:
        gap = b - out[-1]
        n = int(round(gap / med))
        if n >= 2:  # missing beats: fill evenly
            start, step = out[-1], gap / n
            out.extend(start + k * step for k in range(1, n))
        if b - out[-1] > med * 0.5:
            out.append(b)
    beats = np.array(out)
    # extend before the first and after the last beat
    head = []
    t = beats[0] - med
    while t > 0:
        head.append(t)
        t -= med
    tail = []
    t = beats[-1] + med
    while t < duration:
        tail.append(t)
        t += med
    return np.concatenate([np.array(head[::-1]), beats, np.array(tail)])


def estimate_downbeats(beats: np.ndarray, low_env: np.ndarray, beats_per_bar: int = 4) -> np.ndarray:
    """Picks the bar phase whose beats have the most bass/kick energy."""
    frames = np.clip((beats / FRAME_TIME).astype(int), 0, len(low_env) - 1)
    energy = low_env[frames]
    scores = [energy[p::beats_per_bar].mean() if len(energy[p::beats_per_bar]) else 0 for p in range(beats_per_bar)]
    phase = int(np.argmax(scores))
    return beats[phase::beats_per_bar]


# -------------------------------------------------------------------------- onsets
def detect_onsets(y: np.ndarray):
    """SuperFlux onset envelope + peaks. Returns (env, onset_times, low_env)."""
    import librosa

    mel = librosa.feature.melspectrogram(y=y, sr=SR, n_fft=2048, hop_length=HOP, n_mels=138, fmin=27.5, fmax=16000)
    log_mel = librosa.power_to_db(mel, ref=np.max)
    env = librosa.onset.onset_strength(S=log_mel, sr=SR, hop_length=HOP, lag=2, max_size=3)
    low_env = librosa.onset.onset_strength(S=log_mel[:20], sr=SR, hop_length=HOP, lag=2, max_size=3)
    peaks = librosa.onset.onset_detect(
        onset_envelope=env, sr=SR, hop_length=HOP, units="frames",
        pre_max=3, post_max=3, pre_avg=10, post_avg=10, delta=0.05, wait=4,
    )
    return env, peaks, low_env


def local_strength(env: np.ndarray, frames: np.ndarray, window_s: float = 4.0) -> np.ndarray:
    """Strength of each peak relative to the loudest attacks nearby (0..1)."""
    if len(frames) == 0:
        return np.zeros(0)
    vals = env[frames]
    half = int(window_s / FRAME_TIME / 2)
    glob = np.percentile(vals, 95) or 1.0
    out = np.empty(len(frames))
    for i, f in enumerate(frames):
        lo, hi = max(0, f - half), min(len(env), f + half)
        local = np.percentile(env[lo:hi], 98) or glob
        out[i] = 0.65 * vals[i] / local + 0.35 * vals[i] / glob
    return np.clip(out, 0, 1)


# ------------------------------------------------------------------------- the grid
def build_grid(beats: np.ndarray):
    """All grid positions (times) with their level and the local grid spacing."""
    times, levels, spacing = [], [], []
    for i in range(len(beats) - 1):
        b0, b1 = beats[i], beats[i + 1]
        d = b1 - b0
        for frac, lvl in GRID:
            times.append(b0 + frac * d)
            levels.append(lvl)
            spacing.append(d / 4 if lvl < 3 else d / 3)
    times.append(beats[-1])
    levels.append(0)
    spacing.append((beats[-1] - beats[-2]) / 4)
    order = np.argsort(times)
    return np.array(times)[order], np.array(levels)[order], np.array(spacing)[order]


def quantize(onset_times, strengths, grid_t, grid_l, grid_d):
    """Snaps onsets to the nearest grid point. Returns list of (time, level, strength)."""
    notes = {}
    for t, s in zip(onset_times, strengths):
        i = int(np.argmin(np.abs(grid_t - t)))
        tol = min(0.06, max(0.035, 0.35 * grid_d[i]))
        if abs(grid_t[i] - t) <= tol:
            key, time_, lvl = i, float(grid_t[i]), int(grid_l[i])
        elif s > 0.55:  # strong off-grid hit (syncopation, rubato): keep as is
            key, time_, lvl = ("raw", round(t, 3)), float(t), 2
        else:
            continue
        if key not in notes or notes[key][2] < s:
            notes[key] = (time_, lvl, float(s))
    return sorted(notes.values())


# -------------------------------------------------------------------- lanes, holds
def pitch_centres(y_harm: np.ndarray, times: np.ndarray) -> np.ndarray:
    import librosa

    cent = librosa.feature.spectral_centroid(y=y_harm, sr=SR, n_fft=2048, hop_length=HOP)[0]
    out = np.zeros(len(times))
    for i, t in enumerate(times):
        f = int((t + ONSET_LATENCY) / FRAME_TIME)
        seg = cent[f: f + max(2, int(0.06 / FRAME_TIME))]
        out[i] = float(np.median(seg)) if len(seg) else 0.0
    return out


def assign_lanes(times: np.ndarray, centres: np.ndarray) -> list[int]:
    """0 = low, 1 = high. Follows the melody contour; long runs in one lane
    are broken up so both keys get used."""
    lanes, prev_c, prev_l, run = [], None, 1, 0
    for t, c in zip(times, centres):
        if prev_c is None:
            lane = 0
        elif c > prev_c * 1.03:
            lane = 1
        elif c < prev_c * 0.97:
            lane = 0
        else:
            lane = prev_l
        run = run + 1 if lane == prev_l else 1
        if run > 4:
            lane, run = 1 - lane, 1
        lanes.append(lane)
        prev_c, prev_l = c, lane
    return lanes


def find_holds(y_harm, times, beats_interval):
    """Seconds each note is held (0 = tap). A note becomes a hold when its sound
    sustains for at least 1.5 beats and nothing else starts meanwhile."""
    import librosa

    rms = librosa.feature.rms(y=y_harm, frame_length=2048, hop_length=HOP)[0]
    holds = np.zeros(len(times))
    for i, t in enumerate(times):
        nxt = times[i + 1] if i + 1 < len(times) else t + 4.0
        room = nxt - t - 0.12
        if room < max(0.6, 1.5 * beats_interval):
            continue
        f0 = int((t + ONSET_LATENCY) / FRAME_TIME)
        level = rms[f0: f0 + 4].max() if f0 < len(rms) else 0
        if level <= 0:
            continue
        f1 = min(len(rms), int((t + room) / FRAME_TIME))
        seg = rms[f0:f1] >= 0.45 * level
        sustain = (np.argmin(seg) if not seg.all() else len(seg)) * FRAME_TIME
        if sustain >= max(0.5, 1.0 * beats_interval):
            # end the hold on a half beat
            half = beats_interval / 2
            holds[i] = max(half, round(sustain / half) * half)
            holds[i] = min(holds[i], room)
    return holds


def energy_per_beat(y: np.ndarray, beats: np.ndarray) -> list[float]:
    import librosa

    rms = librosa.feature.rms(y=y, frame_length=2048, hop_length=HOP)[0]
    vals = []
    for i in range(len(beats)):
        a = int(beats[i] / FRAME_TIME)
        b = int(beats[i + 1] / FRAME_TIME) if i + 1 < len(beats) else a + 10
        seg = rms[a:max(a + 1, b)]
        vals.append(float(seg.mean()) if len(seg) else 0.0)
    vals = np.array(vals)
    top = np.percentile(vals, 95) or 1.0
    return [round(float(v), 3) for v in np.clip(vals / top, 0, 1)]


# ------------------------------------------------------------------- difficulties
def chart_for(notes: list[dict], cfg: dict, duration: float) -> list[dict]:
    max_notes = int(cfg["max_rate"] * duration)
    cand = [n for n in notes if n["lvl"] <= cfg["max_level"] and n["s"] >= cfg["min_strength"]]
    # strongest first; on-beat notes get a bonus
    cand.sort(key=lambda n: n["s"] + 0.25 * (3 - n["lvl"]) / 3, reverse=True)
    taken: list[dict] = []
    times = []
    for n in cand:
        t = n["t"]
        end = t + (n["hold"] if cfg["holds"] else 0)
        ok = True
        for m in taken:
            m_end = m["t"] + (m["hold"] if cfg["holds"] else 0)
            if t < m_end + cfg["min_gap"] and m["t"] < end + cfg["min_gap"]:
                ok = False
                break
        if ok:
            taken.append(n)
            times.append(t)
            if len(taken) >= max_notes:
                break
    taken.sort(key=lambda n: n["t"])
    out = []
    for n in taken:
        out.append({"t": n["t"], "lane": n["lane"], "hold": n["hold"] if cfg["holds"] else 0.0, "s": n["s"]})
    return out


def build_chart(path: str) -> dict:
    """Analyses one file. Output format:
    {
      "version": 2, "file": "song.mp3", "duration": s, "tempo": bpm,
      "beats": [s, ...], "downbeats": [s, ...], "energy": [0..1 per beat],
      "notes": {"easy"|"medium"|"hard": [{"t": s, "lane": 0|1, "hold": s, "s": 0..1}, ...]},
      "analyzer": "beat_this" | "librosa"
    }
    """
    import librosa

    t0 = time.time()
    log(f"Loading {os.path.basename(path)}")
    y, _ = librosa.load(path, sr=SR, mono=True)
    duration = len(y) / SR
    log("Separating drums and melody")
    y_harm, y_perc = librosa.effects.hpss(y, margin=2.0)

    log("Finding attacks")
    env, peak_frames, low_env = detect_onsets(y)
    onset_times = librosa.frames_to_time(peak_frames, sr=SR, hop_length=HOP) - ONSET_LATENCY
    strengths = local_strength(env, peak_frames)

    log("Tracking beats")
    perc_env = librosa.onset.onset_strength(y=y_perc, sr=SR, hop_length=HOP, lag=2, max_size=3)
    strong = onset_times[strengths >= np.percentile(strengths, 60)] if len(strengths) else onset_times
    beats, downbeats, tracker = track_beats(y, path, perc_env, strong)
    if tracker == "librosa":
        beats = align_beats_to_onsets(beats - ONSET_LATENCY, onset_times)
    beats = regularize_beats(beats, duration)
    if downbeats is None or len(downbeats) < 2:
        downbeats = estimate_downbeats(beats, low_env)
    ibi = float(np.median(np.diff(beats)))
    tempo = 60.0 / ibi

    log("Placing notes on the beat grid")
    grid_t, grid_l, grid_d = build_grid(beats)
    q = quantize(onset_times, strengths, grid_t, grid_l, grid_d)
    q_times = np.array([n[0] for n in q])
    centres = pitch_centres(y_harm, q_times)
    lanes = assign_lanes(q_times, centres)
    holds = find_holds(y_harm, q_times, ibi)
    notes = [
        {"t": round(t, 3), "lvl": lvl, "s": round(s, 3), "lane": lane, "hold": round(float(h), 3)}
        for (t, lvl, s), lane, h in zip(q, lanes, holds)
    ]

    charts = {name: chart_for(notes, cfg, duration) for name, cfg in DIFFICULTIES.items()}
    log(
        f"Done in {time.time() - t0:.1f}s: {tempo:.1f} BPM, "
        + ", ".join(f"{k} {len(v)} notes" for k, v in charts.items())
        + f" ({tracker})"
    )
    return {
        "version": 2,
        "file": os.path.basename(path),
        "duration": round(duration, 3),
        "tempo": round(tempo, 2),
        "beats": [round(float(b), 3) for b in beats],
        "downbeats": [round(float(b), 3) for b in downbeats],
        "energy": energy_per_beat(y, beats),
        "notes": charts,
        "analyzer": tracker,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("audio", help="mp3/wav/ogg file")
    parser.add_argument("output", nargs="?", help="where to write the chart JSON (default: <audio>.chart.json)")
    args = parser.parse_args()
    out = args.output or os.path.splitext(args.audio)[0] + ".chart.json"
    try:
        chart = build_chart(args.audio)
    except Exception as exc:  # report a clean error for the game to show
        log(f"ERROR: {exc}")
        return 1
    with open(out, "w", encoding="utf-8") as f:
        json.dump(chart, f, separators=(",", ":"))
    print(out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
