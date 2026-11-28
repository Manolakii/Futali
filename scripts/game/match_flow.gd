class_name MatchFlow
extends Node
## El partido de punta a punta: saque inicial sorteado, goles, festejo salteable,
## saque del medio, gol de oro, resultado y revancha. También la pausa (Start / Esc)
## y qué pasa si se desconecta un joystick (pausa y avisa).
## Las reglas (marcador, reloj) viven en MatchState / MatchRules.

## Avisa al HUD qué mostrar en la pausa ("" = sacar el cartel).
signal pause_changed(message: String)
## En la práctica se cambió el rival.
signal practice_changed(label: String)

const LOBBY_SCENE := "res://scenes/lobby.tscn"

@export var ball: Ball
@export var field_play: FieldPlay
## Si está apagado, el partido no arranca solo (para pruebas).
@export var auto_start: bool = true

var _result_shown_at_usec: int = 0
var _showing_result: bool = false
var _paused: bool = false
## Jugadores cuyo joystick se desconectó y todavía no volvió.
var _disconnected: Array[int] = []


func _ready() -> void:
	# Tiene que seguir andando en la pausa, para poder salir de ella.
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	Events.goal_scored.connect(_on_goal_scored)
	Events.goal_celebration_finished.connect(_on_celebration_finished)
	Events.match_finished.connect(_on_match_finished)
	if auto_start:
		start_match.call_deferred()


func _exit_tree() -> void:
	MatchState.stop()
	get_tree().paused = false


func is_paused() -> bool:
	return _paused


## Pausa o sigue. Al seguir, los botones que estaban apretados no cuentan.
func set_paused(value: bool, message: String = "") -> void:
	_paused = value
	get_tree().paused = value
	if not value:
		for p: Player in field_play.players:
			p.input.absorb(Balance.player_base.stick_deadzone)
	pause_changed.emit(message if value else "")


## Vuelve al lobby (los que estaban siguen unidos, pero tienen que marcar "listo" de nuevo).
func back_to_lobby() -> void:
	for e: LobbyLogic.Entry in PlayerManager.lobby.entries:
		e.ready = false
	get_tree().paused = false
	# Diferido: que se termine de procesar el botón antes de borrar esta escena
	# (si no, el código sigue usando una escena que ya no existe y se cuelga).
	get_tree().change_scene_to_file.call_deferred(LOBBY_SCENE)


## Arranca un partido nuevo (o la revancha), con saque sorteado.
func start_match() -> void:
	_showing_result = false
	var first: int = randi() % 2
	MatchState.start(first)
	if PlayerManager.practice_mode() != &"":
		field_play.reset_for_practice()
	else:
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
	if PlayerManager.practice_mode() != &"":
		field_play.reset_for_practice()
	else:
		field_play.reset_for_kickoff(kickoff_team)


## Práctica: cambiar el rival (nada / quieto / presiona) en cualquier momento.
func cycle_practice(step: int) -> void:
	PlayerManager.cycle_practice(step)
	field_play.spawn_players()
	field_play.reset_for_practice()
	practice_changed.emit(PlayerManager.current_option()["label"])


func _on_match_finished(_winner: int) -> void:
	_showing_result = true
	_result_shown_at_usec = Time.get_ticks_usec()


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	var entry := PlayerManager.entry_for_joy(device)
	if entry == null:
		return
	if not connected:
		if not _disconnected.has(entry.player_index):
			_disconnected.append(entry.player_index)
	else:
		_disconnected.erase(entry.player_index)
	if _disconnected.is_empty():
		set_paused(true, "¡Volvió el joystick!\nApretá A / Start para seguir.")
	else:
		var names: PackedStringArray = []
		for i: int in _disconnected:
			names.append("P%d" % (i + 1))
		set_paused(true, "Se desconectó el joystick de %s.\nEnchufalo de nuevo, o apretá A / Start para seguir sin él." % ", ".join(names))


func _input(event: InputEvent) -> void:
	# Práctica: cambiar el rival (antes del filtro, porque F2 no cuenta como "botón").
	if PlayerManager.practice_mode() != &"" and not _paused and not _showing_result:
		var step: int = _practice_step(event)
		if step != 0:
			get_viewport().set_input_as_handled()
			cycle_practice(step)
			return
	if not _is_button_press(event):
		return
	if _paused:
		if _is_confirm(event) or _is_pause_button(event):
			_disconnected.clear()
			set_paused(false)
		elif _is_back(event) and PlayerManager.roster_active:
			back_to_lobby()
		get_viewport().set_input_as_handled()
		return
	if _is_pause_button(event) and not _showing_result:
		set_paused(true, "Pausa\nA / Start: seguir   ·   B: volver al menú")
		get_viewport().set_input_as_handled()
		return
	if MatchState.is_celebrating():
		# Cualquier botón saltea el festejo.
		MatchState.skip_celebration()
	elif _showing_result:
		var waited: float = float(Time.get_ticks_usec() - _result_shown_at_usec) / 1_000_000.0
		if waited >= Balance.match_settings.result_input_delay:
			if _is_confirm(event):
				start_match()
			elif _is_back(event) and PlayerManager.roster_active:
				back_to_lobby()


func _is_button_press(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		return (event as InputEventJoypadButton).pressed
	if event is InputEventKey:
		var key := event as InputEventKey
		# F1, F2 y R son de la escena de prueba: no cuentan.
		return key.pressed and not key.echo and not (key.physical_keycode in [KEY_F1, KEY_F2, KEY_R])
	return false


## Práctica: cruz arriba/abajo o F2 cambian el rival.
func _practice_step(event: InputEvent) -> int:
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_DPAD_UP: return -1
			JOY_BUTTON_DPAD_DOWN: return 1
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.physical_keycode == KEY_F2:
			return 1
	return 0


## Start / Esc: pausa.
func _is_pause_button(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		return (event as InputEventJoypadButton).button_index == JOY_BUTTON_START
	if event is InputEventKey:
		return (event as InputEventKey).physical_keycode == KEY_ESCAPE
	return false


## B / Backspace: volver.
func _is_back(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		return (event as InputEventJoypadButton).button_index == JOY_BUTTON_B
	if event is InputEventKey:
		return (event as InputEventKey).physical_keycode in [KEY_BACKSPACE, KEY_L]
	return false


## Revancha / seguir: A / Start en joystick, Espacio / Enter / J en teclado.
func _is_confirm(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		var b: JoyButton = (event as InputEventJoypadButton).button_index
		return b == JOY_BUTTON_A or b == JOY_BUTTON_START
	if event is InputEventKey:
		var k: Key = (event as InputEventKey).physical_keycode
		return k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_J]
	return false
