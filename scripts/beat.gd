extends Area2D
@onready var ray_cast_2d: RayCast2D = $RayCast2D
@onready var timer: Timer = $Timer
@onready var down: AnimatedSprite2D = $down
@onready var up: AnimatedSprite2D = $up


signal kill
var k = [1,-1,1][randi()%3]
func _ready() -> void:
	if k == 1:
		up.visible = true
		down.visible = false
	elif k==-1:
		up.visible = false
		down.visible = true
	#timer.start()
	
func _process(delta: float) -> void:

	if position.x <=6  and position.x >= -6:
		if (Input.is_action_just_pressed("up arrow") and k==1) or (Input.is_action_just_pressed("down") and k == -1):
			Global.signall = 0
			#Global.attack = 100
			Global.game1score += 10
			get_parent().get_child(1).increase(-1)

	elif ray_cast_2d.is_colliding():

		get_parent().get_child(1).increase(1)



	position.x -=50*delta
