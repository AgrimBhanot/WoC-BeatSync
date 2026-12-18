extends Node
## Autoload "SaveManager": loads and saves the PlayerData profile.
##
## Everything that touches the save file goes through here, so the format and
## location live in one place.

signal data_changed(data: PlayerData)

const SAVE_DIR := "user://save/"
const SAVE_FILE := "playerSavedata.tres"
const SAVE_PATH := SAVE_DIR + SAVE_FILE

var _data: PlayerData


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	DirAccess.make_dir_recursive_absolute(SongLibrary.CUSTOM_SONGS_DIR)
	if not FileAccess.file_exists(SAVE_PATH):
		save(PlayerData.new())


## The current profile. Changes are kept in memory until save() is called.
func get_data() -> PlayerData:
	if _data == null:
		_data = _load_from_disk()
	return _data


func save(data: PlayerData = get_data()) -> void:
	_data = data
	var err := ResourceSaver.save(data, SAVE_PATH)
	if err != OK:
		push_error("SaveManager: could not save profile (error %d)" % err)
	data_changed.emit(data)


## Adds rank progress and saves. Returns true if the player ranked up.
func add_progress(points: int) -> bool:
	var data := get_data()
	var ranked_up := data.add_progress(points)
	save(data)
	return ranked_up


func _load_from_disk() -> PlayerData:
	if not FileAccess.file_exists(SAVE_PATH):
		return PlayerData.new()
	var migrated := _load_legacy_save()
	if migrated != null:
		ResourceSaver.save(migrated, SAVE_PATH)
		return migrated
	var loaded = ResourceLoader.load(SAVE_PATH, "", ResourceLoader.CACHE_MODE_IGNORE)
	if loaded is PlayerData:
		return loaded
	push_warning("SaveManager: save file is not a PlayerData resource, starting a new profile")
	return PlayerData.new()


## Saves written before the project was restructured point at the old script path.
## Rewrites that path in a copy of the file and loads the copy.
func _load_legacy_save() -> PlayerData:
	const LEGACY_SCRIPT_PATH := "res://scripts/ughhhhh.gd"
	const TEMP_PATH := SAVE_DIR + "_migrating.tres"
	var text := FileAccess.get_file_as_string(SAVE_PATH)
	if not text.contains(LEGACY_SCRIPT_PATH):
		return null
	var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if file == null:
		return null
	file.store_string(text.replace(LEGACY_SCRIPT_PATH, (PlayerData as Script).resource_path))
	file.close()
	var loaded = ResourceLoader.load(TEMP_PATH, "", ResourceLoader.CACHE_MODE_IGNORE)
	DirAccess.remove_absolute(TEMP_PATH)
	if loaded is PlayerData:
		print("SaveManager: migrated old save file")
		return loaded
	return null
