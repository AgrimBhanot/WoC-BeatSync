extends Button


var k = Global.song_order


func _on_pressed() -> void:
	if $Label.text == "GET ANALYSIS DATA" :
		if Global.built_in==0:
			OS.shell_open("http://localhost:5000")
		else:
			pass

	elif text == "SELECT":
		Global.song_order.append($Label.text)
		#print(k)
		text = "de-select"
	elif text == "de-select":
		for i in range(k.size()):
			if k[i]==$Label.text:
				k.remove_at(i)
				break
		#print(k)
		text = "SELECT"
