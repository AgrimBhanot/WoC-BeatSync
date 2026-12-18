class_name LevelHud
extends CanvasLayer
## Heads-up display shared by every game mode: score, accuracy, combo, health,
## fever, song progress, judgement popups, the count-in and the pause menu.
## It only listens to GameState; levels call setup() and update_time().

signal restart_requested
signal quit_requested

const COUNTDOWN_TEXTS := ["3", "2", "1", "GO!"]

@onready var _score_label: Label = %ScoreLabel
@onready var _accuracy_label: Label = %AccuracyLabel
@onready var _song_label: Label = %SongLabel
@onready var _health_bar: ProgressBar = %HealthBar
@onready var _fever_bar: ProgressBar = %FeverBar
@onready var _combo_label: Label = %ComboLabel
@onready var _multiplier_label: Label = %MultiplierLabel
@onready var _judgement_label: Label = %JudgementLabel
@onready var _timing_label: Label = %TimingLabel
@onready var _fever_banner: Label = %FeverBanner
@onready var _fever_tint: ColorRect = %FeverTint
@onready var _damage_flash: ColorRect = %DamageFlash
@onready var _song_progress: ProgressBar = %SongProgress
@onready var _countdown: Label = %Countdown
@onready var _controls_hint: Label = %ControlsHint
@onready var _pause_menu: Control = %PauseMenu

var _duration := 1.0
var _beat_length := 0.5
var _shown_score := 0.0
var _judgement_tween: Tween
var _last_count := -1


func _ready() -> void:
	GameState.score_changed.connect(func(_score: int): _accuracy_label.text = "%.1f%%" % GameState.accuracy())
	GameState.combo_changed.connect(_on_combo_changed)
	GameState.health_changed.connect(_on_health_changed)
	GameState.fever_changed.connect(_on_fever_changed)
	GameState.fever_meter_changed.connect(func(value: float): _fever_bar.value = value)
	GameState.judged.connect(_on_judged)
	%ResumeButton.pressed.connect(set_paused.bind(false))
	%RestartButton.pressed.connect(func(): restart_requested.emit())
	%QuitButton.pressed.connect(func(): quit_requested.emit())
	_on_combo_changed(0, 1)
	_on_health_changed(GameState.health)
	_fever_bar.value = 0.0
	_judgement_label.text = ""
	_timing_label.text = ""


## [param mode_name] is shown next to the song title, [param hint] replaces the
## default controls text during the count-in (empty = keep the default).
func setup(song: BeatMap, mode_name: String, hint: String = "") -> void:
	_duration = maxf(song.duration, 1.0)
	_beat_length = song.beat_length()
	_song_label.text = "%s  -  %s  (%s)" % [mode_name, song.title, GameState.difficulty_name().to_upper()]
	if not hint.is_empty():
		_controls_hint.text = hint


## Called every frame by the level with the song clock.
func update_time(time: float) -> void:
	_song_progress.value = clampf(time / _duration, 0.0, 1.0)
	_shown_score = lerpf(_shown_score, GameState.score, 0.25)
	_score_label.text = str(int(round(_shown_score)))
	_update_countdown(time)
	if _fever_banner.visible:
		var pulse := 1.0 + 0.06 * sin(time * TAU * 2.0)
		_fever_banner.scale = Vector2(pulse, pulse)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()


func set_paused(paused: bool) -> void:
	get_tree().paused = paused
	MusicManager.set_paused(paused)
	_pause_menu.visible = paused
	if paused:
		%ResumeButton.grab_focus()


## Shows EARLY / LATE under the judgement, in milliseconds.
func show_timing(offset: float) -> void:
	var ms := int(round(offset * 1000.0))
	if absi(ms) <= int(Judgement.PERFECT_WINDOW * 1000.0):
		_timing_label.text = ""
	else:
		_timing_label.text = ("LATE +%d ms" if ms > 0 else "EARLY %d ms") % ms


func _update_countdown(time: float) -> void:
	_controls_hint.visible = time < 0.0
	if time >= _beat_length:
		_countdown.visible = false
		return
	# 3, 2, 1 on the last three beats before the song starts, then GO!
	var count := clampi(3 + int(floor(time / _beat_length)), 0, 3) if time < 0.0 else 3
	if time < -3.0 * _beat_length:
		_countdown.visible = false
		return
	_countdown.visible = true
	if count != _last_count:
		_last_count = count
		_countdown.text = COUNTDOWN_TEXTS[count]
		_countdown.scale = Vector2(1.6, 1.6)
		create_tween().tween_property(_countdown, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)


func _on_combo_changed(combo: int, multiplier: int) -> void:
	_combo_label.text = str(combo)
	_multiplier_label.text = "x%d" % multiplier
	_combo_label.get_parent().visible = combo >= 3
	if combo > 0:
		_combo_label.pivot_offset = _combo_label.size / 2.0
		_combo_label.scale = Vector2(1.15, 1.15)
		create_tween().tween_property(_combo_label, "scale", Vector2.ONE, 0.1)


func _on_health_changed(health: int) -> void:
	_health_bar.value = health
	var fill := _health_bar.get_theme_stylebox("fill").duplicate() as StyleBoxFlat
	fill.bg_color = Color(0.95, 0.25, 0.25) if health < 30 else Color(0.3, 0.85, 0.45)
	_health_bar.add_theme_stylebox_override("fill", fill)


func _on_judged(grade: Judgement.Grade) -> void:
	_accuracy_label.text = "%.1f%%" % GameState.accuracy()
	_judgement_label.text = Judgement.NAMES[grade]
	_judgement_label.add_theme_color_override("font_color", Judgement.COLORS[grade])
	_judgement_label.modulate.a = 1.0
	_judgement_label.scale = Vector2(1.3, 1.3)
	if _judgement_tween != null:
		_judgement_tween.kill()
	_judgement_tween = create_tween()
	_judgement_tween.tween_property(_judgement_label, "scale", Vector2.ONE, 0.1)
	_judgement_tween.tween_property(_judgement_label, "modulate:a", 0.0, 0.3).set_delay(0.35)
	if grade == Judgement.Grade.MISS:
		_timing_label.text = ""
		_damage_flash.color.a = 0.25
		create_tween().tween_property(_damage_flash, "color:a", 0.0, 0.3)


func _on_fever_changed(active: bool) -> void:
	_fever_banner.visible = active
	_fever_tint.visible = active
	if active:
		_fever_banner.pivot_offset = _fever_banner.size / 2.0
