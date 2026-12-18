class_name BeatMap
extends RefCounted
## One playable song: its audio plus the chart made by tools/beat_analyzer
## (beat grid, downbeats, loudness per beat and the notes for one difficulty).

## Song id: a built-in id such as "PIANO", or "user:<file name>" for imported songs.
var id: String
## Name shown to the player.
var title: String
## Song length in seconds.
var duration: float
## Tempo in beats per minute.
var tempo: float
## Beat times in seconds, ascending. Levels pulse the camera and other
## music-driven effects on these.
var beats: PackedFloat64Array = []
## The first beat of every bar.
var downbeats: PackedFloat64Array = []
## Loudness of each beat, 0..1 (same length as beats).
var energy: PackedFloat64Array = []
## Audio to play. May be null if the file could not be loaded.
var stream: AudioStream

var _note_data: Array = []


## Reads a chart file (format: see tools/beat_analyzer/analyze.py) and keeps the
## notes of [param difficulty] ("easy", "medium" or "hard").
## Returns null if the file is missing or broken.
static func from_chart_file(path: String, difficulty: String) -> BeatMap:
	if not FileAccess.file_exists(path):
		push_warning("BeatMap: chart not found: %s" % path)
		return null
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary) or not (parsed.get("notes") is Dictionary):
		push_warning("BeatMap: not a chart file: %s" % path)
		return null
	var map := BeatMap.new()
	map.duration = float(parsed.get("duration", 0.0))
	map.tempo = float(parsed.get("tempo", 120.0))
	map.beats = PackedFloat64Array(parsed.get("beats", []))
	map.downbeats = PackedFloat64Array(parsed.get("downbeats", []))
	map.energy = PackedFloat64Array(parsed.get("energy", []))
	var all_notes: Dictionary = parsed["notes"]
	map._note_data = all_notes.get(difficulty, all_notes.get("medium", []))
	return map


func is_empty() -> bool:
	return _note_data.is_empty()


func note_count() -> int:
	return _note_data.size()


## Fresh Note objects for one play of the song (so a retry starts clean).
func make_notes() -> Array[Note]:
	var notes: Array[Note] = []
	for entry in _note_data:
		var note := Note.from_dict(entry)
		note.index = notes.size()
		notes.append(note)
	return notes


## Seconds per beat.
func beat_length() -> float:
	return 60.0 / tempo if tempo > 0.0 else 0.5


## Loudness (0..1) around [param time], from the per-beat energy curve.
func energy_at(time: float) -> float:
	if energy.is_empty() or beats.is_empty():
		return 0.5
	var i := clampi(beats.bsearch(time) - 1, 0, energy.size() - 1)
	return energy[i]
