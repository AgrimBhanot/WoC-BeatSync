# Beat analyzer

`analyze.py` turns a song into a chart for the game: the beat grid, downbeats,
loudness per beat, and notes for easy / medium / hard that sit on what you
actually hear (drum hits, melody notes, chord stabs), snapped to the beat grid.

## Setup (once)

- **Windows:** install Python 3.12 from python.org (tick "Add python.exe to PATH"),
  then double-click `setup_windows.bat`. It makes a `.venv` folder here with
  librosa installed. The game finds it automatically.
- **macOS / Linux:** `./setup.sh`

Optional, better beats on difficult songs: install the "Beat This!" neural beat
tracker into the same environment:
`.venv\Scripts\python.exe -m pip install -r requirements-neural.txt`
(Windows) or `.venv/bin/python -m pip install -r requirements-neural.txt`.

## How the game uses it

"+ ADD YOUR SONGS" on the song select screen copies the files you pick to the
game's `user://songs` folder and runs

    python analyze.py "<song>" "<song>.chart.json"

in the background (about 10 to 20 seconds per song). The game looks for Python in
this order: `tools/beat_analyzer/.venv`, then `py -3`, `python` and `python3`
on PATH, and uses the first one that can `import librosa`.

In an exported build, copy this `beat_analyzer` folder (with its `.venv`) next
to the game's .exe.

## Built-in songs

The charts in `data/charts/` were made with this script. To add a built-in song:
put the mp3 in `assets/audio/songs/`, run
`python analyze.py assets/audio/songs/song.mp3 data/charts/song.chart.json`,
and add an entry to `data/built_in_songs.json`.

## Chart format

    {
      "version": 2, "file": "song.mp3", "duration": 128.2, "tempo": 126.05,
      "beats": [seconds...], "downbeats": [seconds...], "energy": [0..1 per beat],
      "notes": {"easy": [...], "medium": [...], "hard": [...]},
      "analyzer": "librosa" | "beat_this"
    }

Each note is `{"t": seconds, "lane": 0 (low) | 1 (high), "hold": seconds (0 = tap), "s": strength 0..1}`.
