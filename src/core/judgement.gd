class_name Judgement
extends RefCounted
## Timing judgements: how far from the note's time a press landed, and what that
## is worth. Every game mode uses these same rules, so a "PERFECT" means the
## same thing everywhere.

enum Grade { PERFECT, GREAT, GOOD, MISS }

## A press within this many seconds of the note gets the grade (either side).
const PERFECT_WINDOW := 0.045
const GREAT_WINDOW := 0.090
const GOOD_WINDOW := 0.140

const NAMES: Array[String] = ["PERFECT", "GREAT", "GOOD", "MISS"]
const COLORS: Array[Color] = [
	Color("ffd84a"), # gold
	Color("5ef08a"), # green
	Color("4ac8ff"), # blue
	Color("ff4a5a"), # red
]
## Base points per grade, before the combo multiplier.
const POINTS: Array[int] = [300, 200, 100, 0]
## How much each grade counts towards accuracy (1.0 = perfect).
const ACCURACY_WEIGHT: Array[float] = [1.0, 0.7, 0.4, 0.0]
## Health gained per grade (a miss costs GameState.miss_damage()).
const HEAL: Array[int] = [2, 1, 0, 0]


## The grade for a press [param offset] seconds away from its note
## (negative = early). Returns MISS if it is outside every window.
static func grade_for(offset: float) -> Grade:
	var distance := absf(offset)
	if distance <= PERFECT_WINDOW:
		return Grade.PERFECT
	if distance <= GREAT_WINDOW:
		return Grade.GREAT
	if distance <= GOOD_WINDOW:
		return Grade.GOOD
	return Grade.MISS


## Letter grade for a finished song.
static func letter_for(accuracy: float, cleared: bool) -> String:
	if not cleared:
		return "F"
	if accuracy >= 95.0:
		return "S"
	if accuracy >= 88.0:
		return "A"
	if accuracy >= 78.0:
		return "B"
	if accuracy >= 65.0:
		return "C"
	return "D"
