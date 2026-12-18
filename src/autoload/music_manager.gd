extends Node
## Autoload "MusicManager": plays the song of the current level and keeps the
## song clock every level syncs its notes to.
##
## song_time() is the position in the song, in seconds, of the sound the player
## is hearing right now. It is negative during the count-in before the song
## starts, keeps running after the audio ends, and never goes backwards. It is
## based on the audio playback position (corrected for mixing and output
## latency), so notes stay locked to the music even if frames drop.

signal track_finished

enum ClockState { STOPPED, COUNT_IN, PLAYING }

## When the audio clock and the frame clock disagree by more than this
## (seconds), jump to the audio clock instead of easing towards it.
const RESYNC_THRESHOLD := 0.06
## How quickly the frame clock eases towards the audio clock (per frame).
const SMOOTHING := 0.12
## Seconds the playback position may stay frozen before the audio clock is ignored.
const STALL_LIMIT := 0.25

@onready var _player: AudioStreamPlayer = $AudioStreamPlayer

var _state := ClockState.STOPPED
var _time := 0.0
var _audio_ended := false
var _last_playback_position := -1.0
var _audio_stalled_for := 0.0


func _ready() -> void:
	_player.finished.connect(_on_player_finished)


func _process(delta: float) -> void:
	match _state:
		ClockState.COUNT_IN:
			_time += delta
			if _time >= 0.0:
				_state = ClockState.PLAYING
				if _player.stream != null:
					_player.play(_time)
		ClockState.PLAYING:
			_time += delta
			if _player.playing:
				_follow_audio_clock(delta)


## Starts [param stream] after a count-in of [param lead_in] seconds.
## song_time() runs from -lead_in.
func start_song(stream: AudioStream, lead_in: float) -> void:
	_player.stop()
	_player.stream = stream
	_player.stream_paused = false
	_audio_ended = false
	_time = -maxf(lead_in, 0.0)
	_last_playback_position = -1.0
	_audio_stalled_for = 0.0
	_state = ClockState.COUNT_IN
	if stream == null:
		push_warning("MusicManager: no audio for this song, running silently")


## Plays a stream without the song clock (menu music, previews).
func play(stream: AudioStream, from_position: float = 0.0) -> void:
	if stream == null:
		push_warning("MusicManager: no audio to play")
		return
	_state = ClockState.STOPPED
	_player.stream = stream
	_player.play(from_position)


func stop() -> void:
	_state = ClockState.STOPPED
	if _player.playing:
		_player.stop()


func set_paused(paused: bool) -> void:
	_player.stream_paused = paused


func is_playing() -> bool:
	return _player.playing


## True once the song's audio has played to its end.
func has_audio_ended() -> bool:
	return _audio_ended


## Seconds into the current song, adjusted by the player's sync offset.
func song_time() -> float:
	return _time - SaveManager.get_data().audio_offset_ms / 1000.0


## Eases the frame clock towards the audio playback position. If the audio
## position stops moving (no audio device), the frame clock runs on its own.
func _follow_audio_clock(delta: float) -> void:
	var position := _player.get_playback_position()
	if is_equal_approx(position, _last_playback_position):
		_audio_stalled_for += delta
	else:
		_audio_stalled_for = 0.0
	_last_playback_position = position
	if _audio_stalled_for > STALL_LIMIT:
		return
	var audio_time := position + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	var drift := audio_time - _time
	if drift > RESYNC_THRESHOLD:
		_time = audio_time
	elif drift < -RESYNC_THRESHOLD:
		_time -= delta * 0.5 # audio is behind: slow down, never go backwards
	else:
		_time += drift * SMOOTHING


func _on_player_finished() -> void:
	_audio_ended = true
	track_finished.emit()
