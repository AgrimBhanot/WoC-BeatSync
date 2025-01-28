extends Node2D
@onready var worldgen_2: Node2D = $"."

@onready var bg: TileMapLayer = $bg
@onready var timer: Timer = $Timer
var PURP_ENEMY = preload("res://Scenes/purp_enemy.tscn")
func spawn_e(x,y,j):
	var enemy = PURP_ENEMY.instantiate()
	enemy.position.x =   x
	enemy.position.y =  y
	get_child(6).add_child(enemy)
	enemy.i = j

@onready var tile_map: TileMapLayer = $TileMapLayer

var max_height = 0
var beatss = Global.global_variable[Global.global_variable[0]]["rhythms"]
#var beatss = Global.beat_timings
var block_pos_x = []
#var block_pos_y = []
@export var map_length: int = int(Global.SPEED*beatss[-1]/3)+150
#=================================================>
# Tile positions for each variable
var a = Vector2i(0, 0) #THIS IS GRASS
var b = Vector2i(9, 3) #THIS IS LADDER
var c = Vector2i(1, 2) #JUMP INDICATOR
var d = {1 : Vector2i(5,3),2 : Vector2i(0,3),3:Vector2i(0,8),4:Vector2i(0,3)
,5:Vector2i(4,8),6:Vector2i(8,5),7:Vector2i(1,6),8 : Vector2i(2,4),9 : Vector2i(3,7)}
#TREES- 1(YELLOW), 2 - (GREEN), 3-7 -> (DECORATIONS), 8-(PALM) 9-(BASE)
var e = Vector2i(1,12)
var dict = {"grass": a, "ladder": b, "jump": c,4:d,"enemy":e,"empty":Vector2i(4,15),"nth":Vector2i(5,15)}
#========================================================================>
func set_tile(x,y,block):
	$TileMapLayer.set_cell(Vector2i(x, y), 0, block, 0)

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
			current_pos += 1
			var gap_size = 4 + randi() % 8  
			current_pos += gap_size
			block_pos_x.append([current_pos-gap_size,current_pos])
			for i in range(current_pos-gap_size-1,current_pos+1):
				set_tile(i,pos_y-5,dict["grass"])

			set_tile(current_pos, pos_y, dict["jump"])
			store_gap = current_pos  
			current_pos += 1
		
#		FOR CREATING WORLD ---------->
		else:
			tile_map.set_cell(Vector2i(current_pos, pos_y), 0, dict["grass"], 0)


#	TREE AND STUFF GENERATION------>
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
			current_pos += 1
	for i in range(-20,current_pos+50):
		set_tile(i,-10,dict["empty"])
		set_tile(i,20,dict["empty"])


var positions = []
func _on_character_body_2d_ready() -> void:
	var mult = Global.multi_list
	var change = Global.change
	var beats = Global.global_variable[Global.global_variable[0]]["rhythms"]
	#var beats  = Global.beat_timings
	beats.insert(0,0)
	var dis_store = 0
	var time_store = 0
	var cf = 0
	var multi = mult[0]

	var speed = Global.SPEED
	print(mult)
	for i in range(1, beats.size()):
		var x = (dis_store + multi*speed * (beats[i] - beats[i-1]))
		positions.append(int(x/16) +1)
		dis_store+=multi*speed * (beats[i] - beats[i-1])
		if i%5 == 0:
			multi = mult[int(i/5)]

	print(positions)

#########################################################################
func _ready() -> void:

	generate_1d_map()
	generate_bg()
	
	for i in range(positions.size()):
		if tile_map.get_cell_atlas_coords(Vector2i(positions[i],0))!=Vector2i(-1,-1):
			spawn_e(positions[i] * 16, -8, 0)
		else:
			spawn_e(positions[i] * 16, -56, 1)
##################################################################################################################
func _process(delta: float) -> void:
	$Camera2D.position.x = $CharacterBody2D.position.x

var curr = 0
