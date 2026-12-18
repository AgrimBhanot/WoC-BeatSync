class_name Fx
extends RefCounted
## Small fire-and-forget visual effects shared by the game modes: text popups,
## sword slashes, smoke, sparkles, lightning and camera shake. Every effect
## frees itself when it is done.

const FONT := preload("res://assets/fonts/PixelOperator8-Bold.ttf")


## Text that floats up and fades out, e.g. "PERFECT".
static func popup(parent: Node, position: Vector2, text: String, color: Color, font_size: int = 8) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", maxi(2, font_size / 3))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.z_index = 50
	parent.add_child(label)
	label.size = Vector2(120, font_size + 4)
	label.position = position - Vector2(60, font_size)
	label.pivot_offset = label.size / 2.0
	label.scale = Vector2(0.6, 0.6)
	var tween := label.create_tween()
	tween.tween_property(label, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "position:y", label.position.y - 10.0, 0.45)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.45).set_delay(0.15)
	tween.tween_callback(label.queue_free)


## A white crescent swing at [param position]. [param direction] is 1 for a
## swing to the right, -1 to the left.
static func slash(parent: Node, position: Vector2, direction: float = 1.0, color: Color = Color.WHITE, radius: float = 12.0) -> void:
	var line := Line2D.new()
	line.width = 3.0
	line.default_color = color
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.width_curve = Curve.new()
	line.width_curve.add_point(Vector2(0, 0.1))
	line.width_curve.add_point(Vector2(0.5, 1.0))
	line.width_curve.add_point(Vector2(1, 0.1))
	for i in 9:
		var angle := lerpf(-PI * 0.45, PI * 0.45, i / 8.0)
		line.add_point(Vector2(cos(angle) * radius * direction, sin(angle) * radius))
	line.position = position
	line.z_index = 40
	parent.add_child(line)
	line.scale = Vector2(0.5, 0.5)
	var tween := line.create_tween()
	tween.tween_property(line, "scale", Vector2(1.15, 1.15), 0.12).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(line, "modulate:a", 0.0, 0.18).set_delay(0.05)
	tween.tween_callback(line.queue_free)


## A smoke puff, [param size] pixels wide.
static func smoke(parent: Node, position: Vector2, size: float = 20.0) -> void:
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = SpriteSheets.smoke()
	sprite.scale = Vector2.ONE * size / 256.0
	sprite.position = position
	sprite.z_index = 30
	parent.add_child(sprite)
	sprite.animation_finished.connect(sprite.queue_free)
	sprite.play("puff")


## A burst of small square sparks.
static func sparkle(parent: Node, position: Vector2, color: Color, amount: int = 14, speed: float = 60.0) -> void:
	var particles := CPUParticles2D.new()
	particles.one_shot = true
	particles.emitting = false
	particles.amount = amount
	particles.lifetime = 0.45
	particles.explosiveness = 0.95
	particles.direction = Vector2.UP
	particles.spread = 180.0
	particles.gravity = Vector2(0, 160)
	particles.initial_velocity_min = speed * 0.5
	particles.initial_velocity_max = speed
	particles.scale_amount_min = 1.0
	particles.scale_amount_max = 2.0
	particles.color = color
	var fade := Gradient.new()
	fade.set_color(0, color)
	fade.set_color(1, Color(color, 0.0))
	particles.color_ramp = fade
	particles.position = position
	particles.z_index = 45
	parent.add_child(particles)
	particles.finished.connect(particles.queue_free)
	particles.emitting = true


## A lightning bolt striking down onto [param position], [param height] pixels tall.
static func lightning(parent: Node, position: Vector2, height: float = 60.0) -> void:
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = SpriteSheets.lightning()
	sprite.scale = Vector2.ONE * height / 853.0
	sprite.position = position - Vector2(0, height / 2.0)
	sprite.z_index = 35
	parent.add_child(sprite)
	sprite.animation_finished.connect(sprite.queue_free)
	sprite.play("strike")


## Shakes a camera by moving its offset for [param duration] seconds.
static func shake(camera: Camera2D, strength: float = 3.0, duration: float = 0.25) -> void:
	if camera == null:
		return
	var tween := camera.create_tween()
	var steps := 6
	for i in steps:
		var falloff := 1.0 - float(i) / steps
		var offset := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * falloff
		tween.tween_property(camera, "offset", offset, duration / steps)
	tween.tween_property(camera, "offset", Vector2.ZERO, duration / steps)


## Quick colour flash on a CanvasItem (e.g. red when hurt).
static func flash(item: CanvasItem, color: Color, duration: float = 0.2) -> void:
	item.modulate = color
	var tween := item.create_tween()
	tween.tween_property(item, "modulate", Color.WHITE, duration)
