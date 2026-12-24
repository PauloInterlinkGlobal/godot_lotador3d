extends CharacterBody2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
const SPEED := 120.0
const RUN_MULTIPLIER := 1.65

enum Direction { DOWN, UP, LEFT, RIGHT }
var facing_direction: Direction = Direction.DOWN
var energy: float = 100.0
var sprint_enabled: bool = true

func _ready() -> void:
	add_to_group("player")

func _physics_process(_delta: float) -> void:
	var input_vector := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var speed := SPEED
	if Input.is_action_pressed("correr") and sprint_enabled and energy > 0.0:
		speed *= RUN_MULTIPLIER
	velocity = input_vector * speed
	move_and_slide()
	update_animation(input_vector)

func update_animation(input_vector: Vector2) -> void:
	var is_moving := input_vector.length() > 0.1

	if is_moving:
		if abs(input_vector.x) > abs(input_vector.y):
			facing_direction = Direction.RIGHT if input_vector.x > 0 else Direction.LEFT
		else:
			facing_direction = Direction.DOWN if input_vector.y > 0 else Direction.UP

	match facing_direction:
		Direction.LEFT:
			sprite.flip_h = false
			sprite.play("run_left" if is_moving else "idle_left")
		Direction.RIGHT:
			sprite.flip_h = true
			sprite.play("run_left" if is_moving else "idle_left")
		Direction.UP:
			sprite.flip_h = false
			sprite.play("run_up" if is_moving else "idle_up")
		Direction.DOWN:
			sprite.flip_h = false
			sprite.play("run_down" if is_moving else "idle_down")

func set_energy(value: float) -> void:
	energy = clampf(value, 0.0, 100.0)

func set_sprint_enabled(enabled: bool) -> void:
	sprint_enabled = enabled
