extends Node
class_name song_player
@onready var audio_stream_player_2d: AudioStreamPlayer2D = $AudioStreamPlayer2D
@onready var img_dusk: Sprite2D = $bg/ImgDusk
@onready var img_desert: Sprite2D = $bg/ImgDesert
@onready var img_night: Sprite2D = $bg/ImgNight


var audio_files = []  # Dynamic list of audio files
var current_index = 0

# Function to load all audio files from a given path
#func load_audio_files(path: String) -> Array:
	#var audio_list = []
	#var dir_access = DirAccess.open(path)
	#if dir_access == null:
		#print("Failed to open directory: %s" % path)
		#return audio_list
#
	## Iterate over all files in the directory
	#dir_access.list_dir_begin()
	#var file_name = dir_access.get_next()
	#while file_name != "":
		#if not dir_access.current_is_dir() and (file_name.ends_with(".mp3") or file_name.ends_with(".wav")):
			#var file_path = path + "/" + file_name
			#print("Found audio file: %s" % file_path)
#
			## Handle WAV files
			#if file_name.ends_with(".wav"):
				#var wav_stream = AudioStreamWAV.new()
				#var wav_file = FileAccess.open(file_path, FileAccess.READ)
				#if wav_file:
					#wav_stream.set_data(wav_file.get_buffer(wav_file.get_length()))
					#audio_list.append(wav_stream)
					#wav_file.close()
#
			## Handle MP3 files
			#elif file_name.ends_with(".mp3"):
				#var mp3_stream = AudioStreamMP3.new()
				#var mp3_file = FileAccess.open(file_path, FileAccess.READ)
				#if mp3_file:
					#mp3_stream.set_data(mp3_file.get_buffer(mp3_file.get_length()))
					#audio_list.append(mp3_stream)
					#mp3_file.close()
#
		#file_name = dir_access.get_next()
	#dir_access.list_dir_end()
	#return audio_list


func _ready():
	## Path to the folder containing audio files
	#var path = "user://songs/"
	## Load all audio files from the folder
	#audio_files = load_audio_files(path)
	#if audio_files.size()>0:
		#print("Loaded audio files successfully.")
	#else:
		#print("No audio files found in the folder: %s" % path)
	var bg = [img_desert,img_dusk,img_night]
	bg[randi()%3].position = Vector2i(0,0)
	

#func _process(delta: float) -> void:
	#var path = "user://songs/"
#
	#if Global.global_variable[0]==2:
		#print("Loaded audio files successfully.")
		#play_next_track()
		#set_process(false)
#
#
	## Function to play the next track in the list
#func play_next_track():
	#if current_index < audio_files.size():
		#audio_stream_player_2d.stream = audio_files[current_index]
		#audio_stream_player_2d.play()
		#print("Playing track:", current_index + 1)
		#current_index += 1
	#else:
		#print("Finished playing all tracks.")
		#current_index = 0  # Reset index to replay if desired



# Signal callback for when a track finishes playing
#func _on_audio_stream_player_2d_finished() -> void:
	#play_next_track()

#	=================================================================================================================
