class_name Coin
extends Node2D
## A spinning coin. Used for HIGH notes and for the trails of hold notes.

var sprite: AnimatedSprite2D
var collected := false


func _init(size: float = 1.0) -> void:
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = SpriteSheets.coin()
	sprite.scale = Vector2(size, size)
	add_child(sprite)
	sprite.play("spin")
	sprite.frame = randi() % 12


## Picked up: pops upwards and fades.
func collect() -> void:
	if collected:
		return
	collected = true
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "position:y", position.y - 18.0, 0.3).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2(1.6, 1.6), 0.3)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.chain().tween_callback(queue_free)


## Missed: turns grey and drops away.
func fade() -> void:
	if collected:
		return
	collected = true
	modulate = Color(0.5, 0.5, 0.55, 0.8)
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "position:y", position.y + 20.0, 0.5).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	tween.chain().tween_callback(queue_free)
