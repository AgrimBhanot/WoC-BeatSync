class_name RhythmLevel
extends RhythmGameLevel
## Rhythm mode ("Slime Defense"): the knight guards the left of the screen.
## Every note sends a slime at it that arrives exactly on the note's time, and
## its arrow scrolls along the lanes at the bottom at the same moment.
## LOW notes are green slimes hopping along the ground (press DOWN); HIGH notes
## are purple slimes flying in (press UP). Hold notes are big slimes the knight
## has to keep pushing back until the trail ends.

## Seconds a note is on screen before it must be hit (at normal speed).
const SCROLL_TIME := 1.9
const KNIGHT_POSITION := Vector2(-140, -15)
## Where slimes start and where they meet the knight.
const SLIME_START_X := 215.0
const SLIME_TARGET_X := -124.0
const GROUND_Y := 0.0
const FLY_START_Y := -50.0
const FLY_TARGET_Y := -26.0
const HOP_HEIGHT := 10.0
const BASE_ZOOM := Vector2(3, 3)

@onready var track: LaneTrack = %Track
@onready var enemies: Node2D = %Enemies
@onready var effects: Node2D = %Effects
@onready var knight: RhythmKnight = $Player
@onready var camera: Camera2D = $Camera2D

var _slimes: Array[Slime] = []
var _hold_spark_timer := 0.0


func _controls_hint() -> String:
	return "DOWN / S : green slimes on the ground      UP / W : purple slimes in the air\nhold the key for big slimes      ESC : pause"


func _spawn_ahead() -> float:
	return SCROLL_TIME / speed_factor()


func _setup_level() -> void:
	knight.position = KNIGHT_POSITION
	track.setup(song, KNIGHT_POSITION.x, _spawn_ahead())


func _spawn_note(note: Note) -> void:
	track.add_note(note)
	var slime := Slime.new(note, note.lane == Note.Lane.HIGH)
	if note.is_hold():
		slime.scale = Vector2(1.5, 1.5)
	slime.sprite.flip_h = false
	enemies.add_child(slime)
	note.view = slime
	_slimes.append(slime)
	_place_slime(slime, MusicManager.song_time())


func _update_level(time: float, delta: float) -> void:
	track.update(time, delta)
	_slimes = _slimes.filter(func(s: Slime) -> bool: return is_instance_valid(s) and not s.is_dead())
	for slime in _slimes:
		_place_slime(slime, time)
	camera.zoom = camera.zoom.lerp(BASE_ZOOM, minf(1.0, 10.0 * delta))
	_hold_spark_timer -= delta
	if _hold_spark_timer <= 0.0:
		_hold_spark_timer = 0.07
		for lane in [Note.Lane.LOW, Note.Lane.HIGH]:
			if judge.is_holding(lane):
				var y := GROUND_Y - 10.0 if lane == Note.Lane.LOW else FLY_TARGET_Y
				Fx.sparkle(effects, Vector2(SLIME_TARGET_X - 4, y), LaneTrack.LANE_COLORS[lane], 4, 40.0)


## Moves a slime so it reaches the knight exactly at its note's time.
func _place_slime(slime: Slime, time: float) -> void:
	var note := slime.note
	var remaining := maxf(note.time - time, 0.0)
	var progress := 1.0 - remaining / _spawn_ahead()
	var x := lerpf(SLIME_START_X, SLIME_TARGET_X, progress)
	var y: float
	if note.holding:
		x = SLIME_TARGET_X + 6.0 + 2.0 * sin(time * 45.0)
	if note.lane == Note.Lane.LOW:
		# Hops land on the beat grid, counted back from the note's time.
		var beats_left := remaining / song.beat_length()
		y = GROUND_Y - absf(sin(beats_left * PI)) * HOP_HEIGHT
	else:
		y = lerpf(FLY_START_Y, FLY_TARGET_Y, progress) + sin(time * 7.0 + note.index) * 3.0
	slime.position = Vector2(x, y)


func _on_lane_pressed(lane: Note.Lane, note: Note) -> void:
	track.flash_lane(lane, 1.0 if note != null else 0.5)
	knight.attack(lane == Note.Lane.HIGH)
	if note == null:
		var y := -12.0 if lane == Note.Lane.LOW else FLY_TARGET_Y
		Fx.slash(effects, Vector2(KNIGHT_POSITION.x + 14, y), 1.0, Color(1, 1, 1, 0.5), 8.0)


func _on_note_hit(note: Note, grade: Judgement.Grade) -> void:
	var color := Judgement.COLORS[grade]
	var slime := note.view as Slime
	var where := Vector2(SLIME_TARGET_X, -10.0 if note.lane == Note.Lane.LOW else FLY_TARGET_Y)
	if is_instance_valid(slime):
		where = slime.position + Vector2(0, -8)
		if not note.is_hold():
			slime.defeat(1.0)
	Fx.slash(effects, where, 1.0, color)
	Fx.sparkle(effects, where, color, 16 if grade == Judgement.Grade.PERFECT else 9)
	if grade == Judgement.Grade.PERFECT:
		camera.zoom = BASE_ZOOM * 1.025


func _on_note_missed(note: Note) -> void:
	var slime := note.view as Slime
	if is_instance_valid(slime):
		slime.splat()
	knight.hurt()
	Fx.lightning(effects, knight.position + Vector2(0, 22), 80.0)
	Fx.shake(camera, 3.0)


func _on_hold_finished(note: Note, completed: bool) -> void:
	var slime := note.view as Slime
	var where := slime.position + Vector2(0, -10) if is_instance_valid(slime) else Vector2(SLIME_TARGET_X, -10)
	if completed:
		if is_instance_valid(slime):
			slime.defeat(1.0)
		Fx.sparkle(effects, where, Judgement.COLORS[Judgement.Grade.PERFECT], 24, 90.0)
		Fx.popup(effects, where + Vector2(0, -14), "HOLD!", Judgement.COLORS[Judgement.Grade.PERFECT])
	else:
		if is_instance_valid(slime):
			slime.splat()
		knight.hurt()
		Fx.shake(camera, 2.0)


func _on_beat(index: int, is_downbeat: bool) -> void:
	var energy := song.energy[index] if index < song.energy.size() else 0.5
	knight.pulse(1.0 if is_downbeat else 0.5)
	track.pulse_beat(1.0 if is_downbeat else 0.5)
	camera.zoom = BASE_ZOOM * (1.0 + (0.035 if is_downbeat else 0.015) * (0.5 + energy))
	if GameState.is_fever():
		Fx.sparkle(effects, knight.position + Vector2(0, 10), Color(1, 0.6, 0.15), 8, 50.0)


func _on_failed() -> void:
	knight.die()
	Fx.lightning(effects, knight.position + Vector2(0, 22), 90.0)
