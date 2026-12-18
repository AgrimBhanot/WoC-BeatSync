class_name RhythmGameLevel
extends Node2D
## Base class of every game mode. It loads the current song, runs the song
## clock, judges key presses (NoteJudge), drives the HUD and pause menu, and
## ends the song (cleared or failed). A mode only decides what notes look like:
## it overrides the "virtual" functions below.
##
## To add a new mode: make a scene whose root script extends RhythmGameLevel,
## override the functions you need, and register the scene in GameFlow.

const HUD_SCENE := preload("res://src/game/shared/hud/level_hud.tscn")
## Seconds of silence before the song starts (the HUD counts in over the last 3 beats).
const MIN_LEAD_IN := 2.0
## Seconds after the last note before the song counts as cleared, if the music
## is still playing (long outros).
const OUTRO_WAIT := 3.0
## Seconds to show the failure before the results screen.
const FAIL_DELAY := 1.6

var song: BeatMap
var notes: Array[Note] = []
var judge: NoteJudge
var hud: LevelHud

var _spawn_index := 0
var _beat_index := 0
var _downbeat_index := 0
var _finished := false


func _ready() -> void:
	song = GameState.current_song()
	if song == null:
		push_error("%s: no song selected" % name)
		GameFlow.go_to_title.call_deferred()
		return
	notes = song.make_notes()
	judge = NoteJudge.new()
	judge.name = "NoteJudge"
	judge.autoplay = GameState.autoplay
	add_child(judge)
	judge.setup(notes)
	judge.note_hit.connect(_on_judge_hit)
	judge.note_missed.connect(_on_note_missed)
	judge.hold_finished.connect(_on_hold_finished)
	judge.lane_pressed.connect(_on_lane_pressed)
	GameState.health_depleted.connect(_on_health_depleted)

	hud = HUD_SCENE.instantiate()
	add_child(hud)
	hud.setup(song, _mode_name(), _controls_hint())
	hud.restart_requested.connect(GameFlow.retry_song)
	hud.quit_requested.connect(GameFlow.go_to_song_select)

	_setup_level()
	var lead_in := maxf(MIN_LEAD_IN, _spawn_ahead() - (notes[0].time if not notes.is_empty() else 0.0) + 0.5)
	lead_in = ceilf(lead_in / song.beat_length()) * song.beat_length()
	MusicManager.start_song(song.stream, lead_in)


func _process(delta: float) -> void:
	if song == null or _finished:
		return
	if OS.is_debug_build() and Input.is_key_pressed(KEY_F9):
		judge.autoplay = true
	var time := MusicManager.song_time()
	judge.update(time)
	while _spawn_index < notes.size() and notes[_spawn_index].time - _spawn_ahead() <= time:
		_spawn_note(notes[_spawn_index])
		_spawn_index += 1
	while _beat_index < song.beats.size() and song.beats[_beat_index] <= time:
		var is_downbeat := _downbeat_index < song.downbeats.size() \
				and absf(song.downbeats[_downbeat_index] - song.beats[_beat_index]) < 0.02
		if is_downbeat:
			_downbeat_index += 1
		_on_beat(_beat_index, is_downbeat)
		_beat_index += 1
	_update_level(time, delta)
	hud.update_time(time)
	if judge.is_done() and (MusicManager.has_audio_ended() or time > judge.last_note_end() + OUTRO_WAIT):
		_finish(true)


# --- Virtual functions for the game modes ---------------------------------------

## Name shown in the HUD.
func _mode_name() -> String:
	return GameFlow.MODE_NAMES.get(GameFlow.game_mode, "")


## Controls text shown during the count-in ("" = default).
func _controls_hint() -> String:
	return ""


## Seconds before its time a note is spawned (how long it is visible).
func _spawn_ahead() -> float:
	return 2.0


## Build the world. Called once, before the count-in.
func _setup_level() -> void:
	pass


## Create the node for [param note] and store it in note.view.
func _spawn_note(_note: Note) -> void:
	pass


## Move things for this frame. [param time] is the song clock.
func _update_level(_time: float, _delta: float) -> void:
	pass


func _on_note_hit(_note: Note, _grade: Judgement.Grade) -> void:
	pass


func _on_note_missed(_note: Note) -> void:
	pass


func _on_hold_finished(_note: Note, _completed: bool) -> void:
	pass


## A key was pressed; [param note] is null if it did not hit anything.
func _on_lane_pressed(_lane: Note.Lane, _note: Note) -> void:
	pass


## Called on every beat of the song (for pulses and other music-driven effects).
func _on_beat(_index: int, _is_downbeat: bool) -> void:
	pass


## Called when health reaches zero, before the results screen.
func _on_failed() -> void:
	pass


# --- Helpers for the game modes --------------------------------------------------

## The difficulty's travel-time factor: notes move a bit faster on hard.
func speed_factor() -> float:
	match GameState.difficulty:
		GameState.Difficulty.EASY:
			return 0.85
		GameState.Difficulty.HARD:
			return 1.2
	return 1.0


func _on_judge_hit(note: Note, grade: Judgement.Grade, offset: float) -> void:
	hud.show_timing(offset)
	_on_note_hit(note, grade)


func _on_health_depleted() -> void:
	if _finished:
		return
	_on_failed()
	_finish(false)


func _finish(cleared: bool) -> void:
	if _finished:
		return
	_finished = true
	if cleared:
		GameFlow.finish_song(true)
	else:
		MusicManager.stop()
		await get_tree().create_timer(FAIL_DELAY).timeout
		GameFlow.finish_song(false)
