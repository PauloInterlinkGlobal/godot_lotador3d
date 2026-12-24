extends Node3D

# LOTADOR — protótipo 2.5D isométrico.
# O cenário e os personagens são 3D; a câmara fixa dá a leitura isométrica.

const WALK_SPEED := 5.0
const RUN_MULTIPLIER := 1.65
const BOARD_DISTANCE := 2.8

var player: CharacterBody3D
var passenger: CharacterBody3D
var taxi: Node3D
var taxi_destination := "CAMAMA"
var passenger_called := false
var passenger_boarded := false
var taxi_departing := false
var money := 0
var seconds_left := 180.0
var energy := 100.0
var hud_label: Label
var status_label: Label
var camera: Camera3D

func _ready() -> void:
	_build_world()
	_build_player()
	_build_taxi()
	_build_passenger()
	_build_hud()
	_update_hud()

func _physics_process(delta: float) -> void:
	if seconds_left > 0.0:
		seconds_left = maxf(0.0, seconds_left - delta)
	_update_player(delta)
	_update_passenger(delta)
	_update_taxi(delta)
	_update_camera()
	_update_hud()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("chamar") and not passenger_called and not passenger_boarded:
		if player.global_position.distance_to(passenger.global_position) <= BOARD_DISTANCE:
			passenger_called = true
			status_label.text = "Passageiro chamado! A caminho do táxi."
		else:
			status_label.text = "Aproxima-te do passageiro para chamar."
	if event.is_action_pressed("correr") and energy <= 0.0:
		status_label.text = "Sem energia! Caminha para recuperar."

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = ProceduralSkyMaterial.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.78, 0.88)
	environment.ambient_light_energy = 0.7
	env.environment = environment
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -28, 0)
	sun.light_energy = 1.15
	add_child(sun)

	_make_box(self, "Piso", Vector3(48, 0.3, 38), Vector3(0, -0.25, 0), Color("#b7a47a"))
	var floor_body := StaticBody3D.new()
	floor_body.name = "ColisaoPiso"
	floor_body.position = Vector3(0, -0.25, 0)
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(48, 0.3, 38)
	floor_shape.shape = floor_box
	floor_body.add_child(floor_shape)
	add_child(floor_body)
	_make_box(self, "Estrada", Vector3(48, 0.08, 10), Vector3(0, -0.04, 0), Color("#343b42"))
	for x in range(-22, 23, 5):
		_make_box(self, "Marca_estrada", Vector3(2.0, 0.025, 0.12), Vector3(x, 0.015, 0), Color("#f4d35e"))
	_make_box(self, "Passeio_Norte", Vector3(48, 0.22, 2.5), Vector3(0, 0.02, -6.2), Color("#d8c9a6"))
	_make_box(self, "Passeio_Sul", Vector3(48, 0.22, 2.5), Vector3(0, 0.02, 6.2), Color("#d8c9a6"))

	# Pequenos edifícios e bancas dão escala e identidade à paragem.
	_make_building(Vector3(-15, 0, -12), Vector3(7, 5, 5), Color("#d99b62"), "Cantina")
	_make_building(Vector3(-5, 0, -13), Vector3(6, 7, 5), Color("#e7d2a7"), "Predio")
	_make_building(Vector3(14, 0, -12), Vector3(8, 4, 5), Color("#b9c6b1"), "Banca")
	_make_box(self, "Banca_toldo", Vector3(4.5, 0.25, 2.4), Vector3(14, 2.8, -12), Color("#b83b32"))
	for x in [-20.0, -11.0, 5.0, 21.0]:
		_make_palm(Vector3(x, 0, 9.0 if x < 0 else -9.0))
	_make_box(self, "Abrigo", Vector3(5.5, 0.18, 2.4), Vector3(5, 3.1, -6.5), Color("#287a68"))
	for x in [2.5, 7.5]:
		_make_box(self, "Abrigo_pilar", Vector3(0.16, 3.0, 0.16), Vector3(x, 1.5, -6.5), Color("#e8e1d2"))

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Lotador"
	player.position = Vector3(-5, 0.1, 3.0)
	player.add_to_group("player")
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.75
	collider.shape = capsule
	collider.position.y = 0.88
	player.add_child(collider)
	_make_capsule_visual(player, "Corpo", 0.42, 1.25, Vector3(0, 0.92, 0), Color("#2364a5"))
	_make_sphere(player, "Cabeca", 0.29, Vector3(0, 1.72, 0), Color("#8b573c"))
	_make_box(player, "Mochila", Vector3(0.52, 0.55, 0.22), Vector3(0, 1.0, 0.35), Color("#d5a12e"))
	add_child(player)

func _build_taxi() -> void:
	taxi = Node3D.new()
	taxi.name = "Candongueiro"
	taxi.position = Vector3(11, 0, 0)
	_make_box(taxi, "Carroceria", Vector3(4.2, 1.65, 1.9), Vector3(0, 1.0, 0), Color("#e9c72d"))
	_make_box(taxi, "Teto", Vector3(2.5, 0.75, 1.72), Vector3(-0.25, 2.15, 0), Color("#f1d94b"))
	_make_box(taxi, "Vidro_frontal", Vector3(0.06, 0.58, 1.45), Vector3(1.02, 1.65, 0), Color("#8bc5d8"))
	_make_box(taxi, "Vidro_lateral", Vector3(1.25, 0.55, 0.035), Vector3(-0.25, 1.68, 0.97), Color("#8bc5d8"))
	_make_box(taxi, "Parachoques", Vector3(0.18, 0.22, 2.0), Vector3(2.12, 0.48, 0), Color("#34383d"))
	for x in [-1.35, 1.35]:
		for z in [-1.0, 1.0]:
			_make_wheel(taxi, Vector3(x, 0.48, z))
	var sign := Label3D.new()
	sign.text = "TAXI • " + taxi_destination
	sign.position = Vector3(0, 3.1, 0)
	sign.font_size = 48
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	taxi.add_child(sign)
	add_child(taxi)

func _build_passenger() -> void:
	passenger = CharacterBody3D.new()
	passenger.name = "Passageiro"
	passenger.position = Vector3(0, 0.1, 3.0)
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.65
	collider.shape = capsule
	collider.position.y = 0.82
	passenger.add_child(collider)
	_make_capsule_visual(passenger, "Corpo", 0.34, 1.12, Vector3(0, 0.82, 0), Color("#3d936f"))
	_make_sphere(passenger, "Cabeca", 0.25, Vector3(0, 1.58, 0), Color("#71442f"))
	var tag := Label3D.new()
	tag.text = "CAMAMA"
	tag.position = Vector3(0, 2.25, 0)
	tag.font_size = 40
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	passenger.add_child(tag)
	add_child(passenger)

func _update_player(delta: float) -> void:
	var input := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	)
	var direction := Vector3(input.x, 0, input.y).normalized()
	var running := Input.is_action_pressed("correr") and energy > 0.0 and direction.length() > 0.1
	var speed := WALK_SPEED * (RUN_MULTIPLIER if running else 1.0)
	player.velocity.x = direction.x * speed
	player.velocity.z = direction.z * speed
	if not player.is_on_floor():
		player.velocity.y -= 20.0 * delta
	else:
		player.velocity.y = 0.0
	player.move_and_slide()
	if running:
		energy = maxf(0.0, energy - 25.0 * delta)
	else:
		energy = minf(100.0, energy + 15.0 * delta)

func _update_passenger(delta: float) -> void:
	if not passenger_called or passenger_boarded:
		return
	var target := taxi.global_position + Vector3(-2.8, 0, 0)
	var offset := target - passenger.global_position
	if offset.length() > 0.55:
		var direction := offset.normalized()
		passenger.velocity = direction * 2.2
		passenger.velocity.y = -20.0 * delta if not passenger.is_on_floor() else 0.0
		passenger.move_and_slide()
	else:
		passenger_boarded = true
		passenger.visible = false
		money += randi_range(100, 200)
		status_label.text = "Passageiro embarcou! +Kz. O táxi vai partir."

func _update_taxi(delta: float) -> void:
	if passenger_boarded and not taxi_departing:
		taxi_departing = true
	if taxi_departing:
		taxi.position.x += 8.0 * delta
		if taxi.position.x > 28.0:
			taxi.position = Vector3(11, 0, 0)
			passenger.position = Vector3(-1, 0.1, 3)
			passenger.visible = true
			passenger_called = false
			passenger_boarded = false
			taxi_departing = false
			status_label.text = "Novo passageiro! Aproxima-te e pressiona ESPAÇO."

func _update_camera() -> void:
	if camera and player:
		camera.global_position = player.global_position + Vector3(15, 18, 15)
		camera.look_at(player.global_position + Vector3(0, 0.5, 0), Vector3.UP)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 14)
	panel.custom_minimum_size = Vector2(300, 112)
	layer.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	hud_label = Label.new()
	hud_label.add_theme_font_size_override("font_size", 18)
	box.add_child(hud_label)
	status_label = Label.new()
	status_label.text = "WASD/Setas: mover • Shift: correr • Espaço: chamar"
	status_label.position = Vector2(0, 0)
	status_label.add_theme_font_size_override("font_size", 17)
	layer.add_child(status_label)
	status_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	status_label.position = Vector2(18, -48)
	status_label.add_theme_color_override("font_color", Color("#fff3c4"))
	status_label.add_theme_color_override("font_shadow_color", Color("#222222"))
	status_label.add_theme_constant_override("shadow_offset_x", 2)
	status_label.add_theme_constant_override("shadow_offset_y", 2)

	camera = Camera3D.new()
	camera.name = "CameraIsometrica"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 24.0
	camera.position = Vector3(15, 18, 15)
	camera.current = true
	add_child(camera)
	camera.look_at(Vector3.ZERO, Vector3.UP)

func _update_hud() -> void:
	if hud_label:
		hud_label.text = "LOTADOR 2.5D\nKz: %d     Tempo: %02d:%02d\nEnergia: %d%%" % [money, int(seconds_left) / 60, int(seconds_left) % 60, roundi(energy)]

func _make_box(parent: Node, node_name: String, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = _material(color)
	parent.add_child(instance)
	return instance

func _make_capsule_visual(parent: Node, node_name: String, radius: float, height: float, pos: Vector3, color: Color) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = _material(color)
	parent.add_child(instance)

func _make_sphere(parent: Node, node_name: String, radius: float, pos: Vector3, color: Color) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = _material(color)
	parent.add_child(instance)

func _make_wheel(parent: Node, pos: Vector3) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.42
	mesh.bottom_radius = 0.42
	mesh.height = 0.22
	var wheel := MeshInstance3D.new()
	wheel.mesh = mesh
	wheel.position = pos
	wheel.rotation_degrees.z = 90
	wheel.material_override = _material(Color("#202226"))
	parent.add_child(wheel)

func _make_building(pos: Vector3, size: Vector3, color: Color, label: String) -> void:
	var building := Node3D.new()
	building.position = pos
	_make_box(building, label, size, Vector3(0, size.y / 2.0, 0), color)
	_make_box(building, "Porta", Vector3(0.9, 1.8, 0.08), Vector3(0, 0.9, size.z / 2.0 + 0.045), Color("#62452f"))
	add_child(building)

func _make_palm(pos: Vector3) -> void:
	var palm := Node3D.new()
	palm.position = pos
	_make_box(palm, "Tronco", Vector3(0.35, 4.0, 0.35), Vector3(0, 2, 0), Color("#795437"))
	for i in range(5):
		var leaf := _make_box(palm, "Folha", Vector3(0.22, 0.12, 2.5), Vector3(0, 4.0, 0), Color("#39764b"))
		leaf.rotation_degrees.y = float(i) * 72.0
	add_child(palm)

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	return material
