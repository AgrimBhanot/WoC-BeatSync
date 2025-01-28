extends Area2D
class_name ENEMY

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var timer: Timer = $Timer
@onready var timer_2: Timer = $Timer2

var speed = 5
func remove(a:Array):
	var new = []
	for i in range(a.size()):
		if is_instance_valid(a[i]):
			new.append(a[i])
	return new
	

	
var size = 0
var direction = 1
var per = 1
var perfect = 0
func _process(delta: float) -> void:
	#var size = Global.enemies.size()
	if Global.position.x <= position.x:
		position.x -= per*direction*speed*delta
		animated_sprite_2d.flip_h = true
	if Global.position.x >= position.x:
		position.x += per*direction*speed*delta
		animated_sprite_2d.flip_h = false
	if Global.position.y <= position.y:
		position.y -= per*direction*speed*delta
	if Global.position.y >= position.y:
		position.y += per*direction*speed*delta
	if position.distance_squared_to(Global.position)<=220:
		Global.player_health -= 5
		if get_parent()!=null:
			increase(1)
		Global.lightning = 1

		
func increase(inte):
	if inte!=-1:
		Global.lightning = inte
		$AnimatedSprite2D.z_index = -10
		$AnimatedSprite2D2.z_index = 2
		$AnimatedSprite2D2.play()
		timer.wait_time = 0.25
		timer.start()
	else:
		$AnimatedSprite2D.z_index = -10
		$AnimatedSprite2D2.z_index = 2
		$AnimatedSprite2D2.play()
		timer.wait_time = 0.1
		perfect = 1
		timer.start()

func power_up():
	speed = 15
	direction = -1
	timer_2.start()

func _on_timer_timeout() -> void:
	if perfect==0:
		Global.player_health-=5
		if Global.game1score>10:
			Global.game1score-=10
		get_parent().queue_free()
	else:
		get_parent().queue_free()
		perfect = 0

func stop():
	per= 0

func start():
	per =1 

func _on_timer_2_timeout() -> void:
	direction = 1 
	speed = 5
