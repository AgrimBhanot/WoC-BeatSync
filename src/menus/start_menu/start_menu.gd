extends Node
## Title screen: shows the player's rank, then asks for a difficulty and opens
## the song select screen.

enum Step { TITLE, DIFFICULTY }

@onready var start_button: Button = $StartButton
@onready var back_button: Button = $BackButton
@onready var easy_button: Button = $EasyButton
@onready var medium_button: Button = $MediumButton
@onready var hard_button: Button = $HardButton
@onready var rank_title: Label = $RankTitle
@onready var rank_tag: Label = $RankTag
@onready var progress_bar: TextureProgressBar = $ProgressBar

## Buttons shown on each step. Every other button is hidden.
@onready var _step_buttons := {
	Step.TITLE: [start_button],
	Step.DIFFICULTY: [back_button, easy_button, medium_button, hard_button],
}


func _ready() -> void:
	start_button.pressed.connect(_go_to_step.bind(Step.DIFFICULTY))
	back_button.pressed.connect(_go_to_step.bind(Step.TITLE))
	easy_button.pressed.connect(_choose_difficulty.bind(GameState.Difficulty.EASY))
	medium_button.pressed.connect(_choose_difficulty.bind(GameState.Difficulty.MEDIUM))
	hard_button.pressed.connect(_choose_difficulty.bind(GameState.Difficulty.HARD))

	var data := SaveManager.get_data()
	var rank: Dictionary = PlayerData.RANKS[data.rank_index()]
	rank_title.text = "TITLE:  " + rank["TITLE"]
	rank_tag.text = "TAG:  " + rank["TAG"]
	progress_bar.max_value = PlayerData.PROGRESS_PER_RANK
	progress_bar.value = data.progress
	_go_to_step(Step.TITLE)


func _go_to_step(step: Step) -> void:
	var visible_buttons: Array = _step_buttons[step]
	for buttons in _step_buttons.values():
		for button in buttons:
			button.visible = button in visible_buttons
	(start_button if step == Step.TITLE else medium_button).grab_focus()


func _choose_difficulty(difficulty: GameState.Difficulty) -> void:
	GameState.difficulty = difficulty
	GameFlow.go_to_song_select()
