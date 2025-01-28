extends Node
@onready var button_6: Button = $Button6
@onready var button_5: Button = $Button5
@onready var button: Button = $Button
@onready var button_3: Button = $Button3
@onready var button_4: Button = $Button4
@onready var title: Label = $title
@onready var tag: Label = $tag
@onready var texture_progress_bar: TextureProgressBar = $TextureProgressBar
@onready var easy: Button = $easy
@onready var medium: Button = $medium
@onready var hard: Button = $hard


var stage_index = 1
func verify_save_directory(path:String):
	DirAccess.make_dir_absolute(path)

func stage(num):
	if num == 1:
		button.visible = true 
		button_4.visible  = false 
		button_5.visible = false 
		button_3.visible = false ; button_6.visible = false ; easy.visible = false ; medium.visible = false ; hard.visible =false
	elif num == 2:
		button_6.visible = true ; easy.visible = true ; medium.visible = true ; hard.visible =true
		button.visible = false
		button_4.visible  = false 
		button_5.visible = false 
		button_3.visible = false
	elif num ==3:
		button.visible = false ; button_4.visible = true ; button_5.visible = false ; button_3.visible = true
		button_6.visible = true; easy.visible = false ; medium.visible = false ; hard.visible =false
	elif num == 4:
		button.visible = false ; button_4.visible = false;button_5.visible = true ; button_3.visible = false
		button_6.visible = true; easy.visible = false ; medium.visible = false ; hard.visible =false
func _ready() -> void:
	verify_save_directory("user://songs/")
	verify_save_directory("user://save/")
	var i = 0
	var dir_access = DirAccess.open("user://save/")
	if dir_access == null:
		print("Failed to open directory:")
	else:
		dir_access.list_dir_begin()
		var file_name = dir_access.get_next()
		while file_name != "":
			i+=1
			file_name = dir_access.get_next()
		if i == 0:
			print("here")
			resources.save(PlayerData.new())
	var data = resources.loader()
	title.text = "TITLE:  " + data.title
	tag.text = "TAG:  " + data.tag
	texture_progress_bar.value = data.progress
	stage(stage_index)

func _on_button_pressed() -> void:
	stage_index+=1
	stage(stage_index)


func _on_button_3_pressed() -> void:
	open_folder()
	stage_index+=1
	stage(stage_index)


func open_folder():
	var folder_path = (OS.get_user_data_dir() + "/songs")
	OS.shell_open(folder_path)


func back() -> void:
	stage_index-=1
	stage(stage_index)
	


func _on_button_5_pressed() -> void:
	Global.built_in = 0
	get_tree().change_scene_to_file("res://Scenes/loading.tscn")


func _on_button_4_pressed() -> void:
	Global.built_in=1
	get_tree().change_scene_to_file("res://Scenes/loading.tscn")


func _on_easy_pressed() -> void:
	Global.difficulty =1
	stage_index+=1
	stage(stage_index)
	


func _on_medium_pressed() -> void:
	Global.difficulty=2
	stage_index+=1
	stage(stage_index)



func _on_hard_pressed() -> void:
	Global.difficulty=3
	stage_index+=1
	stage(stage_index)
