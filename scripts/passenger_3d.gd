extends CharacterBody3D
const FramesBuilder: GDScript = preload("res://scripts/sprite_frames_builder.gd")
## Passageiro no mundo 3D — equivalente ao passenger.gd 2D.
## Espera na paragem (WAITING) até o lotador se aproximar e premir ESPAÇO
## ("chamar"), depois caminha até à BoardingZone do táxi (WALKING_TO_TAXI)
## e sobe (BOARDED) quando a zona de embarque o apanha.

signal boarded

enum State { WAITING, WALKING_TO_TAXI, BOARDED }

const DestinationLabelScript := preload("res://scripts/destination_label_3d.gd")
## walk.png: frames de 64x64; 64px * 0.028 ~= 1.79 m de altura de frame.
const PIXEL_SIZE := 0.028
const SHEET_PATH := "res://assets/sprites/walk.png"
const GRAVITY := 20.0

@export var walk_speed: float = 2.0
## Aponte para a BoardingZone do táxi no Inspector (ex: ../taxi/BoardingZone)
@export var boarding_target_path: NodePath

@export_group("Destino")
## Nome do destino mostrado no rótulo por cima do passageiro
@export var destination: String = "CAMAMA"
## Altura do rótulo acima dos pés do passageiro
@export var label_height: float = 2.0

var state: State = State.WAITING
var player_in_range: bool = false
var boarding_target: Node3D

@onready var sprite: AnimatedSprite3D = $AnimatedSprite3D
@onready var call_range: Area3D = $CallRange


func _ready() -> void:
	add_to_group("passenger")
	floor_snap_length = 0.4
	_setup_sprite()
	_setup_label()
	_resolve_boarding_target()
	if call_range:
		call_range.monitoring = true
		if not call_range.body_entered.is_connected(_on_call_range_body_entered):
			call_range.body_entered.connect(_on_call_range_body_entered)
		if not call_range.body_exited.is_connected(_on_call_range_body_exited):
			call_range.body_exited.connect(_on_call_range_body_exited)


func _setup_sprite() -> void:
	var sheet := load(SHEET_PATH) as Texture2D
	if sheet == null:
		push_warning("Passenger3D: não foi possível carregar %s" % SHEET_PATH)
		return
	# Mesmas animações/rects da cena 2D passenger.tscn (walk.png, 8 frames cada):
	# linha y=0 = costas (up), y=64 = perfil (left, flip para direita), y=128 = frente (down).
	var anims := [
		{"name": "npc_rival_up", "speed": 10.0, "loop": true, "rects": FramesBuilder.rects_row(0, 64, 64, 8, 0)},
		{"name": "npc_rivel_down", "speed": 10.0, "loop": true, "rects": FramesBuilder.rects_row(128, 64, 64, 8, 0)},
		{"name": "npc_rivel_left", "speed": 10.0, "loop": true, "rects": FramesBuilder.rects_row(64, 64, 64, 8, 0)},
	]
	sprite.sprite_frames = FramesBuilder.build(sheet, anims)
	FramesBuilder.configure_billboard(sprite, PIXEL_SIZE)
	sprite.play("npc_rivel_down")


func _setup_label() -> void:
	var label := DestinationLabelScript.new()
	label.text = destination
	label.label_height = label_height
	add_child(label)


func _resolve_boarding_target() -> void:
	if boarding_target_path != NodePath():
		boarding_target = get_node_or_null(boarding_target_path) as Node3D
	# Fallback: procura automaticamente a BoardingZone do táxi na cena
	if boarding_target == null:
		var taxi := get_tree().get_first_node_in_group("taxi")
		if taxi:
			boarding_target = taxi.get_node_or_null("BoardingZone") as Node3D
			if boarding_target == null:
				boarding_target = taxi as Node3D
	if boarding_target == null:
		push_warning("Passenger3D: boarding_target não encontrado. Atribua boarding_target_path no Inspector.")


func _physics_process(delta: float) -> void:
	match state:
		State.WAITING:
			velocity.x = 0.0
			velocity.z = 0.0
			if player_in_range and Input.is_action_just_pressed("chamar"):
				_resolve_boarding_target()
				if boarding_target:
					state = State.WALKING_TO_TAXI
					print("Passageiro a caminho do táxi!")
					_play("npc_rivel_down")
				else:
					print("Passageiro: sem alvo de embarque!")
		State.WALKING_TO_TAXI:
			if boarding_target == null:
				_resolve_boarding_target()
				if boarding_target == null:
					return
			var to_target := boarding_target.global_position - global_position
			to_target.y = 0.0
			if to_target.length() < 0.35:
				velocity.x = 0.0
				velocity.z = 0.0
				# Fica à espera que a BoardingZone do táxi chame board()
			else:
				velocity.x = to_target.normalized().x * walk_speed
				velocity.z = to_target.normalized().z * walk_speed
				_update_walk_animation(to_target)
		State.BOARDED:
			velocity.x = 0.0
			velocity.z = 0.0
	if is_on_floor():
		velocity.y = -2.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()


func _play(anim_name: StringName) -> void:
	if sprite.animation != anim_name or not sprite.is_playing():
		sprite.play(anim_name)


func _update_walk_animation(to_target: Vector3) -> void:
	if abs(to_target.x) > abs(to_target.z):
		sprite.flip_h = to_target.x > 0
		_play("npc_rivel_left")
	elif to_target.z < 0:
		sprite.flip_h = false
		_play("npc_rival_up")
	else:
		sprite.flip_h = false
		_play("npc_rivel_down")


func board() -> void:
	if state == State.BOARDED:
		return
	state = State.BOARDED
	hide()  # esconde também o rótulo (é filho do passageiro)
	set_physics_process(false)
	if call_range:
		call_range.set_deferred("monitoring", false)
	boarded.emit()


func _on_call_range_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_in_range = true
		print("Lotador perto do passageiro — pressione ESPAÇO para chamar")


func _on_call_range_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_in_range = false
