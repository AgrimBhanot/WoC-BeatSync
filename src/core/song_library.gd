class_name SongLibrary
extends RefCounted
## Where songs come from: the built-in songs shipped with the game, and custom songs
## the player drops into user://songs and analyses with tools/dynamic_bpm.py.

const BUILT_IN_DATA_PATH := "res://data/built_in_songs.json"
const BUILT_IN_AUDIO_DIR := "res://assets/audio/songs/"
const CUSTOM_SONGS_DIR := "user://songs/"
const AUDIO_EXTENSIONS: Array[String] = ["mp3", "wav", "ogg"]

## Beat-thinning rules per song source (see BeatMap.thinned()).
const BUILT_IN_THINNING := [
	{"min_density": 4.0, "step": 3, "lookahead": 7},
	{"min_density": 2.8, "step": 2, "lookahead": 3},
]
const CUSTOM_THINNING := [
	{"min_density": 4.0, "step": 2, "lookahead": 7},
	{"min_density": 3.0, "step": 1, "lookahead": 3},
]

static var _built_in_cache: Array[Dictionary] = []


## Raw entries of data/built_in_songs.json: [{"id", "file", "duration", "rhythms"}, ...].
static func built_in_entries() -> Array[Dictionary]:
	if _built_in_cache.is_empty():
		var text := FileAccess.get_file_as_string(BUILT_IN_DATA_PATH)
		var parsed = JSON.parse_string(text)
		if parsed is Dictionary and parsed.get("songs") is Array:
			for entry in parsed["songs"]:
				_built_in_cache.append(entry)
		else:
			push_error("SongLibrary: could not read %s" % BUILT_IN_DATA_PATH)
	return _built_in_cache


static func built_in_ids() -> Array[String]:
	var ids: Array[String] = []
	for entry in built_in_entries():
		ids.append(entry["id"])
	return ids


## File names in user://songs that have analysis data saved in [param data].
static func custom_song_names(data: PlayerData) -> Array[String]:
	var names: Array[String] = []
	var dir := DirAccess.open(CUSTOM_SONGS_DIR)
	if dir == null:
		push_warning("SongLibrary: cannot open %s" % CUSTOM_SONGS_DIR)
		return names
	for file_name in dir.get_files():
		if file_name.get_extension().to_lower() not in AUDIO_EXTENSIONS:
			continue
		if file_name in data.song_name:
			names.append(file_name)
		else:
			print("SongLibrary: no analysis data for %s yet" % file_name)
	return names


## Builds a BeatMap (with audio) for a built-in song id. Returns null if unknown.
static func load_built_in(song_id: String) -> BeatMap:
	for entry in built_in_entries():
		if entry["id"] == song_id:
			var map := BeatMap.new(song_id, entry["duration"], entry["rhythms"])
			map.stream = load(BUILT_IN_AUDIO_DIR + entry["file"])
			return map
	push_warning("SongLibrary: unknown built-in song %s" % song_id)
	return null


## Builds a BeatMap (with audio) for a custom song. Returns null if it has no analysis.
static func load_custom(file_name: String, data: PlayerData) -> BeatMap:
	var entry := data.find_custom_song(file_name)
	if entry.is_empty():
		push_warning("SongLibrary: no analysis data for %s" % file_name)
		return null
	var info: Dictionary = entry["data"]
	var map := BeatMap.new(file_name, info["duration"], info["rhythms"])
	map.stream = load_audio_file(CUSTOM_SONGS_DIR + file_name)
	return map


## Loads an audio file from outside the project (user://), which load() cannot import.
static func load_audio_file(path: String) -> AudioStream:
	match path.get_extension().to_lower():
		"mp3":
			return AudioStreamMP3.load_from_file(path)
		"wav":
			return AudioStreamWAV.load_from_file(path)
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
	push_warning("SongLibrary: unsupported audio file %s" % path)
	return null
