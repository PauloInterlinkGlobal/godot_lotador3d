extends Node3D
## Cenário 3D da paragem de táxi (Luanda) — construído por código para ser
## ajustável sem depender de TileMaps 2D. Layout (metros, origem no ponto
## onde o táxi para; +X leste, -Z norte para longe da câmara):
##   - Estrada de asfalto ao longo de X (z entre -2.3 e +2.3), por onde o
##     táxi entra (oeste) e sai (este), com faixa central e passadeiras.
##   - Passeio norte (z -5.0..-2.3): onde o passageiro espera e o lotador
##     o chama — abrigo de paragem, caixas, árvores e prédios atrás.
##   - Passeio sul (z +2.3..+5.0): bancas/stall baixo (a câmara fica a sul,
##     por isso nada alto deste lado para não tapar a vista).
##   - Limites invisíveis do jogador: x -15.5..30.5, z -6..+6 (o táxi tem
##     máscara de colisão 0 e atravessa os limites leste/oeste à vontade).
## Superfícies pisáveis ficam todas a y=0 (tiras visuais com poucos cm de
## espessura sem colisão), por isso o jogador anda sem tropeçar em degraus.

const ROAD_HALF := 2.3
const BOUNDS_X_MIN := -15.5
const BOUNDS_X_MAX := 30.5
const BOUNDS_Z_MIN := -6.0
const BOUNDS_Z_MAX := 6.0

var _rng := RandomNumberGenerator.new()
var _materials: Dictionary = {}


func _ready() -> void:
	_rng.set_seed(20261224)
	_build_ground()
	_build_road_markings()
	_build_shelter()
	_build_lamps()
	_build_trees()
	_build_props()
	_build_buildings()
	_build_skyline()
	_build_bounds()


# ---------------------------------------------------------------- materiais
func _mat(color: Color, roughness: float = 0.95) -> StandardMaterial3D:
	var key := "%s|%.2f" % [color.to_html(), roughness]
	if _materials.has(key):
		return _materials[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	_materials[key] = mat
	return mat


func _mat_emissive(color: Color, energy: float = 1.2) -> StandardMaterial3D:
	var key := "e%s|%.2f" % [color.to_html(), energy]
	if _materials.has(key):
		return _materials[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	_materials[key] = mat
	return mat


# ---------------------------------------------------------------- primitivas
func _box(parent: Node, size: Vector3, pos: Vector3, color: Color, roughness: float = 0.95) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _mat(color, roughness)
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi


func _cylinder(parent: Node, radius: float, height: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.material = _mat(color)
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi


func _sphere(parent: Node, radius: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 10
	mesh.rings = 6
	mesh.material = _mat(color)
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi


func _static_box(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)


# ---------------------------------------------------------------- terreno
func _build_ground() -> void:
	# Base de terra/areia com colisão (topo em y=0 em toda a área jogável).
	_box(self, Vector3(140, 0.12, 44), Vector3(10, -0.06, 0), Color("#c9974f"))
	_static_box(Vector3(10, -0.06, 0), Vector3(140, 0.12, 44))
	# Estrada de asfalto.
	_box(self, Vector3(140, 0.06, ROAD_HALF * 2.0), Vector3(10, 0.02, 0), Color("#383d42"), 1.0)
	# Passeios norte e sul.
	_box(self, Vector3(140, 0.08, 2.7), Vector3(10, 0.01, -3.65), Color("#b5b0a4"))
	_box(self, Vector3(140, 0.08, 2.7), Vector3(10, 0.01, 3.65), Color("#aaa393"))
	# Guias/meio-fio.
	_box(self, Vector3(140, 0.1, 0.22), Vector3(10, 0.05, -ROAD_HALF - 0.08), Color("#9aa0a3"))
	_box(self, Vector3(140, 0.1, 0.22), Vector3(10, 0.05, ROAD_HALF + 0.08), Color("#9aa0a3"))
	# Faixas de relva atrás dos passeios.
	_box(self, Vector3(140, 0.04, 1.8), Vector3(10, 0.0, -6.9), Color("#5d8a3c"))
	_box(self, Vector3(140, 0.04, 1.6), Vector3(10, 0.0, 6.9), Color("#678f42"))
	# Manchas de terra para quebrar a monotonia do chão.
	for i in 16:
		var south := _rng.randf() < 0.5
		var z := _rng.randf_range(5.4, 9.5) if south else _rng.randf_range(-9.5, -5.6)
		var r := _rng.randf_range(0.8, 2.2)
		var patch := _cylinder(self, r, 0.03, Vector3(_rng.randf_range(-24, 44), 0.015, z), Color("#bd8b4a"))
		patch.scale = Vector3(1.0, 1.0, _rng.randf_range(0.5, 0.8))


func _build_road_markings() -> void:
	var yellow := Color("#f2c230")
	var white := Color("#f4f2ea")
	# Faixa central tracejada.
	var x := -36.0
	while x < 56.0:
		_box(self, Vector3(1.5, 0.03, 0.16), Vector3(x, 0.065, 0), yellow)
		x += 3.2
	# Passadeiras (uma perto da paragem, outra a oeste).
	for crossing_x in [7.0, -13.0]:
		for i in 5:
			_box(self, Vector3(0.55, 0.03, 3.9), Vector3(crossing_x + (i - 2) * 1.05, 0.065, 0), white)
	# Baía de estacionamento do táxi (contorno amarelo na faixa norte).
	_box(self, Vector3(6.4, 0.03, 0.18), Vector3(0, 0.065, -2.02), yellow)
	_box(self, Vector3(6.4, 0.03, 0.18), Vector3(0, 0.065, -0.18), yellow)
	_box(self, Vector3(0.18, 0.03, 2.0), Vector3(-3.2, 0.065, -1.1), yellow)
	_box(self, Vector3(0.18, 0.03, 2.0), Vector3(3.2, 0.065, -1.1), yellow)


# ---------------------------------------------------------------- paragem
func _build_shelter() -> void:
	var shelter := Node3D.new()
	shelter.name = "AbrigoParagem"
	shelter.position = Vector3(4.6, 0, -4.55)
	add_child(shelter)
	var frame := Color("#37424a")
	for px in [-1.9, 1.9]:
		for pz in [-0.65, 0.65]:
			_cylinder(shelter, 0.06, 2.6, Vector3(px, 1.3, pz), frame)
	# Telhado esbranquiçado com faixa vermelha (estilo paragem improvisada).
	_box(shelter, Vector3(4.4, 0.12, 1.8), Vector3(0, 2.66, 0), Color("#e8e2d4"))
	_box(shelter, Vector3(4.4, 0.3, 0.08), Vector3(0, 2.45, 0.9), Color("#c8402e"))
	# Banco.
	_box(shelter, Vector3(3.4, 0.12, 0.5), Vector3(0, 0.55, 0.1), Color("#8a5a33"))
	_box(shelter, Vector3(0.18, 0.55, 0.45), Vector3(-1.4, 0.27, 0.1), frame)
	_box(shelter, Vector3(0.18, 0.55, 0.45), Vector3(1.4, 0.27, 0.1), frame)
	_static_box(Vector3(4.6, 0.3, -4.45), Vector3(3.4, 0.6, 0.55))
	# Poste com placa "TÁXI" amarelo emissivo.
	_cylinder(shelter, 0.05, 3.1, Vector3(-2.6, 1.55, 0.8), frame)
	var sign := _box(shelter, Vector3(0.85, 0.55, 0.06), Vector3(-2.6, 2.8, 0.8), Color("#f2c230"))
	sign.material_override = _mat_emissive(Color("#f2c230"), 0.7)


func _build_lamps() -> void:
	var pole_color := Color("#2f383f")
	var x := -18.0
	var north := true
	while x < 42.0:
		var z := -2.9 if north else 2.9
		var toward := 1.0 if north else -1.0  # braço virado para a estrada
		var lamp := Node3D.new()
		lamp.position = Vector3(x, 0, z)
		add_child(lamp)
		_cylinder(lamp, 0.07, 4.5, Vector3(0, 2.25, 0), pole_color)
		_box(lamp, Vector3(0.08, 0.08, 1.3), Vector3(0, 4.45, toward * 0.6), pole_color)
		var head := _box(lamp, Vector3(0.22, 0.1, 0.5), Vector3(0, 4.42, toward * 1.15), Color("#ffd98a"))
		head.material_override = _mat_emissive(Color("#ffd98a"), 1.6)
		x += 11.0
		north = not north


func _build_trees() -> void:
	var trunk := Color("#6e4a2b")
	var leaf_a := Color("#4c7a34")
	var leaf_b := Color("#5d8c3c")
	var spots := [
		Vector3(-14, 0, -6.8), Vector3(-6, 0, -7.0), Vector3(10, 0, -6.9),
		Vector3(19, 0, -7.0), Vector3(27, 0, -6.8), Vector3(-21, 0, -6.9),
		Vector3(35, 0, -7.0), Vector3(-18, 0, -6.7),
	]
	for pos in spots:
		var tree := Node3D.new()
		tree.position = pos
		add_child(tree)
		_cylinder(tree, 0.13, 1.9, Vector3(0, 0.95, 0), trunk)
		_sphere(tree, 1.25, Vector3(0, 2.6, 0), leaf_a)
		_sphere(tree, 0.9, Vector3(0.7, 2.1, 0.3), leaf_b)
		_sphere(tree, 0.8, Vector3(-0.7, 2.2, -0.2), leaf_b)
		_static_box(pos + Vector3(0, 0.9, 0), Vector3(0.5, 1.8, 0.5))


func _build_props() -> void:
	# Pilha de caixas junto ao passeio norte.
	var crate := Color("#a9703c")
	_box(self, Vector3(0.65, 0.65, 0.65), Vector3(-5.2, 0.33, -5.2), crate)
	_box(self, Vector3(0.65, 0.65, 0.65), Vector3(-4.5, 0.33, -5.3), Color("#8f5c30"))
	var top_crate := _box(self, Vector3(0.6, 0.6, 0.6), Vector3(-4.9, 0.95, -5.2), crate)
	top_crate.rotation.y = 0.4
	_static_box(Vector3(-4.85, 0.65, -5.25), Vector3(1.5, 1.3, 0.9))
	# Bidões.
	_cylinder(self, 0.32, 0.9, Vector3(-3.6, 0.45, -5.3), Color("#3f6ea5"))
	_cylinder(self, 0.32, 0.9, Vector3(8.9, 0.45, -5.2), Color("#b0563a"))
	_static_box(Vector3(-3.6, 0.45, -5.3), Vector3(0.7, 0.9, 0.7))
	_static_box(Vector3(8.9, 0.45, -5.2), Vector3(0.7, 0.9, 0.7))
	# Bancos baixos no passeio sul (não tapam a câmara).
	for bx in [-8.0, 22.0]:
		_box(self, Vector3(1.9, 0.12, 0.45), Vector3(bx, 0.45, 4.6), Color("#8a5a33"))
		_box(self, Vector3(1.9, 0.4, 0.1), Vector3(bx, 0.75, 4.82), Color("#8a5a33"))
		_static_box(Vector3(bx, 0.25, 4.6), Vector3(1.9, 0.5, 0.5))
	# Banca de mercado baixa (sudeste) com toldo colorido.
	var stall := Node3D.new()
	stall.position = Vector3(16.5, 0, 4.9)
	add_child(stall)
	_box(stall, Vector3(2.6, 0.1, 1.1), Vector3(0, 0.95, 0), Color("#9a6a3d"))
	for px in [-1.15, 1.15]:
		for pz in [-0.45, 0.45]:
			_cylinder(stall, 0.045, 2.3, Vector3(px, 1.15, pz), Color("#37424a"))
	var canopy := _box(stall, Vector3(3.0, 0.07, 1.6), Vector3(0, 2.35, 0), Color("#c8402e"))
	canopy.rotation.z = 0.06
	_box(stall, Vector3(0.5, 0.35, 0.5), Vector3(-0.7, 1.18, 0.1), Color("#e8b13c"))
	_box(stall, Vector3(0.5, 0.35, 0.5), Vector3(0.1, 1.18, -0.1), Color("#4c7a34"))
	_box(stall, Vector3(0.45, 0.3, 0.45), Vector3(0.8, 1.15, 0.15), Color("#3f6ea5"))
	_static_box(Vector3(16.5, 0.5, 4.9), Vector3(2.6, 1.0, 1.1))
	# Muretinha sul com interrupções nas passadeiras.
	for seg in [[-34.0, -15.0], [-11.0, 4.5], [9.5, 44.0]]:
		var x0: float = seg[0]
		var x1: float = seg[1]
		var len := x1 - x0
		_box(self, Vector3(len, 0.55, 0.18), Vector3((x0 + x1) * 0.5, 0.27, 5.95), Color("#b8ab90"))
		_static_box(Vector3((x0 + x1) * 0.5, 0.27, 5.95), Vector3(len, 0.55, 0.18))


# ---------------------------------------------------------------- prédios
func _build_buildings() -> void:
	var palette := [
		Color("#d9c8a3"), Color("#cbb489"), Color("#e3d7bd"), Color("#b98d5f"),
		Color("#a8b8b0"), Color("#d8a08a"), Color("#bfc5c9"), Color("#e0b48f"),
	]
	var glass := Color("#33566b")
	var glass_lit := Color("#7fa3b5")
	var x := -27.0
	while x < 47.0:
		var w := _rng.randf_range(5.0, 9.0)
		var h := _rng.randf_range(3.6, 9.0)
		var d := _rng.randf_range(3.6, 5.0)
		var cx := x + w * 0.5
		var cz := -9.4
		var color: Color = palette[_rng.randi() % palette.size()]
		_box(self, Vector3(w, h, d), Vector3(cx, h * 0.5, cz), color)
		_static_box(Vector3(cx, h * 0.5, cz), Vector3(w, h, d))
		# Laje do telhado + caixa de água em alguns.
		_box(self, Vector3(w + 0.35, 0.25, d + 0.35), Vector3(cx, h + 0.12, cz), Color("#8d8574"))
		if _rng.randf() < 0.45:
			_cylinder(self, 0.55, 0.9, Vector3(cx + _rng.randf_range(-w * 0.3, w * 0.3), h + 0.7, cz), Color("#3a3f44"))
		# Janelas na fachada sul (virada à câmara).
		var front_z := cz + d * 0.5 + 0.04
		var cols := maxi(int(w / 1.7), 1)
		var rows := maxi(int(h / 2.1), 1)
		for c in cols:
			for r in rows:
				var wx := cx - w * 0.5 + (c + 0.5) * (w / cols)
				var wy := 1.7 + r * 2.0
				if wy > h - 0.9:
					continue
				var win_color := glass_lit if _rng.randf() < 0.35 else glass
				_box(self, Vector3(0.85, 1.15, 0.06), Vector3(wx, wy, front_z), win_color, 0.3)
		# Toldo de loja em alguns prédios baixos.
		if h < 5.5 and _rng.randf() < 0.6:
			var awn_color: Color = palette[_rng.randi() % palette.size()]
			var awn := _box(self, Vector3(w * 0.72, 0.07, 1.25), Vector3(cx, 2.75, cz + d * 0.5 + 0.55), awn_color.darkened(0.25))
			awn.rotation.x = 0.32
		x += w + _rng.randf_range(1.0, 2.6)


func _build_skyline() -> void:
	# Silhueta distante ao fundo (norte) para dar profundidade ao horizonte.
	var palette := [Color("#8fa3b5"), Color("#7d8fa3"), Color("#a5b0ac"), Color("#93a7b8")]
	var x := -52.0
	while x < 72.0:
		var w := _rng.randf_range(7.0, 13.0)
		var h := _rng.randf_range(9.0, 20.0)
		var cz := _rng.randf_range(-26.0, -21.0)
		var color: Color = palette[_rng.randi() % palette.size()]
		_box(self, Vector3(w, h, 6), Vector3(x + w * 0.5, h * 0.5, cz), color)
		x += w + _rng.randf_range(1.5, 5.0)


func _build_bounds() -> void:
	var mid_x := (BOUNDS_X_MIN + BOUNDS_X_MAX) * 0.5
	var span_x := BOUNDS_X_MAX - BOUNDS_X_MIN
	var span_z := BOUNDS_Z_MAX - BOUNDS_Z_MIN
	_static_box(Vector3(mid_x, 1.5, BOUNDS_Z_MIN), Vector3(span_x, 3.0, 0.6))
	_static_box(Vector3(mid_x, 1.5, BOUNDS_Z_MAX), Vector3(span_x, 3.0, 0.6))
	_static_box(Vector3(BOUNDS_X_MIN, 1.5, 0), Vector3(0.6, 3.0, span_z))
	_static_box(Vector3(BOUNDS_X_MAX, 1.5, 0), Vector3(0.6, 3.0, span_z))
