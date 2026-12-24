extends Control
## Joystick virtual para ecrã tátil (estilo mobile do Lotador).

signal direction_changed(direction: Vector2)

@export var knob_radius: float = 36.0
@export var max_distance: float = 55.0
@export var deadzone: float = 0.12
@export var action_left: StringName = &"move_left"
@export var action_right: StringName = &"move_right"
@export var action_up: StringName = &"move_up"
@export var action_down: StringName = &"move_down"

var _touch_index: int = -1
var _direction: Vector2 = Vector2.ZERO
var _center: Vector2 = Vector2.ZERO

@onready var base: Panel = $Base
@onready var knob: Panel = $Knob

func _ready() -> void:
	_center = size * 0.5
	if knob:
		knob.position = _center - Vector2(knob_radius, knob_radius)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Garante que recebe input mesmo em desktop (para testes)
	set_process_input(true)

func get_direction() -> Vector2:
	return _direction

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag:
		_handle_drag(event)
	elif event is InputEventMouseButton:
		_handle_mouse_button(event)
	elif event is InputEventMouseMotion and _touch_index == 0:
		_update_knob(event.position)

func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.pressed and _touch_index == -1:
		_touch_index = event.index
		_update_knob(event.position)
	elif not event.pressed and event.index == _touch_index:
		_release()

func _handle_drag(event: InputEventScreenDrag) -> void:
	if event.index == _touch_index:
		_update_knob(event.position)

func _handle_mouse_button(event: InputEventMouseButton) -> void:
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed and _touch_index == -1:
		_touch_index = 0
		_update_knob(event.position)
	elif not event.pressed and _touch_index == 0:
		_release()

func _update_knob(local_pos: Vector2) -> void:
	var offset := local_pos - _center
	if offset.length() > max_distance:
		offset = offset.normalized() * max_distance
	if knob:
		knob.position = _center + offset - Vector2(knob_radius, knob_radius)
	var dir := offset / max_distance
	if dir.length() < deadzone:
		dir = Vector2.ZERO
	else:
		# Remapeia deadzone para 0..1
		dir = dir.normalized() * ((dir.length() - deadzone) / (1.0 - deadzone))
	_set_direction(dir)

func _release() -> void:
	_touch_index = -1
	if knob:
		knob.position = _center - Vector2(knob_radius, knob_radius)
	_set_direction(Vector2.ZERO)

func _set_direction(dir: Vector2) -> void:
	_direction = dir
	direction_changed.emit(dir)
	# Injeta nos InputMap actions (compatível com Input.get_vector)
	_set_action(action_left, maxf(-dir.x, 0.0))
	_set_action(action_right, maxf(dir.x, 0.0))
	_set_action(action_up, maxf(-dir.y, 0.0))
	_set_action(action_down, maxf(dir.y, 0.0))

func _set_action(action: StringName, strength: float) -> void:
	if strength > 0.01:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_center = size * 0.5
		if _touch_index == -1 and knob:
			knob.position = _center - Vector2(knob_radius, knob_radius)
