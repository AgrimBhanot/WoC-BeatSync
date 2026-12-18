class_name SongImporter
extends Node
## Imports the player's own songs: copies each audio file to user://songs and
## runs the Python beat analyzer (tools/beat_analyzer/analyze.py) on it in a
## background thread, which writes "<file>.chart.json" next to the copy.
## Analysing takes about 10-20 seconds per song.
##
## Python lookup order: the analyzer's own virtual environment
## (tools/beat_analyzer/.venv, made by setup_windows.bat / setup.sh), then
## "py -3", "python" and "python3" from PATH. The first one that can
## "import librosa" is used.

signal progress(message: String)
signal song_imported(song_id: String)
signal finished(imported: int, errors: Array[String])

static var _python_cache: Array = []

var _thread: Thread


func is_busy() -> bool:
	return _thread != null


## Starts importing [param paths] (absolute paths of mp3/wav/ogg files).
## Returns false if an import is already running.
func import_files(paths: PackedStringArray) -> bool:
	if is_busy() or paths.is_empty():
		return false
	DirAccess.make_dir_recursive_absolute(SongLibrary.CUSTOM_SONGS_DIR)
	_thread = Thread.new()
	_thread.start(_import_all.bind(paths))
	return true


## Folder of analyze.py: inside the project when running from the editor,
## next to the game's .exe ("beat_analyzer/") in an exported build.
static func analyzer_dir() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://tools/beat_analyzer")
	return OS.get_executable_path().get_base_dir().path_join("beat_analyzer")


## The command that runs a Python with librosa installed, e.g. ["py", "-3"].
## Empty if none was found. Slow the first time (starts Python), so call it
## from a thread.
static func find_python() -> Array:
	if not _python_cache.is_empty():
		return _python_cache
	var venv := analyzer_dir().path_join(".venv")
	var candidates := [
		[venv.path_join("Scripts/python.exe")],
		[venv.path_join("bin/python")],
		["py", "-3"],
		["python"],
		["python3"],
	]
	for command in candidates:
		var program: String = command[0]
		if program.contains("/") and not FileAccess.file_exists(program):
			continue
		var args: Array = command.slice(1)
		args.append_array(["-c", "import librosa, soundfile"])
		if OS.execute(program, PackedStringArray(args), [], true) == 0:
			_python_cache = command
			return command
	return []


func _import_all(paths: PackedStringArray) -> void:
	var errors: Array[String] = []
	var imported := 0
	_report.call_deferred("Looking for Python...")
	var python := find_python()
	if python.is_empty():
		errors.append("Python with librosa was not found. Run tools/beat_analyzer/setup_windows.bat once (see tools/beat_analyzer/README.md).")
		_finish.call_deferred(0, errors)
		return
	var script := analyzer_dir().path_join("analyze.py")
	for i in paths.size():
		var source := paths[i]
		var file_name := source.get_file()
		if file_name.get_extension().to_lower() not in SongLibrary.AUDIO_EXTENSIONS:
			errors.append("%s: not an mp3, wav or ogg file" % file_name)
			continue
		_report.call_deferred("Analysing %d/%d: %s\n(about 15 seconds per song)" % [i + 1, paths.size(), file_name])
		var copy := ProjectSettings.globalize_path(SongLibrary.CUSTOM_SONGS_DIR + file_name)
		if source != copy and DirAccess.copy_absolute(source, copy) != OK:
			errors.append("%s: could not copy the file" % file_name)
			continue
		var chart := ProjectSettings.globalize_path(SongLibrary.custom_chart_path(file_name))
		var args: Array = python.slice(1)
		args.append_array([script, copy, chart])
		var output := []
		var code := OS.execute(python[0], PackedStringArray(args), output, true)
		if code != 0 or not FileAccess.file_exists(chart):
			var detail := "".join(output).strip_edges()
			var last_line := detail.get_slice("\n", detail.count("\n"))
			errors.append("%s: analysis failed (%s)" % [file_name, last_line if not last_line.is_empty() else "exit code %d" % code])
			DirAccess.remove_absolute(copy)
			continue
		imported += 1
		_emit_imported.call_deferred(SongLibrary.CUSTOM_PREFIX + file_name)
	_finish.call_deferred(imported, errors)


func _report(message: String) -> void:
	progress.emit(message)


func _emit_imported(song_id: String) -> void:
	song_imported.emit(song_id)


func _finish(imported: int, errors: Array[String]) -> void:
	_thread.wait_to_finish()
	_thread = null
	finished.emit(imported, errors)


func _exit_tree() -> void:
	if _thread != null and _thread.is_started():
		_thread.wait_to_finish()


## Deletes an imported song and its chart.
static func remove_song(song_id: String) -> void:
	if not SongLibrary.is_custom(song_id):
		return
	var file_name := song_id.trim_prefix(SongLibrary.CUSTOM_PREFIX)
	DirAccess.remove_absolute(SongLibrary.CUSTOM_SONGS_DIR + file_name)
	DirAccess.remove_absolute(SongLibrary.custom_chart_path(file_name))
