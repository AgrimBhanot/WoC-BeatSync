
extends Node

@onready var audio_stream_player: AudioStreamPlayer = $AudioStreamPlayer
@onready var timer: Timer = $Timer

var audio_files = []  # List of audio tracks
var current_track_index = 0

# Function to load audio files
func load_audio_files(path: String) -> void:
	var i  = 0
	var dir_access = DirAccess.open(path)
	if dir_access == null:
		print("Failed to open directory: %s" % path)
		return

	dir_access.list_dir_begin()
	var file_name = dir_access.get_next()
	while file_name != "":
		if i==Global.song_order.size():
			break
		if not dir_access.current_is_dir() and (file_name.ends_with(".mp3") or file_name.ends_with(".wav")):
			var file_path = path + "/" + file_name
			print("Loaded: %s" % file_path)
			

			# Handle WAV files
			if file_name.ends_with(".wav") and file_name == Global.song_order[i]:
				var wav_stream = AudioStreamWAV.new()
				var wav_file = FileAccess.open(file_path, FileAccess.READ)
				if wav_file:
					wav_stream.set_data(wav_file.get_buffer(wav_file.get_length()))
					audio_files.append(wav_stream)
					wav_file.close()
					i+=1

			# Handle MP3 files
			elif file_name.ends_with(".mp3") and file_name == Global.song_order[i]:
				var mp3_stream = AudioStreamMP3.new()
				var mp3_file = FileAccess.open(file_path, FileAccess.READ)
				if mp3_file:
					mp3_stream.set_data(mp3_file.get_buffer(mp3_file.get_length()))
					audio_files.append(mp3_stream)
					mp3_file.close()
					i+=1
			#file_name = dir_access.get_next()
			if i!=Global.song_order.size() and file_name=="":
				dir_access.list_dir_begin()
				file_name=dir_access.get_next()
			else:
				file_name = dir_access.get_next()
	dir_access.list_dir_end()

# Function to play the current track
func play_current_track():
	if current_track_index < audio_files.size():
		audio_stream_player.stream = audio_files[current_track_index]
		audio_stream_player.play()
		print("Playing track %d" % (current_track_index + 1))
	else:
		print("No more tracks to play.")

# Function to stop playback
func stop():
	if audio_stream_player.playing:
		audio_stream_player.stop()

# Move to the next track
func next_track():
	if current_track_index >= audio_files.size():
		current_track_index = 0  # Loop back to the first track if desired
	play_current_track()



func _process(delta: float) -> void:

	if Global.global_variable[0]==0:
		if Global.built_in==0:
			var path = "user://songs/" 
			load_audio_files(path)
			if audio_files.size() > 0:
				print('success')
			else:
				print("No audio files found.")
		else:
			if audio_files.size() > 0:
				print('success')
			else:
				print("No audio files found.")
		print(audio_files.size())
		Global.global_variable[0]=1
		get_tree().change_scene_to_file("res://Scenes/test1.tscn")
		#get_tree().change_scene_to_file("res://worldgen2/worldgen_2.tscn")
		#play_current_track()
		set_process(false)


func _on_audio_stream_player_finished() -> void:
	current_track_index += 1
	

	if current_track_index < audio_files.size():
		timer.start()
		print("timer started")
	else:
		timer.start()

var scenes = ["res://Scenes/test1.tscn","res://wfc/worldgen.tscn","res://worldgen2/worldgen_2.tscn"]
func _on_timer_timeout() -> void:
	var next_scene = randi()%3
	Global.reset()
	if current_track_index < audio_files.size():
		Global.global_variable[0]+=1
		
		if next_scene == 1:
			get_tree().change_scene_to_file(scenes[next_scene])
			next_track()
			print(current_track_index)
		else:
			get_tree().change_scene_to_file(scenes[next_scene])

	else:
		Global.title_screen()
		get_tree().change_scene_to_file("res://Scenes/Start.tscn")
		print("all tracks finished")
