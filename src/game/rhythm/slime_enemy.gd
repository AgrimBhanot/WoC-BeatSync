class_name SlimeEnemy
extends Area2D
## Slime that crawls towards the player while its beat arrow travels.
## It is removed together with its arrow, either defeated (player hit the beat)
## or after attacking (player missed it).

## Removes the arrow + enemy pair. Set by RhythmLevel.
signal finished

const SPEED := 5.0
## Squared distance at which the slime touches the player.
const TOUCH_DISTANCE_SQUARED := 220.0
const TOUCH_DAMAGE := 5
const MISS_DAMAGE := 5
const MISS_SCORE_PENALTY := 10
const ATTACK_DURATION := 0.25
const DEFEAT_DURATION := 0.1

@onready var body_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var smoke_sprite: AnimatedSprite2D = $Smoke
@onready var timer: Timer = $SmokeTimer

var _defeated := false


func _ready() -> void:
	timer.timeout.connect(_on_timer_timeout)


func _process(delta: float) -> void:
	var target := GameState.player_position
	var step := SPEED * delta
	if target.x <= position.x:
		position.x -= step
		body_sprite.flip_h = true
	if target.x >= position.x:
		position.x += step
		body_sprite.flip_h = false
	if target.y <= position.y:
		position.y -= step
	if target.y >= position.y:
		position.y += step

	if position.distance_squared_to(target) <= TOUCH_DISTANCE_SQUARED:
		GameState.damage(TOUCH_DAMAGE)
		attack()


## The player missed the beat: strike them, then disappear.
func attack() -> void:
	GameState.strike_player()
	_play_smoke(ATTACK_DURATION)


## The player hit the beat: disappear without hurting them.
func defeat() -> void:
	_defeated = true
	_play_smoke(DEFEAT_DURATION)


func _play_smoke(duration: float) -> void:
	body_sprite.z_index = -10
	smoke_sprite.z_index = 2
	smoke_sprite.play()
	timer.wait_time = duration
	timer.start()


func _on_timer_timeout() -> void:
	if not _defeated:
		GameState.damage(MISS_DAMAGE)
		GameState.lose_score(MISS_SCORE_PENALTY)
	finished.emit()
