class_name PurpleEnemy
extends Area2D
## Gravity mode enemy. Attack it ("down") as you pass to collect it; letting it
## get behind you costs health.

const HIT_RANGE_SQUARED := 220.0
## The hit check compares the squared distance against this offset (16 px squared).
const HIT_OFFSET_SQUARED := 256.0
const COLLECT_HEAL := 2
const PASS_DAMAGE := 10
## How far behind the player (in pixels) the enemy counts as missed / is removed.
const MISS_DISTANCE := 20.0
const DESPAWN_DISTANCE := 1024.0

var level: GravityLevel
var on_ceiling := false

var _missed := false


func _ready() -> void:
	$AnimatedSprite2D.flip_v = on_ceiling


func _process(_delta: float) -> void:
	var player_pos := level.player.position
	if absf(position.distance_squared_to(player_pos) - HIT_OFFSET_SQUARED) <= HIT_RANGE_SQUARED \
			and Input.is_action_just_pressed("down"):
		level.health += COLLECT_HEAL
		level.coins += 1
		queue_free()
		return
	if position.x + DESPAWN_DISTANCE < player_pos.x:
		queue_free()
		return
	if position.x + MISS_DISTANCE < player_pos.x and not _missed:
		_missed = true
		level.health -= PASS_DAMAGE
		level.player_hurt.emit()
