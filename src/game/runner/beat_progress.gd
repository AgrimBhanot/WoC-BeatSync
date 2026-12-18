extends Control
## Radial bar showing how many beats the player has hit in runner mode.

@onready var _bar: TextureProgressBar = $TextureProgressBar


func set_progress(value: float) -> void:
	_bar.value = value
