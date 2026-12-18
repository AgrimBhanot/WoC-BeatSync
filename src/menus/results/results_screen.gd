extends Control
## Shown after every song: grade, score, accuracy, combo and judgement counts,
## rank progress, and buttons to continue the playlist, retry or quit.

const GRADE_COLORS := {
	"S": Color("ffd84a"), "A": Color("5ef08a"), "B": Color("4ac8ff"),
	"C": Color("c08aff"), "D": Color("ff9a4a"), "F": Color("ff4a5a"),
}


func _ready() -> void:
	var result := GameState.last_result
	if result.is_empty():
		GameFlow.go_to_title.call_deferred()
		return
	var cleared: bool = result["cleared"]
	%Heading.text = "SONG CLEARED!" if cleared else "YOU WERE DEFEATED"
	%Heading.add_theme_color_override("font_color", Color("5ef08a") if cleared else Color("ff4a5a"))
	%SongLabel.text = "%s  -  %s" % [result["title"], result["mode"]]
	%GradeLabel.text = result["grade"]
	%GradeLabel.add_theme_color_override("font_color", GRADE_COLORS.get(result["grade"], Color.WHITE))
	%ScoreLabel.text = str(result["score"])
	%AccuracyLabel.text = "ACCURACY  %.1f%%" % result["accuracy"]
	%ComboLabel.text = "MAX COMBO  %d" % result["max_combo"]
	var counts: Array = result["counts"]
	var parts: Array[String] = []
	for grade in counts.size():
		parts.append("%s %d" % [Judgement.NAMES[grade], counts[grade]])
	%CountsLabel.text = "   ".join(parts)
	var holds: Array = result["holds"]
	%HoldsLabel.text = "HOLDS  %d / %d" % holds if holds[1] > 0 else ""
	var extras: Array[String] = ["+%d RANK PROGRESS" % result["progress"]]
	if result["new_best"]:
		extras.append("NEW BEST!")
	if result["ranked_up"]:
		extras.append("RANK UP!  " + SaveManager.get_data().title)
	%ExtrasLabel.text = "\n".join(extras)

	var next_button: Button = %NextButton
	next_button.text = "NEXT SONG" if result["has_next"] else "BACK TO SONGS"
	next_button.pressed.connect(GameFlow.continue_playlist)
	%RetryButton.pressed.connect(GameFlow.retry_song)
	%QuitButton.pressed.connect(GameFlow.go_to_title)
	(next_button if cleared else %RetryButton).grab_focus()

	# Grade stamp animation.
	%GradeLabel.pivot_offset = %GradeLabel.size / 2.0
	%GradeLabel.scale = Vector2(2.5, 2.5)
	%GradeLabel.modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property(%GradeLabel, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.2)
	tween.tween_property(%GradeLabel, "modulate:a", 1.0, 0.2).set_delay(0.2)
