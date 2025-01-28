extends Area2D
var i = 0
var nott = 0
var wait = 0.5
var start = false
func _process(delta: float) -> void:
	var player = get_parent().get_parent().get_child(3)
	var positions = player.position
	var ani = player.get_child(3)

	if abs(position.distance_squared_to(positions)-256)<=220:
		if Input.is_action_just_pressed("down"):
			Global.g3_player_health+=2
			Global.g3_score +=1
			queue_free()

	if position.x+1024 < positions.x:
		queue_free()
	if position.x+20 < positions.x and nott ==0:
		Global.g3_player_health-=10
		nott = 1
		Global.g3_sig = 1
		#print(Global.player_health)
	if i!=0:
		$AnimatedSprite2D.flip_v = true
		
