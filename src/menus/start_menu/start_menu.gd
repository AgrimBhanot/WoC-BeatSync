extends Node
## Title screen: shows the player's rank, then walks them through
## difficulty -> song source -> song selection.

enum Step { TITLE, DIFFICULTY, SONG_SOURCE, CUSTOM_SONGS }

@onready var start_button: Button = $StartButton
@onready var back_button: Button = $BackButton
@onready var easy_button: Button = $EasyButton
@onready var medium_button: Button = $MediumButton
@onready var hard_button: Button = $HardButton
@onready var built_in_button: Button = $BuiltInSongsButton
@onready var upload_button: Button = $UploadLocalSongsButton
@onready var choose_songs_button: Button = $ChooseSongsButton
@onready var rank_title: Label = $RankTitle
@onready var rank_tag: Label = $RankTag
@onready var progress_bar: TextureProgressBar = $ProgressBar

## Buttons shown on each step. Every other button is hidden.
@onready var _step_buttons := {
	Step.TITLE: [start_button],
	Step.DIFFICULTY: [back_button, easy_button, medium_button, hard_button],
	Step.SONG_SOURCE: [back_button, built_in_button, upload_button],
	Step.CUSTOM_SONGS: [back_button, choose_songs_button],
}

var _step := Step.TITLE


func _ready() -> void:
	start_button.pressed.connect(_go_to_step.bind(Step.DIFFICULTY))
	back_button.pressed.connect(func(): _go_to_step((_step - 1) as Step))
	easy_button.pressed.connect(_choose_difficulty.bind(GameState.Difficulty.EASY))
	medium_button.pressed.connect(_choose_difficulty.bind(GameState.Difficulty.MEDIUM))
	hard_button.pressed.connect(_choose_difficulty.bind(GameState.Difficulty.HARD))
	built_in_button.pressed.connect(_choose_song_source.bind(GameState.SongSource.BUILT_IN))
	upload_button.pressed.connect(_on_upload_pressed)
	choose_songs_button.pressed.connect(_choose_song_source.bind(GameState.SongSource.CUSTOM))

	var data := SaveManager.get_data()
	rank_title.text = "TITLE:  " + data.title
	rank_tag.text = "TAG:  " + data.tag
	progress_bar.max_value = PlayerData.PROGRESS_PER_RANK
	progress_bar.value = data.progress
	_go_to_step(Step.TITLE)


func _go_to_step(step: Step) -> void:
	_step = step
	var visible_buttons: Array = _step_buttons[step]
	for buttons in _step_buttons.values():
		for button in buttons:
			button.visible = button in visible_buttons


func _choose_difficulty(difficulty: GameState.Difficulty) -> void:
	GameState.difficulty = difficulty
	_go_to_step(Step.SONG_SOURCE)


func _choose_song_source(source: GameState.SongSource) -> void:
	GameState.song_source = source
	GameFlow.go_to_song_select()


## Opens user://songs so the player can drop their own music files in.
func _on_upload_pressed() -> void:
	OS.shell_open(ProjectSettings.globalize_path(SongLibrary.CUSTOM_SONGS_DIR))
	_go_to_step(Step.CUSTOM_SONGS)
