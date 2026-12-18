class_name AnalysisClient
extends Node
## Fetches beat analysis for custom songs from the local analysis server
## (tools/dynamic_bpm.py) and stores it in the player profile.

## Emitted when the request finished. new_songs is how many songs were added.
signal finished(success: bool, new_songs: int)

const ANALYSIS_URL := "http://localhost:5000/audio_analysis"

@onready var _http: HTTPRequest = $HTTPRequest


func _ready() -> void:
	_http.request_completed.connect(_on_request_completed)


func request_analysis() -> void:
	var err := _http.request(ANALYSIS_URL)
	if err != OK:
		finished.emit(false, 0)


func _on_request_completed(_result: int, _response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var json = JSON.parse_string(body.get_string_from_utf8())
	if not json is Dictionary:
		finished.emit(false, 0)
		return
	# The server answers {"1": {"name": ..., "data": {...}}, "2": {...}, ...}
	var data := SaveManager.get_data()
	var new_songs := 0
	for key in json:
		if json[key] is Dictionary and data.add_custom_song(json[key]):
			new_songs += 1
	SaveManager.save(data)
	finished.emit(true, new_songs)
