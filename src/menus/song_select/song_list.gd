class_name SongList
extends VBoxContainer
## Scrollable list of songs the player can pick from.
##
## The scene contains one row (EntryTemplate) that is duplicated for every song.
## The template row itself stays at the top as the "GET ANALYSIS DATA" link,
## shown only for custom songs.

@onready var _template: Control = $EntryTemplate


func populate(song_ids: Array[String], show_analysis_link: bool) -> void:
	var template_button: SongEntryButton = _template.get_node("Button")
	template_button.setup_as_analysis_link()
	_template.visible = show_analysis_link
	for song_id in song_ids:
		_add_row(song_id)


func _add_row(song_id: String) -> void:
	var row := _template.duplicate()
	row.name = "Song_%d" % get_child_count()
	row.visible = true
	add_child(row)
	var button: SongEntryButton = row.get_node("Button")
	button.setup(song_id)
