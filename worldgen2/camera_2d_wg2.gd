extends Camera2D
@onready var texture_progress_bar: TextureProgressBar = $TextureProgressBar
@onready var health: Label = $TextureProgressBar/health




# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	texture_progress_bar.value = Global.g3_player_health
	health.text = "HEALTH: " + str(Global.g3_player_health)
