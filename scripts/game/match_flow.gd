class_name MatchFlow
extends Node
## El partido de punta a punta: saque inicial sorteado, goles, festejo salteable,
## saque del medio, gol de oro, resultado y revancha.
## Las reglas (marcador, reloj) viven en MatchState / MatchRules.

@export var ball: Ball
@export var field_play: FieldPlay
## Si está apagado, el partido no arranca solo (para pruebas).
@export var auto_start: bool = true

var _result_shown_at_usec: int = 0
var _showing_result: bool = false


func _ready() -> void:
	Events.goal_scored.connect(_on_goal_scored)
	Events.goal_celebration_finished.connect(_on_celebration_finished)
	Events.match_finished.connect(_on_match_finished)
	if auto_start:
		start_match.call_deferred()


func _exit_tree() -> void:
	MatchState.stop()


## Arranca un partido nuevo (o la revancha), con saque sorteado.
func start_match() -> void:
	_showing_result = false
	var first: int = randi() % 2
	MatchState.start(first)
	field_play.reset_for_kickoff(first)


func is_showing_result() -> bool:
	return _showing_result


func _on_goal_scored(goal_side: int) -> void:
	if not MatchState.is_playing():
		return
	# Gol en el arco derecho (+x) = gol del equipo 0, que ataca para ese lado.
	var team: int = 0 if goal_side > 0 else 1
	MatchState.register_goal(team, ball.last_player)


func _on_celebration_finished(kickoff_team: int) -> void:
	field_play.reset_for_kickoff(kickoff_team)


func _on_match_finished(_winner: int) -> void:
	_showing_result = true
	_result_shown_at_usec = Time.get_ticks_usec()


func _input(event: InputEvent) -> void:
	if not _is_button_press(event):
		return
	if MatchState.is_celebrating():
		# Cualquier botón saltea el festejo.
		MatchState.skip_celebration()
	elif _showing_result:
		var waited: float = float(Time.get_ticks_usec() - _result_shown_at_usec) / 1_000_000.0
		if waited >= Balance.match_settings.result_input_delay and _is_confirm(event):
			start_match()


func _is_button_press(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		return (event as InputEventJoypadButton).pressed
	if event is InputEventKey:
		var key := event as InputEventKey
		# F1, F2 y R son de la escena de prueba: no cuentan.
		return key.pressed and not key.echo and not (key.physical_keycode in [KEY_F1, KEY_F2, KEY_R])
	return false


## Revancha: A / Start en joystick, Espacio / Enter / J en teclado.
func _is_confirm(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		var b: JoyButton = (event as InputEventJoypadButton).button_index
		return b == JOY_BUTTON_A or b == JOY_BUTTON_START
	if event is InputEventKey:
		var k: Key = (event as InputEventKey).physical_keycode
		return k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_J]
	return false
