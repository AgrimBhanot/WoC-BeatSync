class_name ScenePaths
extends RefCounted
## Every scene the game switches between, in one place.

const START_MENU := "res://src/menus/start_menu/start_menu.tscn"
const SONG_SELECT := "res://src/menus/song_select/song_select.tscn"
const RESULTS := "res://src/menus/results/results_screen.tscn"

## Level scene for each game mode (see GameFlow.GameMode).
const RHYTHM_LEVEL := "res://src/game/rhythm/rhythm_level.tscn"
const RUNNER_LEVEL := "res://src/game/runner/runner_level.tscn"
const GRAVITY_LEVEL := "res://src/game/gravity/gravity_level.tscn"
