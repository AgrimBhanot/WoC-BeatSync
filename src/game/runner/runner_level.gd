class_name RunnerLevel
extends Node2D
## Runner mode (prototype): generates a side-scrolling map long enough for the
## current song. The beat indicator flashes on every beat; pressing "kill" while
## it is lit fills the beat progress bar.

## Atlas coordinates in world_tileset.png.
const TILE_GRASS := Vector2i(0, 0)
const TILE_LADDER := Vector2i(9, 3)
const TILE_JUMP_MARKER := Vector2i(1, 2)
const TREE_TILES := {
	1: Vector2i(5, 3), 2: Vector2i(0, 3), 3: Vector2i(0, 8), 4: Vector2i(0, 3),
	5: Vector2i(4, 8), 6: Vector2i(8, 5), 7: Vector2i(1, 6), 8: Vector2i(2, 4), 9: Vector2i(3, 7),
}
const SKY_TILES := [Vector2i(0, 13), Vector2i(0, 12), Vector2i(0, 11), Vector2i(0, 10), Vector2i(0, 9)]
const TILE_SIZE := 16
const GAP_SIZE := 4
## Seconds the beat indicator stays lit after each beat.
const BEAT_WINDOW := 0.42
## How close (seconds) the clock must be to a beat to light the indicator.
const BEAT_TOLERANCE := 0.08
## Seconds before the end at which the score is saved.
const SAVE_BEFORE_END := 1.5

@onready var ground: TileMapLayer = $Ground
@onready var sky: TileMapLayer = $Sky
@onready var player: RunnerPlayer = $Player
@onready var camera: Camera2D = $Player/Camera2D
@onready var beat_indicator: Sprite2D = $Player/Camera2D/BeatIndicator
@onready var beat_progress: Control = $Player/Camera2D/BeatProgress
@onready var beat_sprite: AnimatedSprite2D = $Player/BeatSprite
@onready var fire: AnimatedSprite2D = $Player/Fire

var _beats: Array[float] = []
var _map_length := 0
var _map_end := Vector2i.ZERO
var _max_height := 0
var _elapsed := 0.0
var _next_beat := 0
var _beat_lit_time := 0.0
var _hit_this_beat := false
var _progress := 0.0
var _progress_saved := false


func _ready() -> void:
	var song := GameState.current_song()
	if song == null:
		push_error("RunnerLevel: no song selected")
		set_process(false)
		return
	_beats = song.rhythms
	var duration := int(song.duration) + 1
	_map_length = int(RunnerPlayer.SPEED * duration / TILE_SIZE) + 5
	_map_end = _generate_map()
	camera.limit_right = TILE_SIZE * (_map_end.x + 20)
	for i in 25:
		_set_tile(_map_end.x + i, _map_end.y, TILE_GRASS)
	_generate_background()
	fire.animation_finished.connect(_on_fire_animation_finished)
	GameFlow.play_current_song()


func _process(delta: float) -> void:
	_elapsed += delta
	var song_length: float = _beats[-1]
	if not _progress_saved and _elapsed > song_length - SAVE_BEFORE_END:
		_progress_saved = true
		SaveManager.add_progress(int(_progress))

	if _next_beat < _beats.size() and _elapsed >= _beats[_next_beat] - BEAT_TOLERANCE:
		_light_beat_indicator(true)
		_beat_lit_time = BEAT_WINDOW
		_next_beat += 1

	if _beat_lit_time > 0.0:
		_beat_lit_time -= delta
		if Input.is_action_just_pressed("kill") and not _hit_this_beat:
			_hit_this_beat = true
			_progress += 100.0 / _beats.size()
			beat_progress.set_progress(_progress)
			fire.z_index = -1
			fire.play("default")
			_light_beat_indicator(false)
		if _beat_lit_time <= 0.0:
			_light_beat_indicator(false)
			_hit_this_beat = false

	_update_player_state()


func _light_beat_indicator(lit: bool) -> void:
	beat_indicator.z_index = 0 if lit else -1
	beat_sprite.z_index = 2 if lit else -3


## Tells the player whether it stands on a jump marker or has reached the end.
func _update_player_state() -> void:
	var cell := Vector2i(int(player.position.x / TILE_SIZE), int(player.position.y / TILE_SIZE) + 1)
	if cell.x >= _map_end.x + 4:
		player.state = RunnerPlayer.State.FINISHED
	elif ground.get_cell_atlas_coords(cell) == TILE_JUMP_MARKER:
		player.state = RunnerPlayer.State.ON_JUMP_TILE


func _on_fire_animation_finished() -> void:
	fire.z_index = -4
	fire.stop()


func _set_tile(x: int, y: int, atlas_coords: Vector2i) -> void:
	ground.set_cell(Vector2i(x, y), 0, atlas_coords, 0)


## Builds the ground left to right: flat grass with trees, gaps with jump
## markers, and ladders up or down. Returns the last ground cell.
func _generate_map() -> Vector2i:
	var x := 0
	var y := 0
	var gaps_allowed := 0.2 * _map_length
	var gaps_created := 0
	var last_slope_x := 0
	var last_gap_x := 0
	while x < _map_length:
		if gaps_created < gaps_allowed and randi() % 10 < 2 and x - last_gap_x > 4:
			gaps_created += 1
			_set_tile(x, y, TILE_JUMP_MARKER)
			_set_tile(x + 1, y, TILE_JUMP_MARKER)
			x += 2 + GAP_SIZE
			_set_tile(x, y, TILE_GRASS)
			last_gap_x = x
		elif randi() % 10 < 9 or x - last_slope_x < 4:
			_set_tile(x, y, TILE_GRASS)
			if randi() % 10 < 3:
				_place_tree(x, y)
		else:
			if [1, -1, 1].pick_random() == 1:
				for i in 3 + randi() % 3:
					y -= 1
					_set_tile(x, y, TILE_LADDER)
					_max_height += 1
			else:
				for i in 3:
					_set_tile(x, y, TILE_LADDER)
					y += 1
					_max_height -= 1
			last_slope_x = x
		x += 1
	return Vector2i(x, y)


func _place_tree(x: int, y: int) -> void:
	var tree := 1 + randi() % 9
	if tree in [1, 2, 4]:
		_set_tile(x, y - 2, TREE_TILES[tree])
	elif tree in [8, 9]:
		_set_tile(x, y - 1, TREE_TILES[9])
		_set_tile(x, y - 3, TREE_TILES[8])
	else:
		_set_tile(x, y - 1, TREE_TILES[tree])


## Fills the sky in horizontal bands, darker towards the top.
func _generate_background() -> void:
	var bands := [
		[-20, 0], [0, 1], [1, _max_height - 5], [_max_height - 5, _max_height - 4], [_max_height - 4, _max_height + 40],
	]
	for x in range(-20, _map_length + 50):
		for i in bands.size():
			for b in range(bands[i][0], bands[i][1]):
				sky.set_cell(Vector2i(x, -b), 0, SKY_TILES[i], 0)
