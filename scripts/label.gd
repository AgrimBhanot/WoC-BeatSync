extends Label

func _process(delta: float) -> void:
	text = "HEALTH: " + str(Global.player_health)
