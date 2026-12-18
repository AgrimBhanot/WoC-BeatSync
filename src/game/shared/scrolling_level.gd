class_name ScrollingLevel
extends RhythmGameLevel
## Base for the side-scrolling modes (runner and gravity). The hero moves right
## at a constant speed, so a note at time t sits at x = run_speed * t and the
## hero reaches it exactly on the beat. Provides the camera, background,
## coin trails for hold notes, sounds and beat pulses.
##
## The scene must have these children: World (Node2D), Objects (Node2D),
## Effects (Node2D) and Camera2D.

const BASE_RUN_SPEED := 110.0
## Hero position relative to the centre of the screen (in world pixels).
const HERO_SCREEN_X := -100.0
const ZOOM := Vector2(3, 3)
## Distance between the coins of a hold note's trail.
const TRAIL_SPACING := 10.0
const SOUNDS := {
	"coin": "res://assets/audio/sfx/coin.wav",
	"hurt": "res://assets/audio/sfx/hurt.wav",
	"jump": "res://assets/audio/sfx/jump.wav",
	"power_up": "res://assets/audio/sfx/power_up.wav",
	"tap": "res://assets/audio/sfx/tap.wav",
	"explosion": "res://assets/audio/sfx/explosion.wav",
}

var run_speed := BASE_RUN_SPEED

@onready var world: Node2D = $World
@onready var objects: Node2D = $Objects
@onready var effects: Node2D = $Effects
@onready var camera: Camera2D = $Camera2D

## note.index -> Array of Coin
var _trails := {}
var _sound_players := {}


func _spawn_ahead() -> float:
	# Time for an object to travel from the right edge of the screen to the hero.
	var visible_half_width := get_viewport_rect().size.x / ZOOM.x / 2.0
	return (visible_half_width - HERO_SCREEN_X + 24.0) / (BASE_RUN_SPEED * speed_factor())


func _setup_level() -> void:
	run_speed = BASE_RUN_SPEED * speed_factor()
	camera.zoom = ZOOM
	for sound in SOUNDS:
		var player := AudioStreamPlayer.new()
		player.stream = load(SOUNDS[sound])
		player.volume_db = -6.0
		add_child(player)
		_sound_players[sound] = player
	_build_world()
	_update_camera(MusicManager.song_time())


## Build the ground, ceiling and background. [param length] in pixels.
func _build_world() -> void:
	pass


## X of the hero (and of anything that happens) at song time [param time].
func x_at(time: float) -> float:
	return run_speed * time


## Pixels the level has to cover: the whole song plus some margin.
func world_length() -> float:
	return x_at(song.duration + 6.0) + 400.0


func _update_level(time: float, delta: float) -> void:
	_update_camera(time)
	camera.zoom = camera.zoom.lerp(ZOOM, minf(1.0, 10.0 * delta))
	_collect_trails(time)


func _update_camera(time: float) -> void:
	camera.position.x = x_at(time) - HERO_SCREEN_X


## Places coins along a hold note at height [param y].
func make_trail(note: Note, y: float) -> void:
	var coins: Array[Coin] = []
	var x := x_at(note.time) + TRAIL_SPACING
	while x < x_at(note.end_time()):
		var coin := Coin.new(0.6)
		coin.position = Vector2(x, y)
		objects.add_child(coin)
		coins.append(coin)
		x += TRAIL_SPACING
	_trails[note.index] = coins


## Drops the rest of a hold note's coin trail (hold missed or let go).
func fade_trail(note: Note) -> void:
	for coin in _trails.get(note.index, []):
		if is_instance_valid(coin):
			coin.fade()
	_trails.erase(note.index)


func play_sound(sound: String, pitch: float = 1.0) -> void:
	var player: AudioStreamPlayer = _sound_players.get(sound)
	if player != null:
		player.pitch_scale = pitch
		player.play()


## While a hold note is held, the hero collects its trail as it passes.
func _collect_trails(time: float) -> void:
	var hero_x := x_at(time) + 4.0
	for index in _trails.keys():
		var note := notes[index]
		if not note.holding:
			continue
		var coins: Array = _trails[index]
		while not coins.is_empty() and (not is_instance_valid(coins[0]) or coins[0].position.x <= hero_x):
			var coin = coins.pop_front()
			if is_instance_valid(coin):
				coin.collect()
		if coins.is_empty():
			_trails.erase(index)


func _on_hold_finished(note: Note, completed: bool) -> void:
	if completed:
		for coin in _trails.get(note.index, []):
			if is_instance_valid(coin):
				coin.collect()
		_trails.erase(note.index)
		play_sound("power_up")
	else:
		fade_trail(note)


func _on_note_missed(note: Note) -> void:
	fade_trail(note)


func _on_beat(index: int, is_downbeat: bool) -> void:
	var energy := song.energy[index] if index < song.energy.size() else 0.5
	camera.zoom = ZOOM * (1.0 + (0.03 if is_downbeat else 0.012) * (0.5 + energy))
