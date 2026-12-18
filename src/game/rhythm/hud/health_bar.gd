extends TextureProgressBar
## Health bar in the rhythm HUD.

func _ready() -> void:
	max_value = GameState.MAX_HEALTH
	GameState.health_changed.connect(func(health: int): value = health)
	value = GameState.health
