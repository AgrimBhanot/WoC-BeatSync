class_name Slime
extends Node2D
## A slime enemy that belongs to one note. Levels move it every frame from the
## song clock; it only knows how to look alive, die and celebrate.

var note: Note
var sprite: AnimatedSprite2D
var _dead := false


## [param purple] picks the purple slime (used for HIGH notes).
func _init(p_note: Note = null, purple: bool = false) -> void:
	note = p_note
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = SpriteSheets.slime(purple)
	sprite.offset = Vector2(0, -9) # feet at the node's origin
	add_child(sprite)
	sprite.play("move")
	sprite.frame = randi() % 8


func is_dead() -> bool:
	return _dead


## Knocked out by the player: flashes, flies off spinning and disappears.
func defeat(direction: float = 1.0) -> void:
	if _dead:
		return
	_dead = true
	sprite.play("hit")
	Fx.smoke(get_parent(), position + Vector2(0, -8), 26.0)
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "position", position + Vector2(40 * direction, -50), 0.45).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "rotation", TAU * direction, 0.45)
	tween.tween_property(self, "modulate:a", 0.0, 0.45).set_delay(0.1)
	tween.chain().tween_callback(queue_free)


## Reached the player: squashes and fades.
func splat() -> void:
	if _dead:
		return
	_dead = true
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "scale", Vector2(1.6, 0.4), 0.12)
	tween.tween_property(self, "modulate:a", 0.0, 0.3).set_delay(0.08)
	tween.chain().tween_callback(queue_free)
