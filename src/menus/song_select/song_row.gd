class_name SongRow
extends PanelContainer
## One row of the song list: playlist position, title, tempo, best grade, and
## buttons to select the song (and remove it, for imported songs).

signal toggled_song(song_id: String)
signal remove_requested(song_id: String)

const SELECTED_COLOR := Color(0.3, 0.75, 1.0)

var song_id := ""

var _order_label := Label.new()
var _select_button := Button.new()


## [param info] is an entry of SongLibrary.all_songs().
func setup(info: Dictionary, best: Dictionary) -> void:
	song_id = info["id"]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	add_child(row)

	_order_label.custom_minimum_size = Vector2(36, 0)
	_order_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_order_label.add_theme_color_override("font_color", Color(1, 0.86, 0.35))
	row.add_child(_order_label)

	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 2)
	row.add_child(texts)
	var title := Label.new()
	title.text = info["title"]
	title.clip_text = true
	texts.add_child(title)
	var details := Label.new()
	var minutes := int(info["duration"]) / 60
	var seconds := int(info["duration"]) % 60
	details.text = "%d BPM   %d:%02d%s" % [int(round(info["tempo"])), minutes, seconds, "   YOUR SONG" if info["custom"] else ""]
	details.add_theme_font_size_override("font_size", 8)
	details.uppercase = true
	details.add_theme_color_override("font_color", Color(0.75, 0.85, 1.0))
	texts.add_child(details)

	var best_label := Label.new()
	best_label.custom_minimum_size = Vector2(150, 0)
	best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	best_label.add_theme_font_size_override("font_size", 8)
	best_label.text = "BEST  %s  %d" % [best["grade"], best["score"]] if not best.is_empty() else ""
	row.add_child(best_label)

	_select_button.custom_minimum_size = Vector2(130, 0)
	_select_button.pressed.connect(func(): toggled_song.emit(song_id))
	row.add_child(_select_button)

	if info["custom"]:
		var remove := Button.new()
		remove.text = "X"
		remove.tooltip_text = "Remove this song"
		remove.pressed.connect(func(): remove_requested.emit(song_id))
		row.add_child(remove)
	refresh()


## Updates the playlist number and the button text from GameState.
func refresh() -> void:
	var position := GameState.song_order.find(song_id)
	var selected := position >= 0
	_order_label.text = str(position + 1) if selected else ""
	_select_button.text = "REMOVE" if selected else "ADD"
	self_modulate = SELECTED_COLOR if selected else Color.WHITE
