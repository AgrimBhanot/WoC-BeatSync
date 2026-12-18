extends Node
## Shows one of the background images at random (the others stay off-screen).

func _ready() -> void:
	var backgrounds := get_children().filter(func(child): return child is Sprite2D)
	if not backgrounds.is_empty():
		backgrounds.pick_random().position = Vector2.ZERO
