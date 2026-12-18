class_name NoteJudge
extends Node
## Turns key presses into judgements for a list of notes. Shared by every game
## mode: the level only decides how notes look and what happens on a hit or miss.
##
## Each lane has its own key ("down" = LOW, "up arrow" = HIGH, see project
## settings > Input Map). A press judges the earliest unjudged note of that lane
## if it is within Judgement.GOOD_WINDOW; notes that pass the window unhit are
## missed. Hold notes must then be held until their end.

signal note_hit(note: Note, grade: Judgement.Grade, offset: float)
signal note_missed(note: Note)
signal hold_finished(note: Note, completed: bool)
## A key was pressed. [param note] is the note it hit, or null for an empty press.
signal lane_pressed(lane: Note.Lane, note: Note)

const LANE_ACTIONS := {Note.Lane.LOW: "down", Note.Lane.HIGH: "up arrow"}
## Letting go of a hold this close to its end still completes it.
const HOLD_RELEASE_GRACE := 0.12

var notes: Array[Note] = []
## When true, every note is hit perfectly (debug / tests).
var autoplay := false

## Notes of each lane, in time order, and the index of the first unjudged one.
var _lanes := {Note.Lane.LOW: [], Note.Lane.HIGH: []}
var _cursor := {Note.Lane.LOW: 0, Note.Lane.HIGH: 0}
## The hold note being held in each lane, or null.
var _holding := {Note.Lane.LOW: null, Note.Lane.HIGH: null}
var _time := -INF


func setup(p_notes: Array[Note]) -> void:
	notes = p_notes
	for note in notes:
		_lanes[note.lane].append(note)


## Call once per frame with the song clock, before reading note states.
func update(time: float) -> void:
	_time = time
	for lane in _lanes:
		if autoplay:
			_autoplay_lane(lane)
		elif Input.is_action_just_pressed(LANE_ACTIONS[lane]):
			press(lane)
		_update_hold(lane, autoplay or Input.is_action_pressed(LANE_ACTIONS[lane]))
		_miss_late_notes(lane)


## Judges a press of [param lane] at the current song time.
func press(lane: Note.Lane) -> void:
	var note := _next_note(lane)
	if note == null or note.time - _time > Judgement.GOOD_WINDOW:
		lane_pressed.emit(lane, null)
		return
	var offset := _time - note.time
	var grade := Judgement.grade_for(offset)
	note.state = Note.State.HIT
	note.grade = grade
	_cursor[lane] += 1
	if note.is_hold():
		note.holding = true
		_holding[lane] = note
	GameState.register_hit(grade)
	lane_pressed.emit(lane, note)
	note_hit.emit(note, grade, offset)


## True while a hold note is being held in [param lane].
func is_holding(lane: Note.Lane) -> bool:
	return _holding[lane] != null


## True once every note has been judged and no hold is in progress.
func is_done() -> bool:
	for lane in _lanes:
		if _cursor[lane] < _lanes[lane].size() or _holding[lane] != null:
			return false
	return true


## Time the last note (including its hold) ends.
func last_note_end() -> float:
	var end := 0.0
	for note in notes:
		end = maxf(end, note.end_time())
	return end


func _next_note(lane: Note.Lane) -> Note:
	var lane_notes: Array = _lanes[lane]
	var i: int = _cursor[lane]
	return lane_notes[i] if i < lane_notes.size() else null


func _miss_late_notes(lane: Note.Lane) -> void:
	var note := _next_note(lane)
	while note != null and _time - note.time > Judgement.GOOD_WINDOW:
		note.state = Note.State.MISSED
		_cursor[lane] += 1
		GameState.register_miss()
		note_missed.emit(note)
		note = _next_note(lane)


func _update_hold(lane: Note.Lane, key_down: bool) -> void:
	var note: Note = _holding[lane]
	if note == null:
		return
	if _time >= note.end_time():
		_end_hold(lane, true)
	elif not key_down:
		_end_hold(lane, note.end_time() - _time <= HOLD_RELEASE_GRACE)
	else:
		GameState.register_hold_progress(get_process_delta_time())


func _end_hold(lane: Note.Lane, completed: bool) -> void:
	var note: Note = _holding[lane]
	_holding[lane] = null
	note.holding = false
	note.hold_completed = completed
	GameState.register_hold_end(completed)
	hold_finished.emit(note, completed)


func _autoplay_lane(lane: Note.Lane) -> void:
	var note := _next_note(lane)
	if note != null and _time >= note.time:
		press(lane)
