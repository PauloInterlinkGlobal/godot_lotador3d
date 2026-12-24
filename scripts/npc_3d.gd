extends CharacterBody3D
const FramesBuilder: GDScript = preload("res://scripts/sprite_frames_builder.gd")
## NPC pedestre ambiente no mundo 3D — equivalente ao npc.gd 2D:
## vagueia pela paragem mudando de direção de tempos em tempos.

@export var speed: float = 1.5
@export var change_direction_time: float = 2.0

const PIXEL_SIZE := 0.028
const SHEET_PATH := "res://assets/sprites/character-spritesheet.png"
const GRAVITY := 20.0

var direction: Vector3 = Vector3.RIGHT
var timer: float = 0.0

@onready var animated_sprite: AnimatedSprite3D = $AnimatedSprite3D


func _ready() -> void:
	floor_snap_length = 0.4
	_setup_sprite()
	_change_direction()


func _setup_sprite() -> void:
	var sheet := load(SHEET_PATH) as Texture2D
	if sheet == null:
		push_warning("NPC3D: não foi possível carregar %s" % SHEET_PATH)
		return
	# Mesmas animações/rects da cena 2D npc.tscn (colunas 1..8 da sheet):
	# y=512 = costas (up), y=576 = perfil (left), y=640 = frente (down).
	var anims := [
		{"name": "npc_rival_up", "speed": 10.0, "loop": true, "rects": FramesBuilder.rects_row(512, 64, 64, 8, 64)},
		{"name": "npc_rivel_down", "speed": 10.0, "loop": true, "rects": FramesBuilder.rects_row(640, 64, 64, 8, 64)},
		{"name": "npc_rivel_left", "speed": 10.0, "loop": true, "rects": FramesBuilder.rects_row(576, 64, 64, 8, 64)},
	]
	animated_sprite.sprite_frames = FramesBuilder.build(sheet, anims)
	FramesBuilder.configure_billboard(animated_sprite, PIXEL_SIZE)
	animated_sprite.play("npc_rivel_down")


func _physics_process(delta: float) -> void:
	timer += delta

	if timer >= change_direction_time:
		timer = 0.0
		_change_direction()

	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if is_on_floor():
		velocity.y = -2.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	_update_animation()


func _change_direction() -> void:
	var directions := [
		Vector3.RIGHT,
		Vector3.LEFT,
		Vector3(0, 0, -1),  # para longe da câmara ("cima" no ecrã 2D)
		Vector3(0, 0, 1),   # para a câmara ("baixo" no ecrã 2D)
	]
	direction = directions[randi() % directions.size()]


func _play(anim_name: StringName) -> void:
	if animated_sprite.animation != anim_name or not animated_sprite.is_playing():
		animated_sprite.play(anim_name)


## Vector3.UP/DOWN no plano XZ: UP é -Z (para longe da câmara) — em Godot 3D
## Vector3.UP é +Y (vertical), por isso usam-se explicitamente -Z/+Z aqui.
func _update_animation() -> void:
	if direction.x > 0:
		animated_sprite.flip_h = true
		_play("npc_rivel_left")
	elif direction.x < 0:
		animated_sprite.flip_h = false
		_play("npc_rivel_left")
	elif direction.z < 0:
		animated_sprite.flip_h = false
		_play("npc_rival_up")
	elif direction.z > 0:
		animated_sprite.flip_h = false
		_play("npc_rivel_down")
