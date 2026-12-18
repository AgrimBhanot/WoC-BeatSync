# BeatSync Adventure

A Godot 4.5 rhythm game. Pick songs (built-in or your own), and play along: every
note lands on something you can hear in the music. Two keys, two lanes:
**UP / W** for high notes, **DOWN / S** for low notes, hold the key on long notes.

The first song of a session is always **Slime Defense** (rhythm mode). Every song
after it is played in a random mode:

| Mode | Scene | Low notes (DOWN) | High notes (UP) |
|------|-------|------------------|-----------------|
| Slime Defense | `src/game/rhythm/` | green slimes hopping in on the beat | purple slimes flying in |
| Beat Runner | `src/game/runner/` | slimes on the ground: slash | coins in the air: jump |
| Gravity Flip | `src/game/gravity/` | slimes on the floor: flip down and strike | slimes on the ceiling: flip up and strike |

Every press is judged PERFECT (within 45 ms), GREAT (90 ms), GOOD (140 ms) or MISS.
Hits build a combo (score multiplier up to x4), PERFECT and GREAT hits fill the fever
meter (score x2 for 8 seconds), misses cost health. After each song a results
screen shows the grade (S to D, F if you ran out of health) and rank progress.

## Project layout

```
assets/            Art, fonts and audio, grouped by type
  audio/songs/     Built-in songs (charts in data/charts/)
data/
  built_in_songs.json   Catalog of built-in songs
  charts/               One chart per built-in song (made by tools/beat_analyzer)
src/
  autoload/        Global singletons (see below)
  core/            Classes with no scene: Note, Judgement, BeatMap, SongLibrary,
                   SongImporter, PlayerData, SpriteSheets, ScenePaths
  ui/              game_theme.tres (fonts, buttons, panels, bars for every menu)
  menus/           start_menu/, song_select/, results/
  game/
    shared/        RhythmGameLevel (base of every mode), NoteJudge, ScrollingLevel,
                   HUD, Slime, Coin, WorldBuilder, Fx (effects)
    rhythm/        Slime Defense
    runner/        Beat Runner
    gravity/       Gravity Flip
tools/
  beat_analyzer/   Python script that turns a song into a chart (see its README)
```

## Autoloads

| Name | File | Job |
|------|------|-----|
| `GameState` | `src/autoload/game_state.gd` | Difficulty, selected songs, the playlist, and the live stats of the song being played (score, combo, health, fever, judgement counts). Emits signals when they change. |
| `SaveManager` | `src/autoload/save_manager.gd` | Loads and saves the `PlayerData` profile (`user://save/playerSavedata.tres`): rank, best scores, sync offset. |
| `MusicManager` | `src/autoload/music_manager.tscn` | Plays the song and keeps the **song clock** (`song_time()`), based on the audio playback position, so notes stay locked to the music. |
| `GameFlow` | `src/autoload/game_flow.gd` | Scene changes and playlist progress: start, results, next song (random mode), retry, back to menus. |

Rules of thumb:

- Only `GameFlow` changes scenes. Scene paths live in `src/core/scene_paths.gd`.
- Everything that moves with the music reads `MusicManager.song_time()`, never its own timer.
- Judging and scoring live in `NoteJudge` and `GameState`, so all modes score the same way.
- UI listens to `GameState` signals instead of polling every frame.
- Tunable numbers are named constants at the top of each script.

## Songs and charts

A chart (`*.chart.json`) holds the beat grid, downbeats, loudness per beat and the
notes for easy / medium / hard. `tools/beat_analyzer/analyze.py` makes them:

- **Built-in songs:** charts are in `data/charts/`, listed in `data/built_in_songs.json`.
- **Your own songs:** "+ ADD YOUR SONGS" on the song select screen opens a file
  picker. `SongImporter` copies the files to `user://songs/` and runs the analyzer
  in the background, which writes `<file>.chart.json` next to each song.
  This needs Python with librosa: run `tools/beat_analyzer/setup_windows.bat` once.

If notes feel early or late (e.g. Bluetooth headphones), change **SYNC OFFSET**
on the song select screen.

## Adding things

- **A new built-in song:** see `tools/beat_analyzer/README.md`.
- **A new game mode:** make a scene under `src/game/<mode>/` whose root script
  `extends RhythmGameLevel` (or `ScrollingLevel` for side-scrollers) and override
  `_spawn_note()`, `_update_level()`, `_on_note_hit()`, `_on_note_missed()` and friends.
  Then add it to `GameFlow.GameMode`, `GameFlow.LEVEL_SCENES`, `GameFlow.MODE_NAMES`
  and `ScenePaths`. It joins the random mode rotation automatically.
- **A new rank:** add it to `PlayerData.RANKS`.

Debug: press **F9** during a song (debug builds) to let the game play itself.
