extends Node
## Autoload "GameState": what the player picked in the menus, the songs queued for
## this session, and the live stats of the song being played (score, combo,
## health, fever, judgement counts).
##
## Levels report every judgement through register_hit() / register_miss() and the
## HUD listens to the signals, so all three game modes score the same way.

signal health_changed(health: int)
signal score_changed(score: int)
signal combo_changed(combo: int, multiplier: int)
signal judged(grade: Judgement.Grade)
signal fever_changed(active: bool)
signal fever_meter_changed(value: float)
signal song_order_changed(song_order: Array[String])
signal health_depleted

enum Difficulty { NONE, EASY, MEDIUM, HARD }

const MAX_HEALTH := 100
## Health lost per missed note, per difficulty.
const MISS_DAMAGE := {Difficulty.NONE: 8, Difficulty.EASY: 6, Difficulty.MEDIUM: 8, Difficulty.HARD: 11}
## Health lost when a hold note is let go too early.
const HOLD_BREAK_DAMAGE := 4
## The combo multiplier goes up by one every COMBO_STEP notes, up to MAX_MULTIPLIER.
const COMBO_STEP := 10
const MAX_MULTIPLIER := 4
## Fever: PERFECT and GREAT hits fill the meter; when it is full, scores are
## doubled for FEVER_DURATION seconds.
const FEVER_FILL := {Judgement.Grade.PERFECT: 0.05, Judgement.Grade.GREAT: 0.025}
const FEVER_DURATION := 8.0
const FEVER_SCORE_FACTOR := 2
## Points per second for holding a hold note.
const HOLD_POINTS_PER_SECOND := 120

# --- Session (chosen in the menus) -------------------------------------------
var difficulty: Difficulty = Difficulty.NONE
## Song ids in the order the player selected them.
var song_order: Array[String] = []
## Songs built from song_order when the game starts.
var playlist: Array[BeatMap] = []
var current_song_index := 0
## Debug: hit every note perfectly (used by tests; toggle in a level with F9).
var autoplay := false

# --- Current song --------------------------------------------------------------
var health := MAX_HEALTH:
	set(value):
		health = clampi(value, 0, MAX_HEALTH)
		health_changed.emit(health)
var score := 0:
	set(value):
		score = value
		score_changed.emit(score)
var combo := 0
var max_combo := 0
## Number of notes per Judgement.Grade.
var counts: Array[int] = [0, 0, 0, 0]
var holds_completed := 0
var holds_total := 0
var fever_meter := 0.0
var fever_time := 0.0
## Filled in by GameFlow when a song ends, read by the results screen.
var last_result := {}


func _process(delta: float) -> void:
	if fever_time > 0.0:
		fever_time -= delta
		fever_meter = maxf(fever_time / FEVER_DURATION, 0.0)
		fever_meter_changed.emit(fever_meter)
		if fever_time <= 0.0:
			fever_time = 0.0
			fever_changed.emit(false)


func difficulty_name() -> String:
	match difficulty:
		Difficulty.EASY:
			return "easy"
		Difficulty.HARD:
			return "hard"
	return "medium"


func current_song() -> BeatMap:
	if current_song_index < playlist.size():
		return playlist[current_song_index]
	return null


func has_next_song() -> bool:
	return current_song_index + 1 < playlist.size()


func is_song_selected(song_id: String) -> bool:
	return song_id in song_order


func toggle_song(song_id: String) -> void:
	if is_song_selected(song_id):
		song_order.erase(song_id)
	else:
		song_order.append(song_id)
	song_order_changed.emit(song_order)


func is_fever() -> bool:
	return fever_time > 0.0


## 1 + one step per COMBO_STEP combo, doubled during fever.
func multiplier() -> int:
	var m := mini(1 + combo / COMBO_STEP, MAX_MULTIPLIER)
	return m * (FEVER_SCORE_FACTOR if is_fever() else 1)


func register_hit(grade: Judgement.Grade) -> void:
	counts[grade] += 1
	combo += 1
	max_combo = maxi(max_combo, combo)
	score += Judgement.POINTS[grade] * multiplier()
	health += Judgement.HEAL[grade]
	if not is_fever() and FEVER_FILL.has(grade):
		fever_meter = minf(fever_meter + FEVER_FILL[grade], 1.0)
		fever_meter_changed.emit(fever_meter)
		if fever_meter >= 1.0:
			fever_time = FEVER_DURATION
			fever_changed.emit(true)
	judged.emit(grade)
	combo_changed.emit(combo, multiplier())


func register_miss() -> void:
	counts[Judgement.Grade.MISS] += 1
	combo = 0
	judged.emit(Judgement.Grade.MISS)
	combo_changed.emit(combo, multiplier())
	_take_damage(MISS_DAMAGE[difficulty])


## Points for holding a hold note during [param seconds].
func register_hold_progress(seconds: float) -> void:
	score += int(round(HOLD_POINTS_PER_SECOND * seconds * multiplier()))


func register_hold_end(completed: bool) -> void:
	holds_total += 1
	if completed:
		holds_completed += 1
	else:
		_take_damage(HOLD_BREAK_DAMAGE)


## Percentage (0..100) of how well the notes so far were hit.
func accuracy() -> float:
	var judged_notes := 0
	var weighted := 0.0
	for grade in counts.size():
		judged_notes += counts[grade]
		weighted += counts[grade] * Judgement.ACCURACY_WEIGHT[grade]
	return 100.0 * weighted / judged_notes if judged_notes > 0 else 100.0


func miss_damage() -> int:
	return MISS_DAMAGE[difficulty]


## Resets the per-song stats (when a level starts or restarts).
func reset_level() -> void:
	health = MAX_HEALTH
	score = 0
	combo = 0
	max_combo = 0
	counts = [0, 0, 0, 0]
	holds_completed = 0
	holds_total = 0
	fever_meter = 0.0
	fever_time = 0.0


## Clears everything chosen in the menus (when going back to the title screen).
func reset_session() -> void:
	reset_level()
	difficulty = Difficulty.NONE
	song_order.clear()
	playlist.clear()
	current_song_index = 0
	last_result = {}


func _take_damage(amount: int) -> void:
	if health <= 0:
		return
	health -= amount
	if health <= 0:
		health_depleted.emit()
