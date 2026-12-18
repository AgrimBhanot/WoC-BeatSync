class_name GravityLevel
extends ScrollingLevel
## Gravity mode ("Gravity Flip"): the warrior runs through a corridor and can
## stand on the floor or the ceiling. Green slimes on the floor are LOW notes,
## purple slimes on the ceiling are HIGH notes. UP flips to the ceiling and
## strikes, DOWN flips back to the floor and strikes. Hold notes leave a coin
## trail on one side: keep the key held to stay there and collect it.

const FLOOR_Y := 0.0
const CEILING_Y := -96.0
## Seconds a flip takes.
const FLIP_TIME := 0.09
const BIOMES: Array[String] = ["stone", "sand", "pink", "ice", "grass"]
const BIOME_LENGTH := 30.0

@onready var hero: AnimatedSprite2D = %Hero

var _on_ceiling := false
var _hero_y := FLOOR_Y


func _controls_hint() -> String:
	return "UP / W : flip to the ceiling and strike      DOWN / S : flip to the floor and strike\nhold the key on trails      ESC : pause"


func _build_world() -> void:
	var background := WorldBuilder.make_parallax(WorldBuilder.BACKGROUNDS.pick_random(), 260.0, 0.2)
	background.scroll_offset = Vector2(-200, -180)
	background.modulate = Color(0.7, 0.7, 0.85)
	add_child(background)
	move_child(background, 0)
	var tiles := WorldBuilder.make_layer("Corridor")
	world.add_child(tiles)
	var decorations := WorldBuilder.make_layer("Decorations")
	world.add_child(decorations)
	var count := int(world_length() / WorldBuilder.TILE)
	var biome_tiles := int(x_at(BIOME_LENGTH) / WorldBuilder.TILE)
	var start := -30
	var i := 0
	var ceiling_row := int(CEILING_Y / WorldBuilder.TILE) - 1
	while start < count:
		var end := mini(start + biome_tiles, count)
		var style := BIOMES[i % BIOMES.size()]
		WorldBuilder.fill_strip(tiles, start, end, 0, 5, style)
		WorldBuilder.fill_strip(tiles, start, end, ceiling_row, 5, style, true)
		WorldBuilder.decorate(decorations, start, end, -1, 0.08)
		start = end
		i += 1
	hero.sprite_frames = SpriteSheets.desert_hero()
	hero.play("walk")
	hero.speed_scale = clampf(song.tempo / 110.0, 0.7, 1.6)
	hero.animation_finished.connect(_on_hero_animation_finished)


func _spawn_note(note: Note) -> void:
	var high := note.lane == Note.Lane.HIGH
	var slime := Slime.new(note, high)
	slime.position = Vector2(x_at(note.time) + 12.0, CEILING_Y if high else FLOOR_Y)
	if high:
		slime.scale.y = -1.0
	var marker := Sprite2D.new()
	marker.texture = SpriteSheets.arrow("up" if high else "down")
	marker.scale = Vector2(1.0, -1.0 if high else 1.0) * 9.0 / 885.0
	marker.position = Vector2(0, -30)
	marker.modulate = Color(LaneTrack.LANE_COLORS[note.lane], 0.8)
	slime.add_child(marker)
	objects.add_child(slime)
	note.view = slime
	if note.is_hold():
		make_trail(note, CEILING_Y + 10.0 if high else FLOOR_Y - 10.0)


func _update_level(time: float, delta: float) -> void:
	super(time, delta)
	if judge.is_holding(Note.Lane.HIGH):
		_on_ceiling = true
	elif judge.is_holding(Note.Lane.LOW):
		_on_ceiling = false
	var target := CEILING_Y if _on_ceiling else FLOOR_Y
	_hero_y = move_toward(_hero_y, target, absf(CEILING_Y) / FLIP_TIME * delta)
	hero.position = Vector2(x_at(time), _hero_y)
	hero.flip_v = _hero_y < (CEILING_Y + FLOOR_Y) / 2.0
	hero.offset.y = 41.0 if hero.flip_v else -41.0


func _on_lane_pressed(lane: Note.Lane, note: Note) -> void:
	var to_ceiling := lane == Note.Lane.HIGH
	if to_ceiling != _on_ceiling:
		play_sound("jump", 0.9 if to_ceiling else 1.1)
	_on_ceiling = to_ceiling
	if hero.animation != &"death":
		hero.play("attack")
	if note == null:
		var y := CEILING_Y + 12.0 if to_ceiling else FLOOR_Y - 12.0
		Fx.slash(effects, Vector2(x_at(MusicManager.song_time()) + 14.0, y), 1.0, Color(1, 1, 1, 0.4), 9.0)


func _on_note_hit(note: Note, grade: Judgement.Grade) -> void:
	var slime := note.view as Slime
	if not is_instance_valid(slime):
		return
	var color := Judgement.COLORS[grade]
	var where := slime.position + Vector2(0, 8.0 if note.lane == Note.Lane.HIGH else -8.0)
	Fx.slash(effects, where, 1.0, Color(0.6, 0.95, 1.0), 12.0)
	Fx.sparkle(effects, where, color, 14 if grade == Judgement.Grade.PERFECT else 8)
	slime.defeat(1.0)
	play_sound("tap")
	if grade == Judgement.Grade.PERFECT:
		camera.zoom = ZOOM * 1.02


func _on_note_missed(note: Note) -> void:
	super(note)
	var slime := note.view as Slime
	if is_instance_valid(slime):
		slime.splat()
	if hero.animation != &"death":
		hero.play("hurt")
	Fx.flash(hero, Color(1, 0.3, 0.3))
	Fx.shake(camera, 3.0)
	play_sound("hurt")


func _on_hold_finished(note: Note, completed: bool) -> void:
	super(note, completed)
	if completed:
		Fx.popup(effects, hero.position + Vector2(0, 30 if _on_ceiling else -40), "NICE!", Judgement.COLORS[Judgement.Grade.PERFECT])
	else:
		Fx.shake(camera, 2.0)


func _on_beat(index: int, is_downbeat: bool) -> void:
	super(index, is_downbeat)
	if GameState.is_fever():
		Fx.sparkle(effects, hero.position + Vector2(-8, 16 if _on_ceiling else -16), Color(1, 0.6, 0.15), 6, 40.0)


func _on_failed() -> void:
	hero.speed_scale = 1.0
	hero.play("death")


func _on_hero_animation_finished() -> void:
	if hero.animation != &"death":
		hero.play("walk")
