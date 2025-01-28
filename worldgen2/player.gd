extends CharacterBody2D
var yo = 0
var index = 0
var start = false
var wait = 2
@onready var texture_progress_bar: TextureProgressBar = $TextureProgressBar
@onready var new_player: AnimatedSprite2D = $new_player
@onready var label: Label = %Label

@onready var timer: Timer = $Timer
#const SPEED = 112.0           # Base forward speed
#const GRAVITY = 400.0         # Gravity for consistent vertical motion
var beat_index = 4            # Initial index for calculating speed multiplier
var speed_multiplier = 1.0    # Default speed multiplier

# Rhythm timings in seconds (example data)
#var beat_timings = Global.global_variable[Global.global_variable[0]]["rhythms"]
var beat_timings = Global.beat_timings

func _ready() -> void:
	$AnimatedSprite2D.z_index = -20

	beat_timings.insert(0,0)
	print(beat_timings)
	timer.set_wait_time(beat_timings[-1]+5)
	var rem = beat_timings.size()%5
	timer.start()
	timer.one_shot = true
#
	for i in range((beat_timings.size()-rem)/5):
		if 5*i + 5 >= beat_timings.size():
			break
			
		Global.multi_list.append(5/(beat_timings[5*i+5]-beat_timings[5*i]))
		#print(beat_timings[5*i+5]-beat_timings[5*i])
		Global.change.append(beat_timings[5*i+5])
	if rem !=0:
		#for i in range(5):
		Global.multi_list.append(1)
		
		Global.change.append(beat_timings[-1])
	print(Global.multi_list)
	

func _physics_process(delta: float) -> void:
	if start:
		wait-=delta
	if wait <=0:
		start = false
		wait = 2
		get_tree().reload_current_scene() # Replace with function body.
		MusicMangement.stop()
		Global.reset()
		MusicMangement.play_current_track()
	label.text = ":coins: "+str(int(100*Global.g3_score/beat_timings.size()))
	var elapsed_time = 5+beat_timings[-1] - timer.time_left
	if Global.g3_sig == 1:
		new_player.play("hurt")
		Global.g3_sig=0
	if Global.g3_player_health<=0:
		new_player.play("death")
		start = true
		z_index = 30
	if Input.is_action_just_pressed("down"):
		new_player.play("attack")
	## Update the speed multiplier based on beats
	#if yo == 0:
		#if elapsed_time <= beat_timings[beat_index]:
			#if beat_index >= 4:
				#speed_multiplier = calculate_multiplier(beat_index)
			#else:
				#speed_multiplier = 1.0
		#else:
		## Move to the next interval of 5 beats
			#update_beat_index()
	if elapsed_time <= Global.change[index]:
	# Update velocity based on the current multiplier
		velocity.x = Global.SPEED * Global.multi_list[index]
	else:
		if index+1<Global.change.size():
			index+=1
		else:
			var dont = 0
			if dont==0:
				var data = resources.loader()
				if data.progress+int(100*Global.g3_score/beat_timings.size())>750:
					data.title = data.upgrade(data.title)["TITLE"]
					data.tag = data.upgrade(data.title)["TAG"]
					data.progress = data.progress+Global.fill-750
				else:
					data.progress = data.progress+Global.fill
				resources.save(data) 
				dont=1
	#if abs(beat_timings[yo]-elapsed_time)<0.05: 
		#print(elapsed_time)
		#if yo+1<beat_timings.size():
			#yo+=1
	if Input.is_action_pressed("ui_accept") and z_index!=30:
		velocity -= get_gravity()*delta*15
		new_player.flip_v = true

	else:
		velocity += get_gravity()*delta*15
		new_player.flip_v = false
	move_and_slide()
	#if Input.is_action_just_pressed("down") and Global.g3_sig == 2:
		#Global.g3_sig = 3
		#print("yes")



	# Update global positions for external use
	#Global.g3_pos_x = position.x
	#Global.g3_pos_y = position.y

#func calculate_multiplier(index: int) -> float:
	## Calculate the multiplier using the difference between the current and 5th previous beat
	#return round(500.0 / (beat_timings[index] - beat_timings[index - 4])) / 100.0
#
#func update_beat_index() -> void:
	#if beat_index + 5 < beat_timings.size():
		#beat_index += 5
	#elif beat_index < beat_timings.size() - 1:
		#beat_index = beat_timings.size() - 1
	#else:
		#speed_multiplier = 1.0  # Default when at the end of the rhythm
		#print("Reached the end of rhythms.")
		#yo = -1


func _on_new_player_animation_finished() -> void:
	new_player.play("walk")
