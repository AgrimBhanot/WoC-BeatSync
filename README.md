# BeatSync Adventure

A Godot 4.5 rhythm game. Pick songs (built-in or your own), and every beat of the
song sends an arrow to the hit zone and a slime after the player. Hit the arrow's
key on the beat to defeat the slime; miss it and the slime strikes you with lightning.

## Project layout

```
assets/            Art, fonts and audio, grouped by type
  audio/music/     Menu music
  audio/songs/     Built-in playable songs (beat maps in data/built_in_songs.json)
  audio/sfx/       Sound effects
  sprites/         backgrounds/, characters/, effects/, ui/, world/
  source_art/      Source files that are not used in game (.eps, .piskel)
data/
  built_in_songs.json   Beat maps (onset times) for the built-in songs
src/
  autoload/        Global singletons (see below)
  core/            Plain classes with no scene: PlayerData, BeatMap, SongLibrary, ScenePaths
  menus/           start_menu/, song_select/  (scene + its scripts side by side)
  game/
    shared/        Scenes used by several modes (the player body)
    rhythm/        The main game mode (level, arrow, slime, HUD)
    runner/        Prototype mode: auto-runner on a generated map
    gravity/       Prototype mode: gravity-flip runner
tools/             Python experiments: audio_analysis.py (librosa beat/onset detection),
                   dynamic_bpm.py (Spotify playlist login, Flask)
```

Each feature folder holds its scenes and scripts together, so everything about
one thing lives in one place.

## Autoloads

| Name | File | Job |
|------|------|-----|
| `GameState` | `src/autoload/game_state.gd` | Menu choices (song source, difficulty, song order), the playlist, and the live level stats (health, score). Emits signals when they change. |
| `SaveManager` | `src/autoload/save_manager.gd` | Loads and saves the `PlayerData` profile (`user://save/playerSavedata.tres`). Migrates saves made before the restructure. |
| `MusicManager` | `src/autoload/music_manager.tscn` | Plays the current song. Emits `track_finished`. |
| `GameFlow` | `src/autoload/game_flow.gd` | Scene changes and playlist progress: start game, next song, restart level, back to title. |

Rules of thumb:

- Only `GameFlow` changes scenes. Scene paths live in `src/core/scene_paths.gd`.
- Gameplay code changes stats through `GameState` functions (`damage()`, `add_score()`, ...).
  UI listens to `GameState` signals instead of polling every frame.
- Scripts reach their own children with `$Name` / `%Name`, never `get_child(index)`
  or `get_parent().get_parent()`.
- Tunable numbers are named constants at the top of each script.

## Game flow

1. **Start menu** (`start_menu.tscn`): shows rank and progress, then difficulty, then
   built-in songs or your own songs.
2. **Song select** (`song_select.tscn`): toggle songs on/off; the order you pick is the
   play order. For your own songs, put audio files in `user://songs` (the "UPLOAD LOCAL
   SONGS" button opens it) and run an analysis server so their beat maps get saved
   (see below).
3. **Levels**: `GameFlow.start_game()` turns the selection into `BeatMap`s (thinned out
   by difficulty) and loads one level per song. After each song there is a 13 s gap,
   then the next song, then back to the title screen.

## Adding things

- **A new built-in song**: drop the audio into `assets/audio/songs/`, generate its onset
  times with `tools/audio_analysis.py`, and add an entry to `data/built_in_songs.json`.
- **A new game mode**: make a level scene under `src/game/<mode>/` that reads
  `GameState.current_song()` and calls `GameFlow.play_current_song()` when it is ready,
  then add it to `GameFlow.GameMode`, `GameFlow.LEVEL_SCENES` and `ScenePaths`.
  Set `GameFlow.game_mode` to try it.
- **A new rank**: add it to `PlayerData.RANKS`.

## Custom song analysis

The song select screen asks a local server at `http://localhost:5000/audio_analysis`
for beat maps (`src/menus/song_select/analysis_client.gd`). That server is not in this
repository. It must answer
`{"1": {"name": "song.mp3", "data": {"duration": 120.0, "rhythms": [0.5, 1.0, ...]}}, ...}`,
where `rhythms` are onset times like the ones `tools/audio_analysis.py` produces.
