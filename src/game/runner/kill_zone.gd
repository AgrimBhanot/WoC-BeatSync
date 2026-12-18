extends Area2D
## Bottom of the runner level: falling in restarts the level after a short delay.

@onready var _timer: Timer = $Timer


func _ready() -> void:
	body_entered.connect(func(_body: Node2D): _timer.start())
	_timer.timeout.connect(GameFlow.restart_level)
