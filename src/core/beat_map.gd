class_name BeatMap
extends RefCounted
## One playable song: its audio stream plus the beat (onset) times the levels spawn on.

## Display name / id of the song (built-in id such as "PIANO", or a custom file name).
var id: String
## Song length in seconds.
var duration: float
## Beat times in seconds, ascending.
var rhythms: Array[float] = []
## Audio to play. May be null if the file could not be loaded.
var stream: AudioStream


func _init(p_id: String = "", p_duration: float = 0.0, p_rhythms: Array = []) -> void:
	id = p_id
	duration = p_duration
	for t in p_rhythms:
		rhythms.append(float(t))


func is_empty() -> bool:
	return rhythms.is_empty()


## Beats per second over the whole song.
func density() -> float:
	return float(rhythms.size()) / duration if duration > 0.0 else 0.0


## Returns a copy with fewer beats, so dense songs stay playable.
##
## [param rules] is a list of {"min_density", "step", "lookahead"} dictionaries,
## checked in order (see SongLibrary for the values each song source uses).
## For the first rule whose min_density the song reaches, the map keeps one beat and
## then skips ahead by step + [param extra_skip] while there are at least
## lookahead beats left. Songs below every rule keep all their beats.
func thinned(rules: Array, extra_skip: int) -> BeatMap:
	var result := BeatMap.new(id, duration)
	result.stream = stream
	var rule := {}
	var bps := density()
	for r in rules:
		if bps >= r["min_density"]:
			rule = r
			break
	var count := rhythms.size()
	var i := 0
	while i < count:
		result.rhythms.append(rhythms[i])
		if not rule.is_empty() and i + rule["lookahead"] <= count:
			i += rule["step"] + extra_skip
		else:
			i += 1
	return result
