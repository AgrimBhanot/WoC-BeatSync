class_name SongLibrary
extends RefCounted
## Where songs come from: the built-in songs shipped with the game, and songs the
## player imported (copied to user://songs and analysed by SongImporter).
##
## Every song has a chart file made by tools/beat_analyzer/analyze.py.
## Song ids: built-in songs use the id from data/built_in_songs.json ("PIANO"),
## imported songs use CUSTOM_PREFIX + file name ("user:my song.mp3").

const BUILT_IN_DATA_PATH := "res://data/built_in_songs.json"
const BUILT_IN_AUDIO_DIR := "res://assets/audio/songs/"
const BUILT_IN_CHART_DIR := "res://data/charts/"
const CUSTOM_SONGS_DIR := "user://songs/"
const CUSTOM_PREFIX := "user:"
const CHART_SUFFIX := ".chart.json"
const AUDIO_EXTENSIONS: Array[String] = ["mp3", "wav", "ogg"]

static var _built_in_cache: Array[Dictionary] = []


## Every playable song, built-in first, as {"id", "title", "tempo", "duration", "custom"}.
static func all_songs() -> Array[Dictionary]:
	var songs: Array[Dictionary] = []
	for entry in built_in_entries():
		songs.append({
			"id": entry["id"], "title": entry.get("title", entry["id"]),
			"tempo": entry.get("tempo", 0.0), "duration": entry.get("duration", 0.0), "custom": false,
		})
	songs.append_array(custom_songs())
	return songs


## Entries of data/built_in_songs.json: {"id", "title", "file", "chart", "tempo", "duration"}.
static func built_in_entries() -> Array[Dictionary]:
	if _built_in_cache.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(BUILT_IN_DATA_PATH))
		if parsed is Dictionary and parsed.get("songs") is Array:
			for entry in parsed["songs"]:
				_built_in_cache.append(entry)
		else:
			push_error("SongLibrary: could not read %s" % BUILT_IN_DATA_PATH)
	return _built_in_cache


## Imported songs that have a chart, as {"id", "title", "tempo", "duration", "custom"}.
static func custom_songs() -> Array[Dictionary]:
	var songs: Array[Dictionary] = []
	var dir := DirAccess.open(CUSTOM_SONGS_DIR)
	if dir == null:
		return songs
	var files := dir.get_files()
	files.sort()
	for file_name in files:
		if file_name.get_extension().to_lower() not in AUDIO_EXTENSIONS:
			continue
		var chart_path := custom_chart_path(file_name)
		if not FileAccess.file_exists(chart_path):
			continue
		var info = JSON.parse_string(FileAccess.get_file_as_string(chart_path))
		if not (info is Dictionary):
			continue
		songs.append({
			"id": CUSTOM_PREFIX + file_name, "title": title_from_file(file_name),
			"tempo": info.get("tempo", 0.0), "duration": info.get("duration", 0.0), "custom": true,
		})
	return songs


static func is_custom(song_id: String) -> bool:
	return song_id.begins_with(CUSTOM_PREFIX)


static func custom_chart_path(file_name: String) -> String:
	return CUSTOM_SONGS_DIR + file_name + CHART_SUFFIX


## "my_song-final.mp3" -> "my song final"
static func title_from_file(file_name: String) -> String:
	return file_name.get_basename().replace("_", " ").replace("-", " ").strip_edges()


## Loads a song with its audio and the notes of [param difficulty].
## Returns null if the song or its chart cannot be loaded.
static func load_song(song_id: String, difficulty: String) -> BeatMap:
	var map: BeatMap
	if is_custom(song_id):
		var file_name := song_id.trim_prefix(CUSTOM_PREFIX)
		map = BeatMap.from_chart_file(custom_chart_path(file_name), difficulty)
		if map != null:
			map.title = title_from_file(file_name)
			map.stream = load_audio_file(CUSTOM_SONGS_DIR + file_name)
	else:
		for entry in built_in_entries():
			if entry["id"] == song_id:
				map = BeatMap.from_chart_file(BUILT_IN_CHART_DIR + entry["chart"], difficulty)
				if map != null:
					map.title = entry.get("title", song_id)
					map.stream = load(BUILT_IN_AUDIO_DIR + entry["file"])
				break
	if map == null:
		push_warning("SongLibrary: could not load song %s" % song_id)
		return null
	map.id = song_id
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
