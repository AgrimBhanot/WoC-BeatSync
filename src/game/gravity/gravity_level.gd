class_name GravityLevel
extends Node2D
## Gravity mode (prototype): the player runs right at a speed that follows the
## song's beat density and flips gravity to reach enemies on the floor or the
## ceiling. Each beat of the song places one enemy along the path.

signal health_changed(health: int)
signal coins_changed(coins: int)
signal player_hurt

const PURPLE_ENEMY_SCENE := preload("res://src/game/gravity/purple_enemy.tscn")

const MAX_HEALTH := 500
## Base run speed in pixels per second (scaled by the beat density).
const BASE_SPEED := 30.0
## Beats per speed segment.
const BEATS_PER_SEGMENT := 5
const TILE_SIZE := 16

## Atlas coordinates in world_tileset.png.
const TILE_GRASS := Vector2i(0, 0)
const TILE_JUMP_MARKER := Vector2i(1, 2)
const TILE_BOUNDARY := Vector2i(4, 15)
const TREE_TILES := {
	1: Vector2i(5, 3), 2: Vector2i(0, 3), 3: Vector2i(0, 8), 4: Vector2i(0, 3),
	5: Vector2i(4, 8), 6: Vector2i(8, 5), 7: Vector2i(1, 6), 8: Vector2i(2, 4), 9: Vector2i(3, 7),
}
const SKY_TILES := [Vector2i(0, 13), Vector2i(0, 12), Vector2i(0, 11), Vector2i(0, 10), Vector2i(0, 9)]

var health := MAX_HEALTH:
	set(value):
		health = value
		health_changed.emit(health)
var coins := 0:
	set(value):
		coins = value
		coins_changed.emit(coins)

## Beat times of the song, starting with 0.
var beats: Array[float] = []
## Speed multiplier of each segment, and the time each segment ends.
var segment_speeds: Array[float] = []
var segment_ends: Array[float] = []

var _map_length := 0

@onready var ground: TileMapLayer = $Ground
@onready var sky: TileMapLayer = $Sky
@onready var player: GravityPlayer = $Player
@onready var camera: Camera2D = $Camera2D
@onready var enemies: Node = $Enemies


func _ready() -> void:
	var song := GameState.current_song()
	if song == null:
		push_error("GravityLevel: no song selected")
		set_process(false)
		return
	beats = [0.0]
	beats.append_array(song.rhythms)
	_compute_speed_segments()
	_map_length = int(BASE_SPEED * beats[-1] / 3) + 150
	_generate_map()
	_generate_background()
	_spawn_enemies()
	player.start(self)
	GameFlow.play_current_song()


func _process(_delta: float) -> void:
	camera.position.x = player.position.x


## Percentage of beats collected, used as the score.
func coin_percent() -> int:
	return int(100.0 * coins / beats.size())


## Splits the song into segments of BEATS_PER_SEGMENT beats. The faster the beats
## come in a segment, the faster the player runs through it.
func _compute_speed_segments() -> void:
	var remainder := beats.size() % BEATS_PER_SEGMENT
	for i in (beats.size() - remainder) / BEATS_PER_SEGMENT:
		var start := BEATS_PER_SEGMENT * i
		var end := start + BEATS_PER_SEGMENT
		if end >= beats.size():
			break
		segment_speeds.append(BEATS_PER_SEGMENT / (beats[end] - beats[start]))
		segment_ends.append(beats[end])
	if remainder != 0 or segment_speeds.is_empty():
		segment_speeds.append(1.0)
		segment_ends.append(beats[-1])


## Puts an enemy where the player will be on each beat: on the floor if there is
## ground below, otherwise hanging from the ceiling.
func _spawn_enemies() -> void:
	var distance := 0.0
	var speed := segment_speeds[0]
	for i in range(1, beats.size()):
		distance += speed * BASE_SPEED * (beats[i] - beats[i - 1])
		var tile_x := int(distance / TILE_SIZE) + 1
		var on_ceiling := ground.get_cell_atlas_coords(Vector2i(tile_x, 0)) == Vector2i(-1, -1)
		_spawn_enemy(tile_x * TILE_SIZE, -56 if on_ceiling else -8, on_ceiling)
		if i % BEATS_PER_SEGMENT == 0:
			speed = segment_speeds[mini(i / BEATS_PER_SEGMENT, segment_speeds.size() - 1)]


func _spawn_enemy(x: float, y: float, on_ceiling: bool) -> void:
	var enemy: PurpleEnemy = PURPLE_ENEMY_SCENE.instantiate()
	enemy.position = Vector2(x, y)
	enemy.on_ceiling = on_ceiling
	enemy.level = self
	enemies.add_child(enemy)


func _set_tile(x: int, y: int, atlas_coords: Vector2i) -> void:
	ground.set_cell(Vector2i(x, y), 0, atlas_coords, 0)


## Flat ground with trees, and gaps bridged by a platform 5 tiles up.
func _generate_map() -> void:
	var x := 0
	var y := 0
	var gaps_allowed := 0.2 * _map_length
	var gaps_created := 0
	var last_gap_x := 0
	while x < _map_length:
		if gaps_created < gaps_allowed and randi() % 10 < 2 and x - last_gap_x > 4:
			gaps_created += 1
			_set_tile(x, y, TILE_JUMP_MARKER)
			x += 1
			var gap_size := 4 + randi() % 8
			x += gap_size
			for i in range(x - gap_size - 1, x + 1):
				_set_tile(i, y - 5, TILE_GRASS)
			_set_tile(x, y, TILE_JUMP_MARKER)
			last_gap_x = x
		else:
			_set_tile(x, y, TILE_GRASS)
			if randi() % 10 < 3:
				_place_tree(x, y)
		x += 1
	for i in range(-20, x + 50):
		_set_tile(i, -10, TILE_BOUNDARY)
		_set_tile(i, 20, TILE_BOUNDARY)


func _place_tree(x: int, y: int) -> void:
	var tree := 1 + randi() % 9
	if tree in [1, 2, 4]:
		_set_tile(x, y - 2, TREE_TILES[tree])
	elif tree in [8, 9]:
		_set_tile(x, y - 1, TREE_TILES[9])
		_set_tile(x, y - 3, TREE_TILES[8])
	else:
		_set_tile(x, y - 1, TREE_TILES[tree])


func _generate_background() -> void:
	var max_height := 0
	var bands := [
		[-20, 0], [0, 1], [1, max_height - 5], [max_height - 5, max_height - 4], [max_height - 4, max_height + 40],
	]
	for x in range(-20, _map_length + 50):
		for i in bands.size():
			for b in range(bands[i][0], bands[i][1]):
				sky.set_cell(Vector2i(x, -b), 0, SKY_TILES[i], 0)
