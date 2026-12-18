extends Control
## Song select: pick built-in or imported songs in the order you want to play
## them, import new songs with "+ ADD YOUR SONGS", adjust the sync offset, play.
const OFFSET_STEP_MS := 10

@onready var song_list: VBoxContainer = %SongList
@onready var add_button: Button = %AddSongsButton
@onready var import_status: Label = %ImportStatus
@onready var play_button: Button = %PlayButton
@onready var back_button: Button = %BackButton
@onready var playlist_label: Label = %PlaylistLabel
@onready var difficulty_label: Label = %DifficultyLabel
@onready var offset_label: Label = %OffsetLabel
@onready var file_dialog: FileDialog = %FileDialog
@onready var importer: SongImporter = %SongImporter


func _ready() -> void:
	if GameState.difficulty == GameState.Difficulty.NONE:
		GameState.difficulty = GameState.Difficulty.MEDIUM
	difficulty_label.text = "DIFFICULTY: %s" % GameState.difficulty_name().to_upper()
	add_button.pressed.connect(file_dialog.popup_centered_ratio.bind(0.7))
	file_dialog.files_selected.connect(_on_files_selected)
	importer.progress.connect(func(message: String): import_status.text = message)
	importer.finished.connect(_on_import_finished)
	play_button.pressed.connect(_on_play_pressed)
	back_button.pressed.connect(GameFlow.go_to_title)
	%OffsetDownButton.pressed.connect(_change_offset.bind(-OFFSET_STEP_MS))
	%OffsetUpButton.pressed.connect(_change_offset.bind(OFFSET_STEP_MS))
	GameState.song_order_changed.connect(func(_order: Array[String]): _refresh_selection())
	_change_offset(0)
	populate()
	import_status.text = "Add mp3, wav or ogg files. The game finds the beats and makes the notes for you."


## Rebuilds the list from SongLibrary.
func populate() -> void:
	for child in song_list.get_children():
		child.queue_free()
	var data := SaveManager.get_data()
	var known_ids: Array[String] = []
	for info in SongLibrary.all_songs():
		known_ids.append(info["id"])
		var row := SongRow.new()
		row.setup(info, data.best_result(info["id"], GameState.difficulty_name()))
		row.toggled_song.connect(GameState.toggle_song)
		row.remove_requested.connect(_on_remove_requested)
		song_list.add_child(row)
	# Forget selected songs that no longer exist.
	for song_id in GameState.song_order.duplicate():
		if song_id not in known_ids:
			GameState.song_order.erase(song_id)
	_refresh_selection()


func _refresh_selection() -> void:
	for row in song_list.get_children():
		if row is SongRow:
			row.refresh()
	var titles: Array[String] = []
	for song_id in GameState.song_order:
		titles.append(_title_of(song_id))
	if titles.is_empty():
		playlist_label.text = "PLAYLIST: pick songs in the order you want to play them"
	else:
		playlist_label.text = "PLAYLIST:  " + "  >  ".join(titles)
	play_button.disabled = titles.is_empty()


func _title_of(song_id: String) -> String:
	for info in SongLibrary.all_songs():
		if info["id"] == song_id:
			return info["title"]
	return song_id


func _on_files_selected(paths: PackedStringArray) -> void:
	if importer.import_files(paths):
		add_button.disabled = true
		play_button.disabled = true


func _on_import_finished(imported: int, errors: Array[String]) -> void:
	add_button.disabled = false
	var message := "Imported %d song%s." % [imported, "" if imported == 1 else "s"]
	if not errors.is_empty():
		message += "\n" + "\n".join(errors)
	import_status.text = message
	populate()


func _on_remove_requested(song_id: String) -> void:
	if GameState.is_song_selected(song_id):
		GameState.toggle_song(song_id)
	SongImporter.remove_song(song_id)
	populate()


func _change_offset(delta_ms: int) -> void:
	var data := SaveManager.get_data()
	if delta_ms != 0:
		data.audio_offset_ms = clampi(data.audio_offset_ms + delta_ms, -300, 300)
		SaveManager.save(data)
	offset_label.text = "%+d ms" % data.audio_offset_ms


func _on_play_pressed() -> void:
	if GameState.song_order.is_empty() or importer.is_busy():
		return
	if not GameFlow.start_game():
		import_status.text = "Could not load the selected songs."
