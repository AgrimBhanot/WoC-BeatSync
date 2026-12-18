class_name RhythmLevel
extends Node
## Rhythm mode: for every beat of the current song, spawns an arrow on the right
## and a slime enemy somewhere around the player. Hitting the arrow's key when it
## reaches the hit zone defeats the slime; missing it lets the slime attack.

const BEAT_ARROW_SCENE := preload("res://src/game/rhythm/beat_arrow.tscn")
const SLIME_ENEMY_SCENE := preload("res://src/game/rhythm/slime_enemy.tscn")

## Where arrows appear. They reach the hit zone (x = 0) after
## ARROW_SPAWN.x / BeatArrow.SPEED seconds.
const ARROW_SPAWN := Vector2(200, 75)
## Seconds an arrow takes to reach the hit zone. The song starts after this
## lead-in so each arrow arrives exactly on its beat.
const LEAD_TIME := ARROW_SPAWN.x / BeatArrow.SPEED
## Enemies spawn at x in [-180, 180] and y in [-110, 90], but at least
## ENEMY_MIN_DISTANCE_X away horizontally and outside the band ENEMY_BLOCKED_Y.
const ENEMY_RANGE_X := Vector2i(-180, 180)
const ENEMY_RANGE_Y := Vector2i(-110, 90)
const ENEMY_MIN_DISTANCE_X := 85
const ENEMY_BLOCKED_Y := Vector2i(-100, 10)

var _song: BeatMap
var _elapsed := 0.0
var _next_beat := 0
var _music_started := false
var _progress_saved := false


func _ready() -> void:
	_song = GameState.current_song()
	if _song == null:
		push_error("RhythmLevel: no song selected")
		set_process(false)


func _process(delta: float) -> void:
	if GameState.health <= 0:
		set_process(false)
		GameFlow.restart_level()
		return

	_elapsed += delta
	if not _music_started and _elapsed >= LEAD_TIME:
		_music_started = true
		GameFlow.play_current_song()

	while _next_beat < _song.rhythms.size() and _elapsed >= _song.rhythms[_next_beat]:
		_spawn_beat()
		_next_beat += 1

	if _next_beat == _song.rhythms.size() and not _progress_saved:
		_progress_saved = true
		SaveManager.add_progress(GameState.score)


## Spawns one arrow + enemy pair. They live under a shared node so they can be
## removed together.
func _spawn_beat() -> void:
	var pair := Node.new()
	pair.name = "BeatPair"
	var arrow: BeatArrow = BEAT_ARROW_SCENE.instantiate()
	var enemy: SlimeEnemy = SLIME_ENEMY_SCENE.instantiate()
	arrow.position = ARROW_SPAWN
	arrow.enemy = enemy
	enemy.position = _random_enemy_position()
	enemy.finished.connect(pair.queue_free)
	pair.add_child(arrow)
	pair.add_child(enemy)
	add_child(pair)


func _random_enemy_position() -> Vector2:
	var x := 0
	while absi(x) < ENEMY_MIN_DISTANCE_X:
		x = randi_range(ENEMY_RANGE_X.x, ENEMY_RANGE_X.y)
	var y := 0
	while y > ENEMY_BLOCKED_Y.x and y < ENEMY_BLOCKED_Y.y:
		y = randi_range(ENEMY_RANGE_Y.x, ENEMY_RANGE_Y.y)
	return Vector2(x, y)
