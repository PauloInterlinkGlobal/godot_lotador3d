extends CanvasLayer
## Controlos on-screen para telemóvel: joystick + CHAMAR + CORRER.

signal chamar_pressed
signal correr_changed(is_running: bool)

@export var show_on_desktop: bool = true  # true para testar no PC
@export var hide_when_keyboard: bool = false

@onready var joystick: Control = $Root/Joystick
@onready var btn_chamar: Button = $Root/Buttons/BtnChamar
@onready var btn_correr: Button = $Root/Buttons/BtnCorrer

var is_running: bool = false

func _ready() -> void:
	layer = 100
	# Em desktop, mostra se show_on_desktop; em mobile sempre
	var is_mobile := OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	visible = is_mobile or show_on_desktop

	if btn_chamar:
		btn_chamar.pressed.connect(_on_chamar_pressed)
		btn_chamar.button_down.connect(_on_chamar_down)
	if btn_correr:
		btn_correr.button_down.connect(_on_correr_down)
		btn_correr.button_up.connect(_on_correr_up)

func _on_chamar_pressed() -> void:
	chamar_pressed.emit()

func _on_chamar_down() -> void:
	Input.action_press("chamar")
	# Liberta no próximo frame para simular "just pressed"
	await get_tree().process_frame
	Input.action_release("chamar")

func _on_correr_down() -> void:
	is_running = true
	correr_changed.emit(true)
	Input.action_press("correr")

func _on_correr_up() -> void:
	is_running = false
	correr_changed.emit(false)
	Input.action_release("correr")

func get_joystick_direction() -> Vector2:
	if joystick and joystick.has_method("get_direction"):
		return joystick.get_direction()
	return Vector2.ZERO
