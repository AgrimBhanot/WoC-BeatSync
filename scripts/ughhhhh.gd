extends Resource

class_name PlayerData

var levels = {
	1: {"TITLE": "NOVICE EXPLORER", "TAG": "A fresh adventurer just starting their journey."},
	2: {"TITLE": "ASPIRING CHALLENGER", "TAG": "Someone showing potential and learning the ropes."},
	3: {"TITLE": "PROFICIENT SEEKER", "TAG": "Gaining confidence and skills."},
	4: {"TITLE": "ADEPT STRATEGIST", "TAG": "Developing a solid understanding and tactics."},
	5: {"TITLE": "SEASONED VETERAN", "TAG": "Experienced and reliable in their abilities."},
	6: {"TITLE": "ELITE TACTICIAN", "TAG": "Advanced skills and mastery of techniques."},
	7: {"TITLE": "MASTERMIND CONQUEROR", "TAG": "Strategically dominant and respected."},
	8: {"TITLE": "LEGENDARY VIRTUOSO", "TAG": "Near perfection with unmatched expertise."},
	9: {"TITLE": "MYTHIC OVERLORD", "TAG": "Almost mythical in their skill and presence."},
	10: {"TITLE": "TRANSCENDENT DEITY", "TAG": "Beyond mastery, embodying godlike proficiency."}
}

@export var health = 100
@export var overall_score  = 0
@export var title = "NOVICE EXPLORER"
@export var tag = "A fresh adventurer just starting their journey."
@export var progress = 0
@export var song_order = []
@export var song_list = []
@export var song_name = []
func change_health(value: int):
	health +=value 

func upgrade(title):
	if title == levels[1]["TITLE"]:
		title = levels[2]
	elif title == levels[2]["TITLE"]:
		title = levels[3]
	elif title == levels[3]["TITLE"]:
		title = levels[4]
	elif title == levels[4]["TITLE"]:
		title = levels[5]
	elif title == levels[5]["TITLE"]:
		title = levels[6]
	elif title == levels[6]["TITLE"]:
		title = levels[7]
	elif title == levels[7]["TITLE"]:
		title = levels[8]
	elif title == levels[8]["TITLE"]:
		title = levels[9]
	elif title == levels[9]["TITLE"]:
		title = levels[10]
	return title
	 
