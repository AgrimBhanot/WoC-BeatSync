extends CharacterBody2D


var SPEED = 100.0         # Forward speed
var JUMP_VELOCITY = -500.0  # Adjusted for consistent vertical speed
var CLIMB_SPEED = -110.0    # Matches forward speed for climbing (negative for upward)
var GRAVITY = 500.0         # Adjusted gravity for smoother vertical motion

func _physics_process(delta: float) -> void:

	Global.game2_pos_x = round(position.x)
	Global.game2_pos_y = round(position.y)
	
	if Global.game2_signal != 2:
		if not is_on_floor():
			velocity.y += GRAVITY * delta * 3


		velocity.x = SPEED
	
		if Global.game2_signal==1:
			if Input.is_action_just_pressed("jump") and is_on_floor():
				velocity.y = -SPEED*5
			elif Input.is_action_pressed("jump"):
				velocity.x = SPEED*1.3
		if is_on_floor():
			Global.game2_signal = 0

		if is_on_wall():
			velocity.y = CLIMB_SPEED
		else:
			if not is_on_floor() and Global.game2_signal==0:
				velocity.x = 0

		move_and_slide()
	else:
		velocity.x = 75
		move_and_slide()
