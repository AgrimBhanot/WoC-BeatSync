extends VBoxContainer

func duplicate_node(text):
	var original_node = $TextureRect 
	var duplicated_node = original_node.duplicate()

	duplicated_node.name = original_node.name + "_copy"
	duplicated_node.get_child(0).get_child(0).text = str(text)
	original_node.get_parent().add_child(duplicated_node)

func _ready() -> void:
	if Global.built_in==0:
		%Label.visible = true
		var dir_access = DirAccess.open("user://songs/")
		if dir_access == null:
			print("Failed to open directory:")

		dir_access.list_dir_begin()
		var file_name = dir_access.get_next()
		while file_name != "":
			if not dir_access.current_is_dir() and (file_name.ends_with(".mp3") or file_name.ends_with(".wav")):
				if file_name in resources.loader().song_name:
					duplicate_node(file_name)
				else:
					print("there is no analysis data")
			file_name = dir_access.get_next()
		dir_access.list_dir_end()
	elif Global.built_in==1:
		%Label.visible = false
		var dict = {0:"CALM_FOREST",
		1:"ELECTRO_MAGNA",
		2:"ELECTROPHONK",
		3:"EMOTIONAL_PIANO_MUSIC",
		4:"EPIC_BACKGROUND_ORCHESTRAL",
		5:"HIGHBEAT",
		6:"INTERSTELLAR",
		7:"LOFI_BEAT_CHILL",
		8:"NIGHTFALL_FUTURE_BASS",
		9:"PIANO",
		10:"SPINNING_HEAD",
		11:"TRAP_FUTURE_BASS"}
		for i in range(12):
			duplicate_node(dict[i])
