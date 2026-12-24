extends CharacterBody3D
## Táxi-lotação no mundo 3D — equivalente ao taxi.gd 2D, mas com o modelo
## 3D real (assets/sprites/hiace_van.glb, Toyota Hiace do Sketchfab) em vez
## do sprite 2D taxix_up.png. O modelo é escalado automaticamente para
## TARGET_LENGTH metros (a escala em que o GLB foi importado varia com a
## ferramenta que o exportou), centrado no táxi e com as rodas no chão.
##
## Fluxo (igual ao 2D): DRIVING_IN -> para na paragem (STOPPED) -> o
## passageiro entra na BoardingZone e sobe -> DEPARTING -> emite
## tutorial_completed ao sair do ecrã (o GameManager paga a recompensa).

signal tutorial_completed

enum State { DRIVING_IN, STOPPED, DEPARTING }

const DestinationLabelScript := preload("res://scripts/destination_label_3d.gd")
const VAN_SCENE: PackedScene = preload("res://assets/sprites/hiace_van.glb")

## Comprimento desejado da van no mundo (a Hiace real tem ~4.8 m).
const TARGET_LENGTH := 4.9

@export var drive_speed: float = 6.0
## Ponto de entrada (fora do enquadramento, a oeste)
@export var start_point: Vector3 = Vector3(-16, 0, 0)
## Paragem no meio do cenário (perto da paragem de passageiros)
@export var stop_point: Vector3 = Vector3(0, 0, 0)
## Saída a leste
@export var exit_point: Vector3 = Vector3(36, 0, 0)

@export_group("Destino")
## Nome do destino mostrado no rótulo por cima do táxi
@export var destination: String = "CAMAMA":
	set(value):
		destination = value
		if _label:
			_label.text = value
## Lugares do táxi (a barra verde do rótulo mostra quantos já estão ocupados)
@export var capacity: int = 4
## Altura do rótulo acima do chão (a van tem ~2 m)
@export var label_height: float = 2.55

@export_group("Modelo 3D")
## Rotação Y aplicada ao modelo GLB. No ficheiro, a frente da van está em
## +Z e o comprimento ao longo de Z; rodar +90° põe a frente virada a +X
## (sentido de marcha). Se a van aparecer de costas, use -90 (ou some 180).
@export var van_yaw_degrees: float = 90.0

var state: State = State.DRIVING_IN
var passenger_boarded: bool = false
var passengers_aboard: int = 0

var _label  # DestinationLabel3D
var _model_yaw: Node3D

@onready var boarding_zone: Area3D = $BoardingZone


func _ready() -> void:
	global_position = start_point
	_setup_model()
	_setup_label()
	# Garante que a zona de embarque existe e está ligada
	if boarding_zone == null:
		push_error("Taxi3D: BoardingZone não encontrada! Adicione um Area3D chamado 'BoardingZone' como filho do táxi.")
		return
	boarding_zone.monitoring = true
	boarding_zone.monitorable = true
	if not boarding_zone.body_entered.is_connected(_on_boarding_zone_body_entered):
		boarding_zone.body_entered.connect(_on_boarding_zone_body_entered)
	add_to_group("taxi")


func _setup_label() -> void:
	_label = DestinationLabelScript.new()
	_label.text = destination
	_label.label_height = label_height
	_label.show_bar = true
	_label.bar_value = 0.0
	add_child(_label)


func _setup_model() -> void:
	_model_yaw = Node3D.new()
	_model_yaw.name = "ModelYaw"
	add_child(_model_yaw)
	var model := VAN_SCENE.instantiate() as Node3D
	model.name = "VanModel"
	_model_yaw.add_child(model)
	_fit_van_model(model)


## Escala o modelo GLB para TARGET_LENGTH metros de comprimento, centrando-o
## em X/Z sobre o táxi e apoiando as rodas em y=0. Funciona independentemente
## da escala em que o GLB foi exportado/importado e do eixo do comprimento.
func _fit_van_model(model: Node3D) -> void:
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(model, meshes)
	if meshes.is_empty():
		push_warning("Taxi3D: modelo %s sem MeshInstance3D; a verificar o GLB." % VAN_SCENE.resource_path)
		return
	_model_yaw.rotation.y = deg_to_rad(van_yaw_degrees)
	# 1) Comprimento atual (maior eixo horizontal) já com o yaw aplicado.
	var aabb := _combined_aabb(_model_yaw, meshes)
	var longest := maxf(aabb.size.x, aabb.size.z)
	if longest <= 0.0:
		return
	var s := TARGET_LENGTH / longest
	model.scale = Vector3.ONE * s
	# 2) Com a escala aplicada, recentra em X/Z e encosta o fundo (rodas) em y=0.
	aabb = _combined_aabb(_model_yaw, meshes)
	var center := aabb.get_center()
	model.position = Vector3(-center.x, -aabb.position.y, -center.z)


func _collect_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		out.append(node as MeshInstance3D)
	for child in node.get_children():
		_collect_meshes(child, out)


## AABB combinada de todas as malhas, expressa no espaço de `reference`.
func _combined_aabb(reference: Node3D, meshes: Array[MeshInstance3D]) -> AABB:
	var inv := reference.global_transform.affine_inverse()
	var combined := AABB()
	var first := true
	for mi in meshes:
		var local_aabb: AABB = inv * mi.global_transform * mi.get_aabb()
		if first:
			combined = local_aabb
			first = false
		else:
			combined = combined.merge(local_aabb)
	return combined


func _physics_process(_delta: float) -> void:
	match state:
		State.DRIVING_IN:
			_move_towards(stop_point)
			if _horizontal_distance_to(stop_point) < 0.2:
				global_position.x = stop_point.x
				global_position.z = stop_point.z
				velocity = Vector3.ZERO
				state = State.STOPPED
				print("Táxi parou na paragem. Lotador pode chamar o passageiro (Espaço).")
		State.STOPPED:
			velocity = Vector3.ZERO
		State.DEPARTING:
			_move_towards(exit_point)
			if _horizontal_distance_to(exit_point) < 0.2:
				_finish_trip()
	move_and_slide()


func _horizontal_distance_to(target: Vector3) -> float:
	var delta: Vector3 = target - global_position
	delta.y = 0.0
	return delta.length()


func _move_towards(target: Vector3) -> void:
	var to_target := target - global_position
	to_target.y = 0.0
	if to_target.length() > 0.05:
		var dir := to_target.normalized()
		velocity.x = dir.x * drive_speed
		velocity.z = dir.z * drive_speed
		velocity.y = 0.0
	else:
		velocity = Vector3.ZERO


func _on_boarding_zone_body_entered(body: Node3D) -> void:
	if state != State.STOPPED or passenger_boarded:
		return
	if body.is_in_group("passenger"):
		passenger_boarded = true
		if body.has_method("board"):
			body.board()
		passengers_aboard += 1
		if _label:
			_label.bar_value = float(passengers_aboard) / float(maxi(capacity, 1))
		print("Passageiro subiu no táxi!")
		await get_tree().create_timer(0.6).timeout
		if not is_inside_tree():
			return
		state = State.DEPARTING
		print("Táxi a partir...")


func _finish_trip() -> void:
	velocity = Vector3.ZERO
	set_physics_process(false)
	print("Viagem concluída!")
	tutorial_completed.emit()
