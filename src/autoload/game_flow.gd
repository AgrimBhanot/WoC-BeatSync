extends Node
## Autoload "GameFlow": moves the player between screens and through the playlist.
##
## Menus call start_game() / go_to_*(); levels call finish_song() when the song
## is over (cleared or failed) and the results screen calls continue_playlist()
## or retry_song(). Nothing else should call change_scene_to_file() directly.
##
## The first song of a session is always played in RHYTHM mode. Every song after
## that is played in a random mode, drawn from a shuffled "bag" so the same mode
## does not come up again and again.

## The level types a song can be played as. Add a new mode here and in LEVEL_SCENES.
enum GameMode { RHYTHM, RUNNER, GRAVITY }

const LEVEL_SCENES := {
	GameMode.RHYTHM: ScenePaths.RHYTHM_LEVEL,
	GameMode.RUNNER: ScenePaths.RUNNER_LEVEL,
	GameMode.GRAVITY: ScenePaths.GRAVITY_LEVEL,
}
const MODE_NAMES := {
	GameMode.RHYTHM: "SLIME DEFENSE",
	GameMode.RUNNER: "BEAT RUNNER",
	GameMode.GRAVITY: "GRAVITY FLIP",
}
const FIRST_MODE := GameMode.RHYTHM

## Mode of the song being played.
var game_mode: GameMode = FIRST_MODE
var _mode_bag: Array[GameMode] = []


func go_to_title() -> void:
	MusicManager.stop()
	GameState.reset_session()
	_change_scene(ScenePaths.START_MENU)


func go_to_song_select() -> void:
	MusicManager.stop()
	_change_scene(ScenePaths.SONG_SELECT)


## Builds the playlist from the selected songs and loads the first level.
## Returns false if none of the selected songs could be loaded.
func start_game() -> bool:
	var playlist: Array[BeatMap] = []
	for song_id in GameState.song_order:
		var song := SongLibrary.load_song(song_id, GameState.difficulty_name())
		if song != null and not song.is_empty():
			playlist.append(song)
	if playlist.is_empty():
		return false
	GameState.playlist = playlist
	GameState.current_song_index = 0
	_mode_bag.clear()
	game_mode = FIRST_MODE
	_load_level()
	return true


## Called by a level when its song is over. Stores the result, gives rank
## progress and shows the results screen.
func finish_song(cleared: bool) -> void:
	MusicManager.stop()
	var song := GameState.current_song()
	var accuracy := GameState.accuracy()
	var grade := Judgement.letter_for(accuracy, cleared)
	var data := SaveManager.get_data()
	var new_best := false
	if cleared and song != null:
		new_best = data.record_result(song.id, GameState.difficulty_name(), GameState.score, accuracy, grade)
	var progress := _progress_points(cleared, accuracy)
	var ranked_up := SaveManager.add_progress(progress)
	GameState.last_result = {
		"cleared": cleared,
		"title": song.title if song != null else "",
		"mode": MODE_NAMES[game_mode],
		"score": GameState.score,
		"accuracy": accuracy,
		"grade": grade,
		"max_combo": GameState.max_combo,
		"counts": GameState.counts.duplicate(),
		"holds": [GameState.holds_completed, GameState.holds_total],
		"progress": progress,
		"ranked_up": ranked_up,
		"new_best": new_best,
		"has_next": GameState.has_next_song(),
	}
	_change_scene(ScenePaths.RESULTS)


## Plays the next song of the playlist in a random mode, or goes back to song
## select when the playlist is done.
func continue_playlist() -> void:
	if not GameState.has_next_song():
		go_to_song_select()
		return
	GameState.current_song_index += 1
	game_mode = _draw_mode()
	_load_level()


## Plays the current song again, in the same mode.
func retry_song() -> void:
	_load_level()


func _load_level() -> void:
	MusicManager.stop()
	GameState.reset_level()
	_change_scene(LEVEL_SCENES[game_mode])


## Next mode from a shuffled bag of all modes, refilled when empty. A new bag
## never starts with the mode that was just played.
func _draw_mode() -> GameMode:
	if _mode_bag.is_empty():
		for mode in LEVEL_SCENES.keys():
			_mode_bag.append(mode)
		_mode_bag.shuffle()
		if _mode_bag.size() > 1 and _mode_bag.back() == game_mode:
			_mode_bag.reverse()
	return _mode_bag.pop_back()


## Rank progress for a song: accuracy plus half the best combo when cleared,
## a quarter of the accuracy when failed.
func _progress_points(cleared: bool, accuracy: float) -> int:
	if not cleared:
		return int(accuracy * 0.25)
	return int(accuracy) + GameState.max_combo / 2


func _change_scene(path: String) -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred(path)
