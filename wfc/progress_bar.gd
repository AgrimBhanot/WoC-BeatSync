extends Control




func fill(value):
	$TextureProgressBar.value = value
	
func _process(delta: float) -> void:
	fill(Global.fill)
