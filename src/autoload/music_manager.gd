extends Node
## Autoload "MusicManager": plays the song of the current level.
##
## It only handles audio. What happens when a song ends (next level, title
## screen, ...) is decided by GameFlow, which listens to track_finished.

signal track_finished

@onready var _player: AudioStreamPlayer = $AudioStreamPlayer


func _ready() -> void:
	_player.finished.connect(func(): track_finished.emit())


func play(stream: AudioStream) -> void:
	if stream == null:
		push_warning("MusicManager: no audio for this song")
		return
	_player.stream = stream
	_player.play()


func stop() -> void:
	if _player.playing:
		_player.stop()


func is_playing() -> bool:
	return _player.playing
