extends CharacterBody3D
const FramesBuilder: GDScript = preload("res://scripts/sprite_frames_builder.gd")
## Jogador (lotador) no mundo 3D — equivalente ao player.gd 2D.
## Movimento no plano XZ a partir das mesmas actions (move_left/right/up/down,
## correr, chamar): esquerda/direita -> eixo X, cima/baixo -> eixo -Z/+Z
## (a câmara olha para norte, por isso "cima" no ecrã é para longe, -Z).
## A personagem continua a ser o AnimatedSprite2D original, agora um
## AnimatedSprite3D com billboard vertical (ver sprite_frames_builder.gd).

const SPEED := 3.2
const RUN_MULTIPLIER := 1.65
const GRAVITY := 20.0
## player_sheet.png: frames de 89x116; 116px * 0.015 ~= 1.74 m de altura.
const PIXEL_SIZE := 0.015
const SHEET_PATH := "res://assets/sprites/player_sheet.png"

enum Direction { DOWN, UP, LEFT, RIGHT }
var facing_direction: Direction = Direction.DOWN
var energy: float = 100.0
var sprint_enabled: bool = true

@onready var sprite: AnimatedSprite3D = $AnimatedSprite3D


func _ready() -> void:
	add_to_group("player")
	floor_snap_length = 0.4
	_setup_sprite()


func _setup_sprite() -> void:
	var sheet := load(SHEET_PATH) as Texture2D
	if sheet == null:
		push_warning("Player3D: não foi possível carregar %s" % SHEET_PATH)
		return
	# Mesmas animações/rects da cena 2D player.tscn (idle 2 frames, run 4 frames).
	var anims := [
		{"name": "idle_down", "speed": 5.0, "loop": true, "rects": FramesBuilder.rects_row(0, 89, 116, 2, 0)},
		{"name": "idle_up", "speed": 5.0, "loop": true, "rects": FramesBuilder.rects_row(116, 89, 116, 2, 0)},
		{"name": "idle_left", "speed": 5.0, "loop": true, "rects": FramesBuilder.rects_row(232, 89, 116, 2, 0)},
		{"name": "run_down", "speed": 10.0, "loop": true, "rects": FramesBuilder.rects_row(0, 89, 116, 4, 178)},
		{"name": "run_up", "speed": 10.0, "loop": true, "rects": FramesBuilder.rects_row(116, 89, 116, 4, 178)},
		{"name": "run_left", "speed": 10.0, "loop": true, "rects": FramesBuilder.rects_row(232, 89, 116, 4, 178)},
	]
	sprite.sprite_frames = FramesBuilder.build(sheet, anims)
	FramesBuilder.configure_billboard(sprite, PIXEL_SIZE)
	sprite.play("idle_down")


func _physics_process(delta: float) -> void:
	var input_vector := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var speed := SPEED
	if Input.is_action_pressed("correr") and sprint_enabled and energy > 0.0:
		speed *= RUN_MULTIPLIER
	var dir := Vector3(input_vector.x, 0.0, input_vector.y)
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if is_on_floor():
		velocity.y = -2.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	_update_animation(input_vector)


func _play(anim_name: StringName) -> void:
	if sprite.animation != anim_name or not sprite.is_playing():
		sprite.play(anim_name)


func _update_animation(input_vector: Vector2) -> void:
	var is_moving := input_vector.length() > 0.1

	if is_moving:
		if abs(input_vector.x) > abs(input_vector.y):
			facing_direction = Direction.RIGHT if input_vector.x > 0 else Direction.LEFT
		else:
			facing_direction = Direction.DOWN if input_vector.y > 0 else Direction.UP

	match facing_direction:
		Direction.LEFT:
			sprite.flip_h = false
			_play("run_left" if is_moving else "idle_left")
		Direction.RIGHT:
			sprite.flip_h = true
			_play("run_left" if is_moving else "idle_left")
		Direction.UP:
			sprite.flip_h = false
			_play("run_up" if is_moving else "idle_up")
		Direction.DOWN:
			sprite.flip_h = false
			_play("run_down" if is_moving else "idle_down")


func set_energy(value: float) -> void:
	energy = clampf(value, 0.0, 100.0)


func set_sprint_enabled(enabled: bool) -> void:
	sprint_enabled = enabled
