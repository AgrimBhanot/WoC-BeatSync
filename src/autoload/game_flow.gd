extends Node
## Autoload "GameFlow": moves the player between screens and through the playlist.
##
## Menus call start_game() / go_to_*(); levels call restart_level() and
## finish_song(). Nothing else should call change_scene_to_file() directly.

## The level types a song can be played as. Add a new mode here and in LEVEL_SCENES.
enum GameMode { RHYTHM, RUNNER, GRAVITY }

const LEVEL_SCENES := {
	GameMode.RHYTHM: ScenePaths.RHYTHM_LEVEL,
	GameMode.RUNNER: ScenePaths.RUNNER_LEVEL,
	GameMode.GRAVITY: ScenePaths.GRAVITY_LEVEL,
}

## Seconds to wait after a song ends before the next level loads,
## so the last arrows and enemies can play out.
const SONG_GAP := 13.0

## Mode used for every song. The runner and gravity modes are unfinished
## prototypes; switch this to try them.
var game_mode := GameMode.RHYTHM

## Bumped whenever the player leaves the playlist, so pending "next song"
## timers from an old session do nothing.
var _session := 0


func _ready() -> void:
	MusicManager.track_finished.connect(_on_track_finished)


func go_to_title() -> void:
	_session += 1
	MusicManager.stop()
	GameState.reset_session()
	_change_scene(ScenePaths.START_MENU)


func go_to_song_select() -> void:
	_change_scene(ScenePaths.SONG_SELECT)


## Builds the playlist from the selected songs and loads the first level.
## Returns false if none of the selected songs could be loaded.
func start_game() -> bool:
	var playlist := _build_playlist()
	if playlist.is_empty():
		return false
	_session += 1
	GameState.playlist = playlist
	GameState.current_song_index = 0
	_load_level()
	return true


## Starts the current song's level again (e.g. after the player dies).
func restart_level() -> void:
	MusicManager.stop()
	_load_level()


## Starts playing the current song. Levels call this when their lead-in is over.
func play_current_song() -> void:
	var song := GameState.current_song()
	if song != null:
		MusicManager.play(song.stream)


func _load_level() -> void:
	GameState.reset_level()
	_change_scene(LEVEL_SCENES[game_mode])


func _on_track_finished() -> void:
	var session := _session
	await get_tree().create_timer(SONG_GAP).timeout
	if session != _session:
		return
	if GameState.has_next_song():
		GameState.current_song_index += 1
		_load_level()
	else:
		print("GameFlow: all songs finished")
		go_to_title()


func _build_playlist() -> Array[BeatMap]:
	var playlist: Array[BeatMap] = []
	var built_in := GameState.song_source == GameState.SongSource.BUILT_IN
	var rules := SongLibrary.BUILT_IN_THINNING if built_in else SongLibrary.CUSTOM_THINNING
	var extra_skip: int = GameState.DIFFICULTY_EXTRA_SKIP[GameState.difficulty]
	var data := SaveManager.get_data()
	for song_id in GameState.song_order:
		var map := SongLibrary.load_built_in(song_id) if built_in else SongLibrary.load_custom(song_id, data)
		if map != null and not map.is_empty():
			playlist.append(map.thinned(rules, extra_skip))
	return playlist


func _change_scene(path: String) -> void:
	get_tree().change_scene_to_file.call_deferred(path)
