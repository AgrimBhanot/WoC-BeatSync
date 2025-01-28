extends TextureProgressBar


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
var reset_time = 0
func _process(delta: float) -> void:
	value = Global.game1score
	if Global.game1score>100:
		$Label.text = "PERFECTO!"
		if Global.player_health<90:
			Global.player_health+=10
		Global.game1score = 0
		reset_time = 1
	if reset_time>0:
		reset_time-=delta
	elif reset_time<0.1:
		$Label.text = ""
		
