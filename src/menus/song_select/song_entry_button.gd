class_name SongEntryButton
extends Button
## One row of the song list. Toggles its song in GameState.song_order.
##
## The first row of the list is used as a link to the analysis server instead
## (see SongList), in which case is_analysis_link is true.

const ANALYSIS_SERVER_URL := "http://localhost:5000"
const SELECT_TEXT := "SELECT"
const DESELECT_TEXT := "de-select"

var song_id := ""
var is_analysis_link := false

func setup(p_song_id: String) -> void:
	song_id = p_song_id
	is_analysis_link = false
	$Label.text = song_id
	_refresh_text()

func setup_as_analysis_link() -> void:
	is_analysis_link = true

func _ready() -> void:
	pressed.connect(_on_pressed)

func _on_pressed() -> void:
	if is_analysis_link:
		OS.shell_open(ANALYSIS_SERVER_URL)
		return
	GameState.toggle_song(song_id)
	_refresh_text()

func _refresh_text() -> void:
	text = DESELECT_TEXT if GameState.is_song_selected(song_id) else SELECT_TEXT
