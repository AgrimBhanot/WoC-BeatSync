extends Node
var change_song = 0
var next_beat_index = 0  
var store = []
var stop_start = 11
var inc =0

@onready var node_1: Node = $"."

var beat_scene = preload("res://Scenes/arrows.tscn")
var enemy_scene2 = preload("res://Scenes/enemy.tscn")
##############################################
#func spawn_beats():
	##var e = get_node("%RigidBody2D")
	#var enemy = enemy_scene2.instantiate()
	#enemy.position.x =   200 
	#enemy.position.y =  75
	#add_child(enemy)
	#return (enemy.get_instance_id())
#func spawn_enemy(start_stop:String):
	#var enemy = beat_scene.instantiate()
	#var x =0
	#var y = 0
	#var check = 0
	#while check!=2:
		#if x> -85 and x<85:
			#x= randi_range(-180,180)
		#elif y >-100 and y <10:
			#y = randi_range(-110,90)
		#else:
			#check = 2
	#enemy.position = Vector2(x, y) 
	##enemy.position.y = 75
	#add_child(enemy)
	#if Global.stop == 1 and start_stop=="stop":
		#enemy.stop()
	#elif start_stop=="start":
		#pass
	#return enemy.get_instance_id()
func spawn_beats_and_enemies(container: Node, beat_scene: PackedScene, enemy_scene: PackedScene) -> void:
	var parent_node = Node.new()
	parent_node.name = "BeatAndEnemyGroup" 

	var beat_instance = beat_scene.instantiate()
	var enemy_instance = enemy_scene.instantiate()

	
	beat_instance.position = Vector2(200,75)
	var x =0
	var y = 0
	var check = 0
	while check!=2:
		if x> -85 and x<85:
			x= randi_range(-180,180)
		elif y >-100 and y <10:
			y = randi_range(-110,90)
		else:
			check = 2
	enemy_instance.position = Vector2(x,y)  # Example offset for the enemy

	# Add beat and enemy as children to the parent node
	parent_node.add_child(beat_instance)
	parent_node.add_child(enemy_instance)

	# Add the parent node to the provided container
	container.add_child(parent_node)

	

####################################################
@onready var timer: Timer = $Timer
#var json_data = "res://json data/Music_Metadata.json"
#var json_data = load_json(file_path)
var json_data = Global.global_variable[Global.global_variable[0]]


var size = false
func _ready() -> void:
	print(Global.global_variable[0])
	print(Global.global_variable)
	#print(json_data)
	timer.set_wait_time(json_data["duration"])
	timer.start()



var index = 10
func _process(delta: float) -> void:
	if Global.player_health<=0:
		Global.reset()
		get_tree().reload_current_scene() 
		MusicMangement.stop()

	var time_elapsed = json_data["duration"]-timer.time_left
	if abs(time_elapsed-(4-json_data["rhythms"][0]))<0.005 and index==10:
		index=1
		if Global.global_variable[0]==1 :
			MusicMangement.play_current_track()
		else:
			MusicMangement.next_track()


#
	if next_beat_index<json_data["rhythms"].size() and time_elapsed>=json_data["rhythms"][next_beat_index]:
		spawn_beats_and_enemies(node_1,beat_scene,enemy_scene2)
		next_beat_index+=1
	if next_beat_index==json_data["rhythms"].size():
		next_beat_index+=1
		var data = resources.loader()
		if data.progress+Global.game1score>750:
			var upgrad_data = data.upgrade(data.title)
			print(upgrad_data)
			data.title = upgrad_data["TITLE"]
			data.tag = upgrad_data["TAG"]
			data.progress = data.progress+Global.game1score-750
		else:
			data.progress = data.progress+Global.game1score
		resources.save(data) 
