extends Node 
class_name save_data
var save_folder = "user://save/"
var save_path = "playerSavedata.tres"
var player_data = PlayerData.new()
	


	
func save(player_data):
	ResourceSaver.save(player_data,save_folder+save_path)

func loader():
	var k =ResourceLoader.load(save_folder+save_path).duplicate(true) 
	player_data = k
	return player_data

	
func verify_save_dir(path):
	DirAccess.make_dir_absolute(path)
