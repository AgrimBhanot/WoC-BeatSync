extends Node2D
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var camera_2d: Camera2D = $CharacterBody2D/Camera2D

@onready var bg: TileMapLayer = $bg
@onready var timer: Timer = $Timer

@onready var tile_map: TileMapLayer = $TileMapLayer
var beats = Global.global_variable[Global.global_variable[0]]["rhythms"]
var duration = int(Global.global_variable[Global.global_variable[0]]["duration"])+1
var last = 0
var max_height = 0

@export var map_length: int = int((PlayerWfc.SPEED*duration)/16)+5
#=================================================>
# Tile positions for each variable
var a = Vector2i(0, 0) #THIS IS GRASS
var b = Vector2i(9, 3) #THIS IS LADDER
var c = Vector2i(1, 2) #JUMP INDICATOR
var d = {1 : Vector2i(5,3),2 : Vector2i(0,3),3:Vector2i(0,8),4:Vector2i(0,3)
,5:Vector2i(4,8),6:Vector2i(8,5),7:Vector2i(1,6),8 : Vector2i(2,4),9 : Vector2i(3,7)}
#TREES- 1(YELLOW), 2 - (GREEN), 3-7 -> (DECORATIONS), 8-(PALM) 9-(BASE)
var e = Vector2i(1,12)
var dict = {"grass": a, "ladder": b, "jump": c,4:d,"enemy":e}
#========================================================================>
func set_tile(x,y,block):
	tile_map.set_cell(Vector2i(x, y), 0, block, 0)



func generate_bg():
	for l in range(-20,map_length+50):
		for b in range(-20,0):
			bg.set_cell(Vector2i(l, -b), 0, Vector2i(0,13), 0)
		for b in range(0,1):
			bg.set_cell(Vector2i(l, -b), 0, Vector2i(0,12), 0)
		for b in range(1,max_height-5):
			bg.set_cell(Vector2i(l, -b), 0, Vector2i(0,11), 0)
		for b in range(max_height-5,max_height-4):
			bg.set_cell(Vector2i(l, -b), 0, Vector2i(0,10), 0)
		for b in range(max_height-4,max_height+40):
			bg.set_cell(Vector2i(l, -b), 0, Vector2i(0,09), 0)

func generate_1d_map():

	# Variables
	var current_pos = 0  
	var pos_y = 0
	var gaps_allowed = 0.2 * map_length  # Max gaps allowed (20% of map length)
	var gaps_created = 0
	var store_up = 0
	var store_gap = 0

	while current_pos < map_length:
#		FOR CREATING G A P S------>
		if (gaps_created < gaps_allowed and randi() % 10 < 2) and current_pos-store_gap>4:
			gaps_created += 1
			set_tile(current_pos, pos_y, dict["jump"])

			#=========================================================
			set_tile(current_pos+1, pos_y, dict["jump"])
			#map.append(1)
			#================================================
			current_pos += 2
			var gap_size = 4  
			current_pos += gap_size

			set_tile(current_pos, pos_y, dict["grass"])

			store_gap = current_pos  
			current_pos += 1
#		FOR CREATING WORLD ---------->
		else:
			var random_choice = randi() % 10
#		NORMAL HORIONTAL GENERATION---------->
			if random_choice < 9 or current_pos-store_up<4: 
				tile_map.set_cell(Vector2i(current_pos, pos_y), 0, dict["grass"], 0)

#		TREE AND STUFF GENERATION------>
				var tree_gen = randi()%10
				if tree_gen < 3:
					var which_tree = 1+randi()%9
					if which_tree in [1,2,4]:
						set_tile(current_pos,pos_y-2,dict[4][which_tree])
					
					elif which_tree in [8,9]:
						set_tile(current_pos,pos_y-1,dict[4][9])
						set_tile(current_pos,pos_y-3,dict[4][8])
					
					else:
						set_tile(current_pos,pos_y-1,dict[4][which_tree])

#        UPS AND DOWNS IN G A M E---------->
			else:
				var up_down = [1,-1,1][randi()%3]
				var gu = 3+randi()%3
#				U P--------->
				if up_down == 1:

					for up in range(0,gu):
						pos_y -= 1
						set_tile(current_pos, pos_y,dict["ladder"])

						max_height+=1
				#D O W N--------------->
				else:

					for down in range(0,3):

						set_tile(current_pos, pos_y,dict["ladder"])
						pos_y += 1

						max_height -= 1
				store_up = current_pos
			current_pos += 1
	return Vector2i(current_pos,pos_y)





var i = 0  
var beat_tolerance = 0.08  
var timer_duration = beats[beats.size() - 1]  
var z_index_reset_time = 0.42  # Time to keep z_index = 0
var count =0

var z_index_active = false  # Tracks if z_index = 0
var z_index_timer = 0.0     # Countdown for resetting z_index

func _ready() -> void:
	last = generate_1d_map()
	camera_2d.limit_right = 16*(last.x + 20)
	for i in range(25):
		set_tile(last.x+i,last.y,dict["grass"])
	generate_bg()
	timer.set_wait_time(timer_duration)
	timer.one_shot = true
	timer.start()

var dont = 0
func _process(delta: float) -> void:
	var time_passed = beats[beats.size() - 1] - timer.time_left

	if timer.time_left <1.5 and dont==0:
		var data = resources.loader()
		if data.progress+Global.fill>750:
			data.title = data.upgrade(data.title)["TITLE"]
			data.tag = data.upgrade(data.title)["TAG"]
			data.progress = data.progress+Global.fill-750
		else:
			data.progress = data.progress+Global.fill
		resources.save(data) 
		dont=1


	if i < beats.size():
		if abs(time_passed - beats[i]) <= beat_tolerance:
			$CharacterBody2D/Camera2D/Sprite2D.z_index = 0
			z_index_active = true
			$CharacterBody2D/player.z_index = 2
			z_index_timer = z_index_reset_time  

			i += 1 

			#print("Time Passed:", time_passed)

	
	if z_index_active:
		z_index_timer -= delta
		if Input.is_action_just_pressed("kill") and count==0:
			Global.fill += 100 / beats.size()
 
			$CharacterBody2D/Camera2D/Sprite2D.z_index = -1
			$CharacterBody2D/player.z_index = -3
			$CharacterBody2D/fire.z_index = -1
			$CharacterBody2D/fire.play("default")
			count = 1
		#elif PlayerWfc.miss != 1:
			#$AudioStreamPlayer2.play()
			#print('yooooooooooo')
			
		
		if z_index_timer <= 0:
			$CharacterBody2D/Camera2D/Sprite2D .z_index = -1
			$CharacterBody2D/player.z_index = -3
			z_index_active = false
			count = 0


	#if time_passed - 0.125 <= 0.05:
		#audio_stream_player_2d.play()


	if int((Global.game2_pos_x)/16)<last.x+4:
		if tile_map.get_cell_atlas_coords(Vector2i(int((Global.game2_pos_x)/16),int(Global.game2_pos_y/16)+1))==Vector2i(1,2):
			Global.game2_signal = 1
	else:
		Global.game2_signal = 2


func _on_fire_animation_finished() -> void:
	$CharacterBody2D/fire.z_index = -4 # Replace with function body.
	$CharacterBody2D/fire.stop()

#var shift_gap = 0
#var scenes = ["res://wfc/worldgen.tscn","res://Scenes/test1.tscn"]
#func _on_timer_timeout() -> void:
	#if shift_gap==0:
		#timer.set_wait_time(10)
		#shift_gap=1
		#timer.start()
		#MusicMangement.stop()
	#if shift_gap==1:
		#if Global.global_variable[0]==Global.song_order.size():
			#
			#get_tree().change_scene_to_file("res://Scenes/Start.tscn")
		#else:
			#Global.global_variable[0]+=1
			#get_tree().change_scene_to_file(scenes[randi()%2])
