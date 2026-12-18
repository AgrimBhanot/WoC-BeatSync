class_name RhythmPlayer
extends CharacterBody2D
## The knight in rhythm mode: walks and jumps, and gets knocked back by lightning
## when a slime attacks.

const SPEED := 150.0
const JUMP_VELOCITY := -350.0
## Random sideways push (left or right) and upward hop when struck.
const KNOCKBACK := Vector2(5, -10)

@onready var body_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var lightning_sprite: AnimatedSprite2D = $Lightning
@onready var lightning_sound: AudioStreamPlayer = $LightningSound

## Several strikes can arrive in one frame; they are handled once per physics frame.
var _struck := false


func _ready() -> void:
	GameState.player_struck.connect(func(): _struck = true)
	lightning_sprite.animation_finished.connect(func(): lightning_sprite.visible = false)


func _physics_process(delta: float) -> void:
	GameState.player_position = position
	if not is_on_floor():
		velocity += get_gravity() * delta
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var direction := Input.get_axis("left arrow", "right arrow")
	if direction:
		velocity.x = direction * SPEED
		body_sprite.flip_h = direction < 0
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
	move_and_slide()

	if _struck:
		_struck = false
		_play_lightning()


func _play_lightning() -> void:
	lightning_sprite.visible = true
	lightning_sprite.play("default")
	position += Vector2(KNOCKBACK.x * [1, -1].pick_random(), KNOCKBACK.y)
	lightning_sound.play()
