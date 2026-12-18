class_name LaneTrack
extends Node2D
## The two note lanes of rhythm mode, drawn in code: lane bands, beat lines
## that scroll with the music, the hit markers and the notes (arrows with hold
## trails). Notes scroll from spawn_x to hit_x in scroll_time seconds.

const LANE_Y := {Note.Lane.LOW: 95.0, Note.Lane.HIGH: 74.0}
const LANE_COLORS := {Note.Lane.LOW: Color("5ad1ff"), Note.Lane.HIGH: Color("ff7ad9")}
const LANE_ARROWS := {Note.Lane.LOW: "down", Note.Lane.HIGH: "up"}
const TOP := 62.0
const BOTTOM := 107.0
const NOTE_SIZE := 16.0
const MISSED_COLOR := Color(0.45, 0.45, 0.5, 0.6)

var hit_x := -140.0
var spawn_x := 205.0
var scroll_time := 1.8
var time := 0.0

var _song: BeatMap
var _notes: Array[Note] = []
var _flash := {Note.Lane.LOW: 0.0, Note.Lane.HIGH: 0.0}
var _beat_glow := 0.0


func setup(song: BeatMap, p_hit_x: float, p_scroll_time: float) -> void:
	_song = song
	hit_x = p_hit_x
	scroll_time = p_scroll_time


func add_note(note: Note) -> void:
	_notes.append(note)


## X position of something that happens at [param event_time].
func x_at(event_time: float) -> float:
	return hit_x + (spawn_x - hit_x) * (event_time - time) / scroll_time


func flash_lane(lane: Note.Lane, strength: float = 1.0) -> void:
	_flash[lane] = maxf(_flash[lane], strength)


func pulse_beat(strength: float) -> void:
	_beat_glow = strength


func update(p_time: float, delta: float) -> void:
	time = p_time
	for lane in _flash:
		_flash[lane] = maxf(_flash[lane] - delta * 5.0, 0.0)
	_beat_glow = maxf(_beat_glow - delta * 4.0, 0.0)
	_notes = _notes.filter(_is_visible)
	queue_redraw()


func _is_visible(note: Note) -> bool:
	if note.holding:
		return true
	if note.state == Note.State.HIT:
		return false
	return x_at(note.end_time()) > -220.0


func _draw() -> void:
	# Lane bands and the hit line.
	draw_rect(Rect2(-200, TOP, 400, BOTTOM - TOP + 4), Color(0.03, 0.01, 0.08, 0.55))
	for lane in LANE_Y:
		var y: float = LANE_Y[lane]
		draw_rect(Rect2(-200, y - 10, 400, 20), Color(0.06, 0.03, 0.14, 0.6))
		draw_line(Vector2(-200, y), Vector2(200, y), Color(LANE_COLORS[lane], 0.12), 1.0)
	_draw_beat_lines()
	draw_line(Vector2(hit_x, TOP), Vector2(hit_x, BOTTOM), Color(1, 1, 1, 0.35 + 0.4 * _beat_glow), 2.0)
	# Hit markers.
	for lane in LANE_Y:
		var y: float = LANE_Y[lane]
		var color: Color = LANE_COLORS[lane]
		var flash: float = _flash[lane]
		var size := NOTE_SIZE + 2.0 + 4.0 * flash
		draw_texture_rect(SpriteSheets.arrow(LANE_ARROWS[lane]), Rect2(hit_x - size / 2, y - size / 2, size, size),
				false, Color(color, 0.3 + 0.7 * flash))
		draw_arc(Vector2(hit_x, y), 10.0 + 4.0 * flash, 0, TAU, 24, Color(color, 0.35 + 0.65 * flash), 1.5)
	# Notes, latest first so earlier notes are drawn on top.
	for i in range(_notes.size() - 1, -1, -1):
		_draw_note(_notes[i])


func _draw_beat_lines() -> void:
	if _song == null or _song.beats.is_empty():
		return
	var i := maxi(_song.beats.bsearch(time - 0.4), 0)
	while i < _song.beats.size() and _song.beats[i] <= time + scroll_time:
		var beat := _song.beats[i]
		var x := x_at(beat)
		var j := _song.downbeats.bsearch(beat - 0.02)
		var is_downbeat := j < _song.downbeats.size() and absf(_song.downbeats[j] - beat) < 0.02
		draw_line(Vector2(x, TOP), Vector2(x, BOTTOM), Color(1, 1, 1, 0.22 if is_downbeat else 0.07), 1.0)
		i += 1


func _draw_note(note: Note) -> void:
	var y: float = LANE_Y[note.lane]
	var color: Color = LANE_COLORS[note.lane]
	if note.state == Note.State.MISSED:
		color = MISSED_COLOR
	var head_x := x_at(note.time)
	if note.holding:
		head_x = hit_x
	if note.is_hold():
		var tail_x := x_at(note.end_time())
		if tail_x > head_x:
			var glow := 0.25 * sin(time * 30.0) if note.holding else 0.0
			draw_line(Vector2(head_x, y), Vector2(tail_x, y), Color(color, 0.5 + glow), 8.0)
			draw_line(Vector2(head_x, y), Vector2(tail_x, y), Color(1, 1, 1, 0.45), 2.0)
			draw_circle(Vector2(tail_x, y), 4.0, color)
	if note.holding:
		return
	var size := NOTE_SIZE
	# Notes swell slightly as they reach the hit line.
	var closeness := 1.0 - clampf(absf(note.time - time) / 0.25, 0.0, 1.0)
	size += 3.0 * closeness
	draw_circle(Vector2(head_x, y), size * 0.55, Color(0.05, 0.03, 0.12, 0.8))
	draw_texture_rect(SpriteSheets.arrow(LANE_ARROWS[note.lane]),
			Rect2(head_x - size / 2, y - size / 2, size, size), false, color)
