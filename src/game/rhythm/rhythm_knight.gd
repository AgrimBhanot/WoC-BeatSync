class_name RhythmKnight
extends CharacterBody2D
## The knight in rhythm mode. It stands still and reacts to the music: bobs on
## the beat, swings at slimes, flips for high notes and gets struck on a miss.

@onready var body: AnimatedSprite2D = $AnimatedSprite2D
@onready var lightning_sound: AudioStreamPlayer = $LightningSound

var _body_position: Vector2
var _body_scale: Vector2
var _move_tween: Tween


func _ready() -> void:
	body.sprite_frames = SpriteSheets.knight()
	body.play("idle")
	body.animation_finished.connect(_on_animation_finished)
	_body_position = body.position
	_body_scale = body.scale


## Quick lunge forward; for high notes a jumping roll.
func attack(high: bool) -> void:
	if body.animation == &"death":
		return
	if _move_tween != null:
		_move_tween.kill()
	body.position = _body_position
	_move_tween = create_tween()
	if high:
		body.play("roll")
		_move_tween.tween_property(body, "position", _body_position + Vector2(6, -16), 0.09).set_ease(Tween.EASE_OUT)
		_move_tween.tween_property(body, "position", _body_position, 0.16).set_ease(Tween.EASE_IN)
	else:
		_move_tween.tween_property(body, "position", _body_position + Vector2(7, 0), 0.05)
		_move_tween.tween_property(body, "position", _body_position, 0.1)


func hurt() -> void:
	if body.animation == &"death":
		return
	body.play("hit")
	Fx.flash(body, Color(1, 0.3, 0.3))
	lightning_sound.play()


func die() -> void:
	body.play("death")


## Squash-and-stretch bounce on a beat.
func pulse(strength: float) -> void:
	body.scale = _body_scale * Vector2(1.0 + 0.06 * strength, 1.0 - 0.08 * strength)
	create_tween().tween_property(body, "scale", _body_scale, 0.15)


func _on_animation_finished() -> void:
	if body.animation != &"death":
		body.play("idle")
