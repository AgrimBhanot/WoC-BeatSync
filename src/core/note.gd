class_name Note
extends RefCounted
## One note of a chart: press a lane at a time, optionally keep holding it.

## Lanes. Each game mode shows them differently (arrows, coins, ceiling/floor),
## but LOW is always the "down" key and HIGH the "up" key.
enum Lane { LOW, HIGH }
enum State { PENDING, HIT, MISSED }

## Seconds from the start of the song.
var time: float
var lane: Lane
## Hold length in seconds (0 = a tap note).
var hold: float
## How strong the sound behind the note is (0..1), from the analyzer.
var strength: float
## Position in the chart.
var index: int

var state := State.PENDING
var grade := Judgement.Grade.MISS
## For hold notes: true while the key is held, then whether it was held to the end.
var holding := false
var hold_completed := false

## The node that shows this note in the current level (set by the level).
var view: Node


func _init(p_time: float = 0.0, p_lane: Lane = Lane.LOW, p_hold: float = 0.0, p_strength: float = 1.0) -> void:
	time = p_time
	lane = p_lane
	hold = p_hold
	strength = p_strength


func is_hold() -> bool:
	return hold > 0.0


func end_time() -> float:
	return time + hold


func is_judged() -> bool:
	return state != State.PENDING


## Builds a note from one entry of a chart file: {"t", "lane", "hold", "s"}.
static func from_dict(data: Dictionary) -> Note:
	return Note.new(
		float(data.get("t", 0.0)),
		Lane.HIGH if int(data.get("lane", 0)) == 1 else Lane.LOW,
		float(data.get("hold", 0.0)),
		float(data.get("s", 1.0)),
	)
