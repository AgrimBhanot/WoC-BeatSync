extends Area2D



func _on_body_entered(body: Node2D) -> void:
	$Timer.start() # Replace with function body.
	print('yo')
	Global.fill= 0

func _on_timer_timeout() -> void:
	get_tree().reload_current_scene() # Replace with function body.
	MusicMangement.stop()
	Global.reset()
	MusicMangement.play_current_track()
