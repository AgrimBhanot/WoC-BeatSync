class_name PlayerData
extends Resource
## Persistent player profile, saved to disk by SaveManager.
##
## The exported property names are kept identical to the original save format,
## so existing save files (user://save/playerSavedata.tres) keep loading.

## Progress points needed to reach the next rank.
const PROGRESS_PER_RANK := 750

## Ranks in order. A player starts at index 0 and moves up one rank every
## PROGRESS_PER_RANK points.
const RANKS: Array[Dictionary] = [
	{"TITLE": "NOVICE EXPLORER", "TAG": "A fresh adventurer just starting their journey."},
	{"TITLE": "ASPIRING CHALLENGER", "TAG": "Someone showing potential and learning the ropes."},
	{"TITLE": "PROFICIENT SEEKER", "TAG": "Gaining confidence and skills."},
	{"TITLE": "ADEPT STRATEGIST", "TAG": "Developing a solid understanding and tactics."},
	{"TITLE": "SEASONED VETERAN", "TAG": "Experienced and reliable in their abilities."},
	{"TITLE": "ELITE TACTICIAN", "TAG": "Advanced skills and mastery of techniques."},
	{"TITLE": "MASTERMIND CONQUEROR", "TAG": "Strategically dominant and respected."},
	{"TITLE": "LEGENDARY VIRTUOSO", "TAG": "Near perfection with unmatched expertise."},
	{"TITLE": "MYTHIC OVERLORD", "TAG": "Almost mythical in their skill and presence."},
	{"TITLE": "TRANSCENDENT DEITY", "TAG": "Beyond mastery, embodying godlike proficiency."},
]

@export var health := 100
@export var overall_score := 0
@export var title: String = RANKS[0]["TITLE"]
@export var tag: String = RANKS[0]["TAG"]
## Points collected towards the next rank (0 .. PROGRESS_PER_RANK).
@export var progress := 0
@export var song_order := []
## Legacy: custom songs from the old analysis server. No longer used (imported
## songs now live in user://songs with a chart file), kept so old saves load.
@export var song_list := []
@export var song_name := []
## Best result per song and difficulty: {"<song id>|<difficulty>": {"score", "accuracy", "grade"}}.
@export var best_scores := {}
## Audio/visual sync correction in milliseconds. Positive if notes look early
## compared to the music (e.g. Bluetooth headphones).
@export var audio_offset_ms := 0


## Index of the current rank in RANKS (0 if the title is unknown).
func rank_index() -> int:
	for i in RANKS.size():
		if RANKS[i]["TITLE"] == title:
			return i
	return 0


func is_max_rank() -> bool:
	return rank_index() == RANKS.size() - 1


## Adds progress points and promotes the player when they pass PROGRESS_PER_RANK.
## Returns true if the player ranked up.
func add_progress(points: int) -> bool:
	progress += points
	if progress <= PROGRESS_PER_RANK or is_max_rank():
		return false
	progress -= PROGRESS_PER_RANK
	var next_rank: Dictionary = RANKS[rank_index() + 1]
	title = next_rank["TITLE"]
	tag = next_rank["TAG"]
	return true


## Saves the result if it beats the best score for that song and difficulty.
## Returns true if it is a new best.
func record_result(song_id: String, difficulty: String, score: int, accuracy: float, grade: String) -> bool:
	var key := "%s|%s" % [song_id, difficulty]
	var best: Dictionary = best_scores.get(key, {})
	if not best.is_empty() and int(best.get("score", 0)) >= score:
		return false
	best_scores[key] = {"score": score, "accuracy": snappedf(accuracy, 0.1), "grade": grade}
	return true


func best_result(song_id: String, difficulty: String) -> Dictionary:
	return best_scores.get("%s|%s" % [song_id, difficulty], {})
