class_name PlayerInput
extends RefCounted
## Lee los controles de UN jugador: teclado y/o un joystick (por número de dispositivo).
## Se lee el estado de cada dispositivo directo, así dos joysticks nunca se mezclan.
## Mapeo de GDD.md, sección 8.

const PASS := &"pass"
const SHOT := &"shot"
const LOB := &"lob"
const TACKLE := &"tackle"
const ABILITY := &"ability"
## Modificador: mantenido + Tiro = tiro colocado.
const PLACE_MOD := &"place_mod"
## Usar el objeto (LT en joystick: es un gatillo, no un botón).
const ITEM := &"item"
## Amague: stick derecho de golpe para un lado (en joystick), U en teclado.
const DODGE := &"dodge"

const KEYBOARD_BUTTONS: Dictionary[StringName, Key] = {
	PASS: KEY_J,
	SHOT: KEY_SPACE,
	LOB: KEY_K,
	TACKLE: KEY_L,
	ABILITY: KEY_E,
	PLACE_MOD: KEY_I,
	ITEM: KEY_Q,
	DODGE: KEY_U,
}
const JOY_BUTTONS: Dictionary[StringName, JoyButton] = {
	PASS: JOY_BUTTON_A,
	SHOT: JOY_BUTTON_X,
	LOB: JOY_BUTTON_Y,
	TACKLE: JOY_BUTTON_B,
	ABILITY: JOY_BUTTON_LEFT_SHOULDER,
	PLACE_MOD: JOY_BUTTON_RIGHT_SHOULDER,
}

var use_keyboard: bool = false
## Número de joystick (-1 = ninguno).
var joy_device: int = -1

var move: Vector2 = Vector2.ZERO
var sprint: bool = false
## true si lo último que se usó fue el teclado (la ayuda al apuntar es más fuerte).
var last_used_keyboard: bool = false
## Para dónde amagar (el stick derecho, o lo que elige la IA). ZERO = el jugador decide.
var dodge_dir: Vector2 = Vector2.ZERO
## Cuánto hay que mover el stick derecho para amagar.
var dodge_threshold: float = 0.7

## Si es true, no lee dispositivos: el stick y los botones los pone la IA.
var virtual: bool = false
var _virtual_held: Dictionary[StringName, bool] = {}
var _held: Dictionary[StringName, bool] = {}
var _was_held: Dictionary[StringName, bool] = {}


## Para la IA: aprieta o suelta un botón virtual.
func set_virtual(action: StringName, held: bool) -> void:
	_virtual_held[action] = held


func poll(deadzone: float) -> void:
	if virtual:
		for action: StringName in KEYBOARD_BUTTONS:
			_was_held[action] = _held.get(action, false)
			_held[action] = _virtual_held.get(action, false)
		return
	var kb_move := Vector2.ZERO
	if use_keyboard:
		kb_move.x = _key(KEY_D) - _key(KEY_A)
		kb_move.y = _key(KEY_S) - _key(KEY_W)
		kb_move = kb_move.limit_length(1.0)

	var joy_move := Vector2.ZERO
	if joy_device >= 0:
		var raw := Vector2(Input.get_joy_axis(joy_device, JOY_AXIS_LEFT_X), Input.get_joy_axis(joy_device, JOY_AXIS_LEFT_Y))
		var mag: float = raw.length()
		if mag > deadzone:
			joy_move = raw / mag * clampf(inverse_lerp(deadzone, 1.0, mag), 0.0, 1.0)

	if kb_move != Vector2.ZERO:
		move = kb_move
		last_used_keyboard = true
	elif joy_move != Vector2.ZERO:
		move = joy_move
		last_used_keyboard = false
	else:
		move = Vector2.ZERO

	dodge_dir = Vector2.ZERO
	if joy_device >= 0:
		var rs := Vector2(Input.get_joy_axis(joy_device, JOY_AXIS_RIGHT_X), Input.get_joy_axis(joy_device, JOY_AXIS_RIGHT_Y))
		if rs.length() > dodge_threshold:
			dodge_dir = rs.normalized()

	sprint = (use_keyboard and Input.is_physical_key_pressed(KEY_SHIFT)) \
		or (joy_device >= 0 and Input.get_joy_axis(joy_device, JOY_AXIS_TRIGGER_RIGHT) > 0.5)

	for action: StringName in KEYBOARD_BUTTONS:
		var kb: bool = use_keyboard and Input.is_physical_key_pressed(KEYBOARD_BUTTONS[action])
		var joy: bool = false
		if joy_device >= 0:
			if action == ITEM:
				joy = Input.get_joy_axis(joy_device, JOY_AXIS_TRIGGER_LEFT) > 0.5
			elif action == DODGE:
				joy = dodge_dir != Vector2.ZERO
			else:
				joy = Input.is_joy_button_pressed(joy_device, JOY_BUTTONS[action])
		if kb:
			last_used_keyboard = true
		elif joy:
			last_used_keyboard = false
		_was_held[action] = _held.get(action, false)
		_held[action] = kb or joy


## Toma como "ya apretados" los botones que están apretados ahora (para que el
## botón con el que se sale de la pausa no dispare un pase).
func absorb(deadzone: float) -> void:
	poll(deadzone)
	for action: StringName in _held:
		_was_held[action] = _held[action]


func is_held(action: StringName) -> bool:
	return _held.get(action, false)


func is_pressed(action: StringName) -> bool:
	return _held.get(action, false) and not _was_held.get(action, false)


func is_released(action: StringName) -> bool:
	return not _held.get(action, false) and _was_held.get(action, false)


func _key(key: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(key) else 0.0
