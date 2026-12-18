extends Node
## Song selection screen: pick songs (built-in or analysed custom ones) and start.

const NO_SONGS_TEXT := "SONG LIST"

@onready var song_list: SongList = %SongList
@onready var analysis_client: AnalysisClient = $AnalysisClient
@onready var instructions_label: Label = %InstructionsLabel
@onready var upload_button: Button = %UploadButton
@onready var back_button: Button = %BackButton
@onready var refresh_button: Button = %RefreshButton
@onready var start_button: Button = %StartButton
@onready var song_order_label: Label = %SongOrderLabel


func _ready() -> void:
	var built_in := GameState.song_source == GameState.SongSource.BUILT_IN
	instructions_label.visible = not built_in
	refresh_button.visible = false
	var song_ids := SongLibrary.built_in_ids() if built_in else SongLibrary.custom_song_names(SaveManager.get_data())
	song_list.populate(song_ids, not built_in)

	upload_button.pressed.connect(_on_upload_pressed)
	back_button.pressed.connect(GameFlow.go_to_title)
	refresh_button.pressed.connect(get_tree().reload_current_scene)
	start_button.pressed.connect(_on_start_pressed)
	analysis_client.finished.connect(_on_analysis_finished)
	GameState.song_order_changed.connect(_show_song_order)
	_show_song_order(GameState.song_order)


func _show_song_order(song_order: Array[String]) -> void:
	song_order_label.text = NO_SONGS_TEXT if song_order.is_empty() else ", ".join(song_order)


func _on_upload_pressed() -> void:
	upload_button.text = "please wait"
	analysis_client.request_analysis()


func _on_analysis_finished(success: bool, _new_songs: int) -> void:
	upload_button.text = "Song Upload \nDone" if success else "please upload!"
	refresh_button.visible = success


func _on_start_pressed() -> void:
	if GameState.song_order.is_empty():
		start_button.text = "please select songs"
		return
	start_button.text = "GENERATE GAME"
	if not GameFlow.start_game():
		start_button.text = "could not load the selected songs"
