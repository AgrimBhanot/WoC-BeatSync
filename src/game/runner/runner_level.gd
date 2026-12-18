class_name RunnerLevel
extends ScrollingLevel
## Runner mode ("Beat Runner"): the knight runs to the music. Slimes on the
## ground are LOW notes (press DOWN to slash them), coins in the air are HIGH
## notes (press UP to jump and grab them). Hold notes leave a coin trail: keep
## the key held to roll along the ground or glide through the air.

const GROUND_Y := 0.0
const COIN_Y := -30.0
const JUMP_HEIGHT := 28.0
const JUMP_DURATION := 0.42
const GLIDE_Y := -24.0
## Seconds per ground style before the scenery changes.
const BIOME_LENGTH := 30.0
const BIOMES: Array[String] = ["grass", "sand", "stone", "pink", "ice"]

@onready var hero: AnimatedSprite2D = %Hero

var _jump_start := -100.0
var _hero_y := 0.0


func _controls_hint() -> String:
	return "DOWN / S : slash slimes      UP / W : jump for coins\nhold the key on trails      ESC : pause"


func _build_world() -> void:
	var background := WorldBuilder.make_parallax(WorldBuilder.BACKGROUNDS.pick_random(), 260.0)
	background.scroll_offset = Vector2(-200, -190)
	add_child(background)
	move_child(background, 0)
	var ground := WorldBuilder.make_layer("Ground")
	world.add_child(ground)
	var decorations := WorldBuilder.make_layer("Decorations")
	world.add_child(decorations)
	var tiles := int(world_length() / WorldBuilder.TILE)
	var biome_tiles := int(x_at(BIOME_LENGTH) / WorldBuilder.TILE)
	var start := -30
	var i := 0
	while start < tiles:
		var end := mini(start + biome_tiles, tiles)
		WorldBuilder.fill_strip(ground, start, end, 0, 5, BIOMES[i % BIOMES.size()])
		WorldBuilder.decorate(decorations, start, end, -1, 0.12)
		start = end
		i += 1
	hero.sprite_frames = SpriteSheets.knight()
	hero.play("run")
	hero.speed_scale = clampf(song.tempo / 120.0, 0.6, 1.6)
	hero.animation_finished.connect(func(): hero.play("run"))


func _spawn_note(note: Note) -> void:
	var x := x_at(note.time)
	var marker := Sprite2D.new()
	marker.texture = SpriteSheets.arrow("up" if note.lane == Note.Lane.HIGH else "down")
	marker.scale = Vector2.ONE * 9.0 / 885.0
	marker.modulate = Color(LaneTrack.LANE_COLORS[note.lane], 0.8)
	if note.lane == Note.Lane.LOW:
		var slime := Slime.new(note, false)
		slime.position = Vector2(x + 10.0, GROUND_Y)
		slime.sprite.flip_h = false
		marker.position = Vector2(0, -30)
		slime.add_child(marker)
		objects.add_child(slime)
		note.view = slime
		if note.is_hold():
			make_trail(note, GROUND_Y - 8.0)
	else:
		var coin := Coin.new(1.0)
		coin.position = Vector2(x, COIN_Y)
		marker.position = Vector2(0, -14)
		coin.add_child(marker)
		objects.add_child(coin)
		note.view = coin
		if note.is_hold():
			make_trail(note, GLIDE_Y - 6.0)


func _update_level(time: float, delta: float) -> void:
	super(time, delta)
	hero.position.x = x_at(time)
	var target_y := GROUND_Y
	var since_jump := time - _jump_start
	if judge.is_holding(Note.Lane.HIGH):
		target_y = GLIDE_Y + sin(time * 10.0) * 1.5
	elif since_jump < JUMP_DURATION:
		target_y = GROUND_Y - JUMP_HEIGHT * sin(PI * since_jump / JUMP_DURATION)
	_hero_y = lerpf(_hero_y, target_y, minf(1.0, 25.0 * delta))
	hero.position.y = _hero_y
	if judge.is_holding(Note.Lane.LOW) and hero.animation != &"roll":
		hero.play("roll")


func _on_lane_pressed(lane: Note.Lane, note: Note) -> void:
	if lane == Note.Lane.HIGH:
		_jump_start = MusicManager.song_time()
		play_sound("jump", 1.1)
	else:
		Fx.slash(effects, hero.position + Vector2(14, -10), 1.0, Color(1, 1, 1, 0.9 if note != null else 0.4), 10.0)


func _on_note_hit(note: Note, grade: Judgement.Grade) -> void:
	var color := Judgement.COLORS[grade]
	if note.view is Slime:
		var slime: Slime = note.view
		Fx.sparkle(effects, slime.position + Vector2(0, -8), color, 12)
		slime.defeat(1.0)
		play_sound("tap")
	elif note.view is Coin:
		var coin: Coin = note.view
		Fx.sparkle(effects, coin.position, color, 12)
		coin.collect()
		play_sound("coin", 1.0 + 0.1 * (2 - grade))
	if grade == Judgement.Grade.PERFECT:
		camera.zoom = ZOOM * 1.02


func _on_note_missed(note: Note) -> void:
	super(note)
	if note.view is Slime:
		(note.view as Slime).splat()
		hero.play("hit")
		Fx.flash(hero, Color(1, 0.3, 0.3))
		Fx.shake(camera, 3.0)
		play_sound("hurt")
	elif note.view is Coin:
		(note.view as Coin).fade()


func _on_hold_finished(note: Note, completed: bool) -> void:
	super(note, completed)
	if completed:
		Fx.popup(effects, hero.position + Vector2(0, -34), "NICE!", Judgement.COLORS[Judgement.Grade.PERFECT])
	else:
		hero.play("hit")
		Fx.shake(camera, 2.0)


func _on_beat(index: int, is_downbeat: bool) -> void:
	super(index, is_downbeat)
	if GameState.is_fever():
		Fx.sparkle(effects, hero.position + Vector2(-6, -8), Color(1, 0.6, 0.15), 6, 40.0)


func _on_failed() -> void:
	hero.speed_scale = 1.0
	hero.play("death")
