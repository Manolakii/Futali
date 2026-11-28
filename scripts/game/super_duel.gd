class_name SuperDuel
extends Node
## El minijuego del arquero contra el súper tiro. Si el equipo que defiende tiene
## humanos, cualquiera de ellos aprieta A (Espacio / J) con el cursor en lo verde:
## un solo intento. Si acierta, el arquero lo tapa. Si no hay humanos, lo decide
## la suerte del arquero IA. Corre en tiempo real (el juego va en cámara lenta).

@export var field_play: FieldPlay
@export var ball: Ball

var active: bool = false
var defending_team: int = -1
var sweet: float = 0.5

var _start_usec: int = 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	Events.super_shot_fired.connect(_on_super_shot_fired)


func cursor() -> float:
	var elapsed: float = float(Time.get_ticks_usec() - _start_usec) / 1_000_000.0
	return SuperShotLogic.cursor(elapsed, Balance.super_shot.duel_period)


## Los humanos del equipo que defiende.
func defenders() -> Array[Player]:
	var out: Array[Player] = []
	if field_play == null:
		return out
	for p: Player in field_play.players:
		if p.team == defending_team and not p.is_ai() and not p.is_dummy:
			out.append(p)
	return out


func _on_super_shot_fired(team: int, _position: Vector3) -> void:
	defending_team = 1 - team
	if defenders().is_empty():
		# Sin humanos: el arquero IA lo tapa a veces.
		var saved: bool = _rng.randf() < Balance.super_shot.ai_keeper_save_chance
		ball.super_save_ready = saved
		Events.super_duel_result.emit(saved)
		return
	var ss: SuperShotSettings = Balance.super_shot
	sweet = _rng.randf_range(ss.sweet_min, ss.sweet_max)
	_start_usec = Time.get_ticks_usec()
	active = true
	Events.super_duel_started.emit(defending_team)


## Lo resuelve con la posición actual del cursor (lo usa el botón, y las pruebas).
func resolve() -> void:
	if not active:
		return
	active = false
	var saved: bool = absf(cursor() - sweet) <= Balance.super_shot.duel_half_width
	ball.super_save_ready = saved
	Events.super_duel_result.emit(saved)


func _process(_delta: float) -> void:
	if active and (ball == null or not ball.super_shot):
		# El tiro ya se definió (gol, afuera o lo tocó alguien) y nadie apretó.
		active = false
		Events.super_duel_result.emit(false)


func _input(event: InputEvent) -> void:
	if not active or not _is_defender_press(event):
		return
	resolve()
	get_viewport().set_input_as_handled()


## A en el joystick de un defensor humano, o Espacio / J si el defensor usa teclado.
func _is_defender_press(event: InputEvent) -> bool:
	for p: Player in defenders():
		if event is InputEventJoypadButton:
			var jb := event as InputEventJoypadButton
			if jb.pressed and jb.device == p.input.joy_device and jb.button_index == JOY_BUTTON_A:
				return true
		elif event is InputEventKey and p.input.use_keyboard:
			var k := event as InputEventKey
			if k.pressed and not k.echo and k.physical_keycode in [KEY_SPACE, KEY_J]:
				return true
	return false
