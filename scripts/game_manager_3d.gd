extends Node3D
## Gestor do jogo 3D — mesma lógica/HUD do game_manager.gd (2D): rondas de
## 180 s, táxis que param, enchem e partem, dinheiro/XP/nível e energia.

const TAXI_SCENE: PackedScene = preload("res://scenes/taxi_3d.tscn")
const PASSENGER_SCENE: PackedScene = preload("res://scenes/passenger_3d.tscn")

const ROUND_SECONDS := 180.0
const MIN_REWARD := 100
const MAX_REWARD := 200
const XP_PER_TAXI := 100

var time_left := ROUND_SECONDS
var money := 0
var taxis_filled := 0
var xp := 0
var level := 1
var round_over := false
var paused := false
var energy := 100.0
var _spawn_index := 0

var hud: CanvasLayer
var money_label: Label
var timer_label: Label
var level_label: Label
var xp_label: Label
var objective_label: Label
var energy_label: Label
var energy_bar: ProgressBar
var status_label: Label
var pause_button: Button
var mute_button: Button
var end_panel: PanelContainer
var end_title: Label
var end_summary: Label

func _ready() -> void:
	_build_hud()
	_connect_existing_taxis()
	_update_hud()
	var player := get_tree().get_first_node_in_group("player")
	if player and player.has_method("set_energy"):
		player.set_energy(energy)

func _process(delta: float) -> void:
	if round_over or paused:
		return
	time_left = maxf(0.0, time_left - delta)
	var player := get_tree().get_first_node_in_group("player")
	if player:
		var player_velocity: Vector3 = player.get("velocity")
		var running := Input.is_action_pressed("correr") and player_velocity.length() > 1.0
		if running:
			energy = maxf(0.0, energy - 24.0 * delta)
		else:
			energy = minf(100.0, energy + 13.0 * delta)
		if energy <= 0.0 and player.has_method("set_sprint_enabled"):
			player.set_sprint_enabled(false)
		elif energy > 15.0 and player.has_method("set_sprint_enabled"):
			player.set_sprint_enabled(true)
		if player.has_method("set_energy"):
			player.set_energy(energy)
	_update_hud()
	if time_left <= 0.0:
		_finish_round()

func _connect_existing_taxis() -> void:
	for taxi in get_tree().get_nodes_in_group("taxi"):
		_connect_taxi(taxi)

func _connect_taxi(taxi: Node) -> void:
	if taxi.has_signal("tutorial_completed") and not taxi.is_connected("tutorial_completed", Callable(self, "_on_taxi_completed")):
		taxi.connect("tutorial_completed", Callable(self, "_on_taxi_completed"))

func _on_taxi_completed() -> void:
	if round_over:
		return
	var reward := randi_range(MIN_REWARD, MAX_REWARD)
	money += reward
	taxis_filled += 1
	xp += XP_PER_TAXI
	while xp >= level * 300:
		xp -= level * 300
		level += 1
	status_label.text = "Táxi lotado! +%d Kz" % reward
	_update_hud()
	if taxis_filled < 20 and time_left > 8.0:
		get_tree().create_timer(1.1).timeout.connect(_spawn_next_taxi)

func _spawn_next_taxi() -> void:
	if round_over or not is_inside_tree():
		return
	_spawn_index += 1
	var taxi := TAXI_SCENE.instantiate() as Node3D
	taxi.name = "taxi_round_%d" % _spawn_index
	# Destino antes de entrar na árvore: o _ready do táxi já cria o rótulo certo.
	taxi.set("destination", ["CACUACO", "CAMAMA", "MUTAMBA", "KILAMBA"][(_spawn_index) % 4])
	add_child(taxi)
	_connect_taxi(taxi)
	var passenger := PASSENGER_SCENE.instantiate() as Node3D
	passenger.name = "Passenger_round_%d" % _spawn_index
	passenger.set("boarding_target_path", NodePath("../%s/BoardingZone" % taxi.name))
	# Mesma posição do spawn 2D (215, 221) convertida: (px-120)/40, (py-340)/40.
	passenger.position = Vector3(2.4, 0, -3.0)
	add_child(passenger)

func _finish_round() -> void:
	round_over = true
	_update_hud()
	end_panel.visible = true
	end_title.text = "TEMPO ESGOTADO!"
	end_summary.text = "Táxis lotados: %d\nDinheiro ganho: %d Kz\nNível alcançado: %d\nXP: %d\n\nDica: chama passageiros perto do táxi e corre apenas quando necessário." % [taxis_filled, money, level, xp]
	get_tree().paused = true

func _toggle_pause() -> void:
	if round_over:
		return
	paused = not paused
	get_tree().paused = paused
	pause_button.text = "▶" if paused else "Ⅱ"

func _toggle_mute() -> void:
	var is_muted: bool = AudioManager.toggle_mute()
	mute_button.text = "🔇" if is_muted else "🔊"

func _restart_round() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _update_hud() -> void:
	if not is_instance_valid(hud):
		return
	money_label.text = "%d Kz" % money
	timer_label.text = "%d:%02d" % [int(time_left) / 60, int(time_left) % 60]
	level_label.text = "NÍVEL %d · %s" % [level, _level_name()]
	xp_label.text = "%d/%d XP" % [xp, level * 300]
	objective_label.text = "OBJETIVOS\nTáxis lotados: %d/2\nGanhar: 300 Kz\nEnergia: manter acima de 15%%" % taxis_filled
	energy_label.text = "ENERGIA  %d%%" % roundi(energy)
	energy_bar.value = energy

func _level_name() -> String:
	if level == 1: return "NOVATO"
	if level == 2: return "APRENDIZ"
	if level == 3: return "RÁPIDO"
	if level == 4: return "PROFISSIONAL"
	return "LENDÁRIO"

func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.name = "GameHUD"
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud)

	var top_left := VBoxContainer.new()
	top_left.position = Vector2(14, 12)
	top_left.add_theme_constant_override("separation", 7)
	hud.add_child(top_left)

	var logo := Label.new()
	logo.text = "🚕 LOTADOR"
	logo.add_theme_font_size_override("font_size", 23)
	logo.add_theme_color_override("font_color", Color("#fff2a6"))
	logo.add_theme_color_override("font_shadow_color", Color("#38200e"))
	logo.add_theme_constant_override("shadow_offset_x", 2)
	logo.add_theme_constant_override("shadow_offset_y", 2)
	top_left.add_child(logo)

	level_label = _make_label("NÍVEL 1 · NOVATO", 13)
	_style_card(level_label, Color("#573b20"), 230, 34)
	top_left.add_child(level_label)
	xp_label = _make_label("0/300 XP", 11)
	_style_card(xp_label, Color("#573b20"), 230, 24)
	top_left.add_child(xp_label)
	energy_label = _make_label("ENERGIA 100%", 12)
	_style_card(energy_label, Color("#573b20"), 230, 28)
	top_left.add_child(energy_label)
	energy_bar = ProgressBar.new()
	energy_bar.custom_minimum_size = Vector2(220, 9)
	energy_bar.max_value = 100
	energy_bar.value = 100
	energy_bar.show_percentage = false
	top_left.add_child(energy_bar)
	objective_label = _make_label("", 12)
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_card(objective_label, Color("#573b20"), 230, 86)
	top_left.add_child(objective_label)

	var top_right := HBoxContainer.new()
	top_right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	top_right.position = Vector2(-320, 12)
	top_right.add_theme_constant_override("separation", 8)
	hud.add_child(top_right)
	var money_panel := _make_label("0 Kz", 16)
	_style_card(money_panel, Color("#573b20"), 95, 42)
	top_right.add_child(money_panel)
	money_label = money_panel
	timer_label = _make_label("3:00", 16)
	_style_card(timer_label, Color("#573b20"), 90, 42)
	top_right.add_child(timer_label)
	pause_button = Button.new()
	pause_button.text = "Ⅱ"
	pause_button.custom_minimum_size = Vector2(48, 42)
	pause_button.pressed.connect(_toggle_pause)
	top_right.add_child(pause_button)
	mute_button = Button.new()
	mute_button.text = "🔇" if AudioManager.muted else "🔊"
	mute_button.custom_minimum_size = Vector2(48, 42)
	mute_button.pressed.connect(_toggle_mute)
	top_right.add_child(mute_button)

	status_label = _make_label("Chama passageiros para encher os táxis!", 14)
	status_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	status_label.position = Vector2(-200, 80)
	status_label.custom_minimum_size = Vector2(400, 34)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_color_override("font_color", Color("#fff7d9"))
	status_label.add_theme_color_override("font_shadow_color", Color("#3d2611"))
	status_label.add_theme_constant_override("shadow_offset_x", 2)
	status_label.add_theme_constant_override("shadow_offset_y", 2)
	hud.add_child(status_label)

	end_panel = PanelContainer.new()
	end_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	end_panel.position = Vector2(-190, -155)
	end_panel.custom_minimum_size = Vector2(380, 310)
	end_panel.visible = false
	hud.add_child(end_panel)
	var end_box := VBoxContainer.new()
	end_box.add_theme_constant_override("separation", 12)
	end_panel.add_child(end_box)
	end_title = _make_label("TEMPO ESGOTADO!", 22)
	end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_box.add_child(end_title)
	end_summary = _make_label("", 15)
	end_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	end_box.add_child(end_summary)
	var restart := Button.new()
	restart.text = "JOGAR NOVAMENTE"
	restart.pressed.connect(_restart_round)
	end_box.add_child(restart)

func _make_label(text_value: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#fff3d7"))
	return label

func _style_card(control: Control, color: Color, width: float, height: float) -> void:
	control.custom_minimum_size = Vector2(width, height)
	control.add_theme_stylebox_override("normal", _card_style(color))
	control.add_theme_stylebox_override("panel", _card_style(color))
	if control is Label:
		control.add_theme_constant_override("shadow_offset_x", 0)

func _card_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(12)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	return style
