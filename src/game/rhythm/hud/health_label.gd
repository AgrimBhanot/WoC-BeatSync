extends Label
## "HEALTH: n" text in the rhythm HUD.

func _ready() -> void:
	GameState.health_changed.connect(_show)
	_show(GameState.health)


func _show(health: int) -> void:
	text = "HEALTH: %d" % health
