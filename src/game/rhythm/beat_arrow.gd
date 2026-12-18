class_name BeatArrow
extends Area2D
## An arrow that scrolls left towards the hit zone at x = 0.
## Pressing the matching key while it is inside the hit window defeats its enemy.

## Pixels per second. With the spawn x of RhythmLevel this sets the lead time.
const SPEED := 50.0
## How far from x = 0 (in pixels) a press still counts as a hit.
const HIT_WINDOW := 6.0
const HIT_POINTS := 10

enum Direction { UP, DOWN }

## The enemy this arrow belongs to. Set by RhythmLevel when it spawns the pair.
var enemy: SlimeEnemy
## UP appears twice as often as DOWN, as in the original game.
var direction: Direction = [Direction.UP, Direction.DOWN, Direction.UP].pick_random()

@onready var ray_cast_2d: RayCast2D = $RayCast2D
@onready var up_sprite: AnimatedSprite2D = $Up
@onready var down_sprite: AnimatedSprite2D = $Down


func _ready() -> void:
	up_sprite.visible = direction == Direction.UP
	down_sprite.visible = direction == Direction.DOWN


func _process(delta: float) -> void:
	if absf(position.x) <= HIT_WINDOW:
		if _matching_key_pressed():
			GameState.add_score(HIT_POINTS)
			if is_instance_valid(enemy):
				enemy.defeat()
	elif ray_cast_2d.is_colliding() and is_instance_valid(enemy):
		enemy.attack()
	position.x -= SPEED * delta


func _matching_key_pressed() -> bool:
	match direction:
		Direction.UP:
			return Input.is_action_just_pressed("up arrow")
		Direction.DOWN:
			return Input.is_action_just_pressed("down")
	return false
