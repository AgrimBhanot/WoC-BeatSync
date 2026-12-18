extends Node
## Autoload "GameState": what the player picked in the menus, the songs queued for
## this session, and the live stats of the level being played.
##
## Levels and HUD read and change the stats through the functions below, and
## listen to the signals instead of polling values every frame.

signal health_changed(health: int)
signal score_changed(score: int)
## Emitted when the score passes PERFECT_STREAK_SCORE and the player is rewarded.
signal perfect_streak
## Emitted when an enemy hits the player (plays the lightning effect).
signal player_struck
signal song_order_changed(song_order: Array[String])

enum SongSource { CUSTOM, BUILT_IN }
enum Difficulty { NONE, EASY, MEDIUM, HARD }

const MAX_HEALTH := 100
## Score at which the player gets a "PERFECTO!" bonus and the score bar refills.
const PERFECT_STREAK_SCORE := 100
const PERFECT_STREAK_HEAL := 10
## Extra beats skipped between kept beats, per difficulty (see BeatMap.thinned()).
const DIFFICULTY_EXTRA_SKIP := {
	Difficulty.NONE: 0,
	Difficulty.EASY: 3,
	Difficulty.MEDIUM: 2,
	Difficulty.HARD: 0,
}

# --- Session (chosen in the menus) -------------------------------------------
var song_source: SongSource = SongSource.CUSTOM
var difficulty: Difficulty = Difficulty.NONE
## Song ids in the order the player selected them.
var song_order: Array[String] = []
## Beat maps built from song_order when the game starts.
var playlist: Array[BeatMap] = []
var current_song_index := 0

# --- Current level ---------------------------------------------------------
var health := MAX_HEALTH:
	set(value):
		health = value
		health_changed.emit(health)
var score := 0:
	set(value):
		score = value
		score_changed.emit(score)
## Where the player is, so enemies can chase it.
var player_position := Vector2.ZERO


func current_song() -> BeatMap:
	if current_song_index < playlist.size():
		return playlist[current_song_index]
	return null


func has_next_song() -> bool:
	return current_song_index + 1 < playlist.size()


func is_song_selected(song_id: String) -> bool:
	return song_id in song_order


func toggle_song(song_id: String) -> void:
	if is_song_selected(song_id):
		song_order.erase(song_id)
	else:
		song_order.append(song_id)
	song_order_changed.emit(song_order)


func damage(amount: int) -> void:
	health -= amount


func add_score(points: int) -> void:
	score += points
	if score > PERFECT_STREAK_SCORE:
		if health < MAX_HEALTH - PERFECT_STREAK_HEAL:
			health += PERFECT_STREAK_HEAL
		score = 0
		perfect_streak.emit()


## Loses points for a missed beat, without going below zero.
func lose_score(points: int) -> void:
	if score > points:
		score -= points


func strike_player() -> void:
	player_struck.emit()


## Resets the per-level stats (when a level starts or restarts).
func reset_level() -> void:
	health = MAX_HEALTH
	score = 0
	player_position = Vector2.ZERO


## Clears everything chosen in the menus (when going back to the title screen).
func reset_session() -> void:
	reset_level()
	song_source = SongSource.CUSTOM
	difficulty = Difficulty.NONE
	song_order.clear()
	playlist.clear()
	current_song_index = 0
