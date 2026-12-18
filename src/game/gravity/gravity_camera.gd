extends Camera2D
## Gravity mode HUD (attached to the camera): health bar and label.

@onready var health_bar: TextureProgressBar = $HealthBar
@onready var health_label: Label = $HealthBar/HealthLabel


func _ready() -> void:
	var level := owner as GravityLevel
	health_bar.max_value = GravityLevel.MAX_HEALTH
	level.health_changed.connect(_show_health)
	_show_health(level.health)


func _show_health(health: int) -> void:
	health_bar.value = health
	health_label.text = "HEALTH: %d" % health
