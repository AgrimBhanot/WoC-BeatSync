extends Node
@onready var upload: Button = $upload
@onready var songorder: Label = $songorder

@onready var back: Button = $back
@onready var refresh: Button = $refresh
#------------------------------------------------------------
const CALM_FOREST = preload("res://built-in music/calm_forest.mp3")
const ELECTRO_MAGNA = preload("res://built-in music/electro-magna.mp3")
const ELECTROPHONK = preload("res://built-in music/electrophonk.mp3")
const EMOTIONAL_PIANO_MUSIC = preload("res://built-in music/emotional-piano-music.mp3")
const EPIC_BACKGROUND_ORCHESTRAL = preload("res://built-in music/epic-background-orchestral.mp3")
const HIGHBEAT = preload("res://built-in music/highbeat.mp3")
const INTERSTELLAR = preload("res://built-in music/Interstellar.mp3")
const LOFI_BEAT_CHILL = preload("res://built-in music/lofi-beat-chill.mp3")
const NIGHTFALL_FUTURE_BASS = preload("res://built-in music/nightfall-future-bass.mp3")
const PIANO = preload("res://built-in music/piano.mp3")
const SPINNING_HEAD = preload("res://built-in music/spinning-head.mp3")
const TRAP_FUTURE_BASS = preload("res://built-in music/trap-future-bass.mp3")
#-------------------------------------------------------------------------
var dict = {"CALM_FOREST":CALM_FOREST,
	"ELECTRO_MAGNA":ELECTROPHONK,
	"ELECTROPHONK":ELECTROPHONK,
	"EMOTIONAL_PIANO_MUSIC":EMOTIONAL_PIANO_MUSIC,
	"EPIC_BACKGROUND_ORCHESTRAL":EPIC_BACKGROUND_ORCHESTRAL,
	"HIGHBEAT":HIGHBEAT,
	"INTERSTELLAR":INTERSTELLAR,
	"LOFI_BEAT_CHILL":LOFI_BEAT_CHILL,
	"NIGHTFALL_FUTURE_BASS":NIGHTFALL_FUTURE_BASS,
	"PIANO":PIANO,
	"SPINNING_HEAD":SPINNING_HEAD,
	"TRAP_FUTURE_BASS":TRAP_FUTURE_BASS}
#---------------------------------------------------

func find(string,a:Array):
	for i in range(a.size()):
		if a[i]["name"]==string:
			return a[i]
	

func _ready() -> void:
	refresh.visible = false

func _process(delta: float) -> void:
	var size = Global.song_order.size()
	if size==0:
		songorder.text = "SONG LIST"
	else:
		var string = ""
		for i in range(size-1):
			string+=(Global.song_order[i] + ", ")
		songorder.text = string + Global.song_order[-1]
			
	if Global.refresh_for_loading==1:
		refresh.visible = true


func _on_refresh_pressed() -> void:
	Global.refresh_for_loading=0
	get_tree().change_scene_to_file("res://Scenes/loading.tscn")


func _on_back_pressed() -> void:
	Global.title_screen()
	get_tree().change_scene_to_file("res://Scenes/Start.tscn")


func _on_start_pressed() -> void:
	var l = 0
	if Global.difficulty==1:
		l=3
	elif Global.difficulty==2:
		l=2
	else:
		l= 0
		
	if Global.song_order.size()==0:
		$start.text = "please select songs"
	else:
		if Global.built_in==0:
			$start.text= "GENERATE GAME"
			var song_list = resources.loader().song_list
			for i in range(Global.song_order.size()):
				var list = find(Global.song_order[i],song_list)["data"]
				var BPS = list["rhythms"].size()/list["duration"]
				var new_array= {"rhythms":[],"duration":[]}
				var next_beat_index=0
				while next_beat_index!=list["rhythms"].size():
					if BPS>=4:
						new_array["rhythms"].append(list["rhythms"][next_beat_index])
						if next_beat_index+7<=list["rhythms"].size():
							next_beat_index+=2+l
						else:
							next_beat_index+=1
					elif BPS>=3:
						new_array["rhythms"].append(list["rhythms"][next_beat_index])
						if next_beat_index+3<=list["rhythms"].size():
							next_beat_index+=1+l
						else:
							next_beat_index+=1
					else:
						new_array["rhythms"].append(list["rhythms"][next_beat_index])
						next_beat_index+=1
				new_array["duration"]=list["duration"]
				Global.global_variable.append(new_array)
			#print(Global.global_variable)
			Global.global_variable[0]+=1
		else:
			for i in range(Global.song_order.size()):
				var list = Global.data_dict[Global.song_order[i]]["data"]
				MusicMangement.audio_files.append(dict[Global.song_order[i]])
				var BPS = list["rhythms"].size()/list["duration"]
				var new_array= {"rhythms":[],"duration":[]}
				var next_beat_index=0
				while next_beat_index!=list["rhythms"].size():
					if BPS>=4:
						new_array["rhythms"].append(list["rhythms"][next_beat_index])
						if next_beat_index+7<=list["rhythms"].size():
							next_beat_index+=3+l
						else:
							next_beat_index+=1
					elif BPS>=2.8:
						new_array["rhythms"].append(list["rhythms"][next_beat_index])
						if next_beat_index+3<=list["rhythms"].size():
							next_beat_index+=2+l
						else:
							next_beat_index+=1
					else:
						new_array["rhythms"].append(list["rhythms"][next_beat_index])
						next_beat_index+=1
				new_array["duration"]=list["duration"]
				Global.global_variable.append(new_array)
			#print(Global.global_variable)
			Global.global_variable[0]+=1
				
			
