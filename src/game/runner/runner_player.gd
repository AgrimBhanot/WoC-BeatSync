class_name RunnerPlayer
extends CharacterBody2D
## Runner mode (prototype): the knight runs right on its own and climbs walls.
## Jumping only works on the jump-marker tiles placed before each gap.

enum State {
	RUNNING,       ## normal running
	ON_JUMP_TILE,  ## standing on a jump marker: the jump key works
	FINISHED,      ## past the end of the map: walk off slowly
}

const SPEED := 100.0
const CLIMB_SPEED := -110.0
const GRAVITY := 500.0
const GRAVITY_SCALE := 3.0
const JUMP_VELOCITY := -SPEED * 5
const BOOST_FACTOR := 1.3
const FINISH_SPEED := 75.0

## Set by RunnerLevel from the tile under the player.
var state := State.RUNNING


func _physics_process(delta: float) -> void:
	if state == State.FINISHED:
		velocity.x = FINISH_SPEED
		move_and_slide()
		return

	if not is_on_floor():
		velocity.y += GRAVITY * delta * GRAVITY_SCALE
	velocity.x = SPEED
	if state == State.ON_JUMP_TILE:
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = JUMP_VELOCITY
		elif Input.is_action_pressed("jump"):
			velocity.x = SPEED * BOOST_FACTOR
	if is_on_floor():
		state = State.RUNNING
	if is_on_wall():
		velocity.y = CLIMB_SPEED
	elif not is_on_floor() and state == State.RUNNING:
		velocity.x = 0
	move_and_slide()
