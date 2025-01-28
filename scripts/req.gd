extends Node
@onready var http_request: HTTPRequest = $HTTPRequest

var save_folder = "user://songs/"
var data = 0

func _ready() -> void:
	data = resources.loader()


func _on_request_completed(result, response_code, headers, body):
	var json = JSON.parse_string(body.get_string_from_utf8())
	if json==null:
		%upload.text = "please upload!"
	else:
		%upload.text = "Song Upload 
Done"
		set_meta("json",json)
		#Global.global_variable.append(json)
	#print(Global.global_variable)
		for i in range(json.size()):
			if json[str(i+1)]["name"] not in data.song_name:
				data.song_name.append(json[str(i+1)]["name"])
				data.song_list.append(json[str(i+1)])
				#print(data.song_name)
				#print(json[str(i+1)]["name"])
				resources.save(data)
		Global.refresh_for_loading = 1
		#print(Global.refresh_for_loading)

	#var k = Global.global_variable[1]["name"]
	#print(k)
	#for i in range(0,len(json)):
		#download_mp3("http://127.0.0.1:5000/uploads/"+get_meta("json")[str(i+1)]["name"])
#
#2 -> LOADING AN MP3 FILE
#extends Node

#func download_mp3(file_url: String):
	#var http_request = HTTPRequest.new()
	#add_child(http_request)
#
	#http_request.request_completed.connect(self._http_request_completed)
#
	#var error = http_request.request(file_url)
	#if error != OK:
		#push_error("HTTP request error.")
		#return
	#set_meta("file_url", file_url)
#
#
#func _http_request_completed(result: int, response_code: int, headers: Array, body: PackedByteArray):
	#if result != HTTPRequest.RESULT_SUCCESS:
		#push_error("MP3 file couldn't be downloaded.")
		#return
#
	#var file_url = get_meta("file_url")
	#var save_path = save_folder + get_meta("json")["1"]["name"] # str(body["name"])
#
#
	#var file = FileAccess.open(save_path, FileAccess.WRITE)
	#if file == null:
		#push_error("Failed to open file for writing.")
		#return
#
	#file.store_buffer(body)
	#file.close()
	#
	#print("MP3 file downloaded successfully and saved to: %s" % save_path)
	#ResourceSaver.save(body,save_folder)







#=================================================================================================
#3. -> 	LOADING AN IMAGE
#extends Node
#func _ready():
	## Create an HTTP request node and connect its completion signal.
	#var http_request = HTTPRequest.new()
	#add_child(http_request)
	#http_request.request_completed.connect(self._http_request_completed)
#
	## Perform the HTTP request. The URL below returns a PNG image as of writing.
	#var error = http_request.request("http://192.168.1.6:5000/uploads/Figure_1.png")
	#if error != OK:
		#push_error("An error occurred in the HTTP request.")
#
## Called when the HTTP request is completed.
#func _http_request_completed(result, response_code, headers, body):
	#if result != HTTPRequest.RESULT_SUCCESS:
		#push_error("Image couldn't be downloaded. Try a different image.")
#
	#var image = Image.new()
	#var error = image.load_png_from_buffer(body)
	#if error != OK:
		#push_error("Couldn't load the image.")
#
	#var texture = ImageTexture.create_from_image(image)
#
	## Display the image in a TextureRect node.
	#var texture_rect = TextureRect.new()
	#add_child(texture_rect)
	#texture_rect.texture = texture
#===============================================================================================


func _on_upload_pressed() -> void:
	%upload.text= "please wait"
	http_request.request_completed.connect(_on_request_completed)
	http_request.request("http://localhost:5000/audio_analysis")
