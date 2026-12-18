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
## Analysed custom songs, as returned by the analysis server:
## [{"name": "song.mp3", "data": {"duration": float, "rhythms": [float, ...]}}, ...]
@export var song_list := []
## File names of the songs in song_list, for quick lookups.
@export var song_name := []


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


## Remembers an analysed custom song. Ignores songs that are already known.
func add_custom_song(entry: Dictionary) -> bool:
	var file_name: String = entry.get("name", "")
	if file_name.is_empty() or file_name in song_name:
		return false
	song_name.append(file_name)
	song_list.append(entry)
	return true


## Returns the analysis entry for a custom song, or an empty Dictionary.
func find_custom_song(file_name: String) -> Dictionary:
	for entry in song_list:
		if entry.get("name", "") == file_name:
			return entry
	return {}
