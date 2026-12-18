extends TextureProgressBar
## Score bar in the rhythm HUD. Flashes "PERFECTO!" when it fills up.

const PERFECT_TEXT := "PERFECTO!"
const PERFECT_TEXT_SECONDS := 1.0

@onready var perfect_label: Label = $Label


func _ready() -> void:
	max_value = GameState.PERFECT_STREAK_SCORE
	perfect_label.text = ""
	GameState.score_changed.connect(func(score: int): value = score)
	GameState.perfect_streak.connect(_flash_perfect)
	value = GameState.score


func _flash_perfect() -> void:
	perfect_label.text = PERFECT_TEXT
	get_tree().create_timer(PERFECT_TEXT_SECONDS).timeout.connect(_clear_perfect)


func _clear_perfect() -> void:
	perfect_label.text = ""
