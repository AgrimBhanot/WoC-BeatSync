class_name GravityPlayer
extends CharacterBody2D
## Gravity mode (prototype): runs right automatically. Holding jump flips gravity
## so the player runs on the ceiling; "down" attacks the enemy in front.

const GRAVITY_SCALE := 15.0
## Seconds the death animation plays before the level restarts.
const DEATH_DELAY := 2.0

var _level: GravityLevel
var _elapsed := 0.0
var _segment := 0
var _dead := false
var _progress_saved := false

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var coins_label: Label = %CoinsLabel


func _ready() -> void:
	$AnimatedSprite2D.z_index = -20
	sprite.animation_finished.connect(func(): sprite.play("walk"))
	set_physics_process(false)


## Called by GravityLevel once the map and speed segments are ready.
func start(level: GravityLevel) -> void:
	_level = level
	_level.player_hurt.connect(func(): sprite.play("hurt"))
	_level.coins_changed.connect(func(_coins: int): _update_coins_label())
	_level.health_changed.connect(_on_health_changed)
	_update_coins_label()
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if Input.is_action_just_pressed("down"):
		sprite.play("attack")

	if _elapsed <= _level.segment_ends[_segment]:
		velocity.x = GravityLevel.BASE_SPEED * _level.segment_speeds[_segment]
	elif _segment + 1 < _level.segment_ends.size():
		_segment += 1
	elif not _progress_saved:
		_progress_saved = true
		SaveManager.add_progress(_level.coin_percent())

	var flipped := Input.is_action_pressed("ui_accept") and not _dead
	velocity += get_gravity() * delta * GRAVITY_SCALE * (-1.0 if flipped else 1.0)
	sprite.flip_v = flipped
	move_and_slide()


func _update_coins_label() -> void:
	coins_label.text = ":coins: %d" % _level.coin_percent()


func _on_health_changed(health: int) -> void:
	if health > 0 or _dead:
		return
	_dead = true
	sprite.play("death")
	z_index = 30
	get_tree().create_timer(DEATH_DELAY).timeout.connect(GameFlow.restart_level)
