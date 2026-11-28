extends GutTest
## Fase 4: el lobby (unirse por dispositivo, equipo, personaje, listos, duración)
## y el partido armado desde ahí (pausa, joystick desconectado, volver al menú).

const LOBBY_SCENE := preload("res://scenes/lobby.tscn")
const MATCH_SCENE := preload("res://scenes/match.tscn")


func before_each() -> void:
	Balance.reload_all()
	PlayerManager.lobby = LobbyLogic.new()
	PlayerManager.lobby.character_count = Balance.characters.size()
	PlayerManager.match_option = PlayerManager.DEFAULT_MATCH_OPTION
	PlayerManager.fill_with_ai = false


func after_each() -> void:
	PlayerManager.fill_with_ai = true
	PlayerManager.roster_active = false
	PlayerManager.lobby = LobbyLogic.new()
	get_tree().paused = false
	Engine.time_scale = 1.0


func _joy(device: int, button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventJoypadButton.new()
		ev.device = device
		ev.button_index = button
		ev.pressed = pressed
		Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _stick(device: int, axis: JoyAxis, value: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.device = device
	ev.axis = axis
	ev.axis_value = value
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _key(key: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		ev.keycode = key
		ev.pressed = pressed
		Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _make_lobby() -> Lobby:
	var lobby: Lobby = LOBBY_SCENE.instantiate()
	lobby.change_scene_on_start = false
	add_child_autofree(lobby)
	await wait_frames(2)
	return lobby


func test_join_by_device() -> void:
	await _make_lobby()
	_joy(0, JOY_BUTTON_A)
	_key(KEY_SPACE)
	_joy(1, JOY_BUTTON_START)
	var entries := PlayerManager.lobby.entries
	assert_eq(entries.size(), 3)
	assert_eq(entries[0].device, 0, "P1 es el primer joystick que apretó")
	assert_eq(entries[1].device, LobbyLogic.KEYBOARD)
	assert_eq(entries[2].device, 1)


func test_choose_team_and_character_with_stick() -> void:
	await _make_lobby()
	_joy(2, JOY_BUTTON_A)
	_stick(2, JOY_AXIS_LEFT_X, 1.0)
	_stick(2, JOY_AXIS_LEFT_X, 0.0)
	_stick(2, JOY_AXIS_LEFT_Y, 1.0)
	_stick(2, JOY_AXIS_LEFT_Y, 1.0)
	var e := PlayerManager.lobby.find(2)
	assert_eq(e.team, 1, "se fue a la derecha")
	assert_eq(e.character, 1, "bajó un personaje (mantener no repite)")


func test_start_when_all_ready() -> void:
	var lobby := await _make_lobby()
	watch_signals(lobby)
	_joy(0, JOY_BUTTON_A)
	_key(KEY_J)
	_joy(0, JOY_BUTTON_A)
	assert_false(PlayerManager.lobby.can_start(), "falta el del teclado")
	_key(KEY_J)
	assert_true(PlayerManager.lobby.can_start())
	_key(KEY_D)
	assert_eq(PlayerManager.match_option, PlayerManager.DEFAULT_MATCH_OPTION + 1, "cambió la duración")
	_joy(0, JOY_BUTTON_A)
	assert_signal_emitted(lobby, "start_requested")
	assert_true(PlayerManager.roster_active)


func test_back_unreadies_then_leaves() -> void:
	await _make_lobby()
	_joy(0, JOY_BUTTON_A)
	_joy(0, JOY_BUTTON_A)
	_joy(0, JOY_BUTTON_B)
	assert_false(PlayerManager.lobby.find(0).ready)
	_joy(0, JOY_BUTTON_B)
	assert_null(PlayerManager.lobby.find(0), "se fue")


func _start_roster_match() -> Node3D:
	var lobby := PlayerManager.lobby
	lobby.join(0)
	lobby.join(LobbyLogic.KEYBOARD)
	lobby.join(1)
	lobby.set_team(1, 0)
	lobby.cycle_character(LobbyLogic.KEYBOARD, 2)
	PlayerManager.match_option = 3 # el primero a 3 goles
	PlayerManager.roster_active = true
	var scene: Node3D = MATCH_SCENE.instantiate()
	add_child_autofree(scene)
	await wait_physics_frames(3)
	return scene


func test_match_uses_roster() -> void:
	var scene := await _start_roster_match()
	var field: FieldPlay = scene.get_node("FieldPlay")
	assert_eq(field.players.size(), 3, "sin cápsulas quietas")
	var p2: Player = field.players[1]
	assert_true(p2.input.use_keyboard)
	assert_eq(p2.team, 1)
	assert_eq(p2.character, 2)
	assert_eq(field.players[2].team, 0, "P3 se pasó al equipo 0")
	assert_eq(MatchState.rules.goal_target, 3, "se juega a 3 goles")
	# Cada equipo arranca en su mitad.
	for p: Player in field.players:
		if p.team == 0:
			assert_lte(p.position.x, 0.0)
		else:
			assert_gte(p.position.x, 0.0)


func test_disconnect_pauses_and_resume() -> void:
	var scene := await _start_roster_match()
	var flow: MatchFlow = scene.get_node("MatchFlow")
	Input.joy_connection_changed.emit(1, false)
	await wait_frames(2)
	assert_true(flow.is_paused())
	assert_true(get_tree().paused, "el juego se frenó")
	var clock: float = MatchState.rules.time_left
	Input.joy_connection_changed.emit(1, true)
	await wait_frames(2)
	assert_true(flow.is_paused(), "volvió, pero espera que alguien apriete")
	_joy(0, JOY_BUTTON_A)
	await wait_frames(2)
	assert_false(flow.is_paused())
	assert_false(get_tree().paused)
	assert_eq(MatchState.rules.time_left, clock)


func test_pause_with_start() -> void:
	var scene := await _start_roster_match()
	var flow: MatchFlow = scene.get_node("MatchFlow")
	_joy(0, JOY_BUTTON_START)
	await wait_frames(2)
	assert_true(flow.is_paused())
	_key(KEY_ESCAPE)
	await wait_frames(2)
	assert_false(flow.is_paused())


func test_ai_fills_empty_slots() -> void:
	PlayerManager.fill_with_ai = true
	var scene := await _start_roster_match()
	var field: FieldPlay = scene.get_node("FieldPlay")
	assert_eq(field.players.size(), 4, "3 humanos + 1 IA")
	var ai: Array = field.players.filter(func(p: Player) -> bool: return p.is_ai())
	assert_eq(ai.size(), 1)
	assert_eq((ai[0] as Player).team, 1, "completa el equipo que tenía uno solo")


func test_lobby_y_toggles_ai() -> void:
	await _make_lobby()
	_joy(0, JOY_BUTTON_A)
	var before: bool = PlayerManager.fill_with_ai
	_joy(0, JOY_BUTTON_Y)
	assert_ne(PlayerManager.fill_with_ai, before, "Y la cambia")
	_joy(0, JOY_BUTTON_Y)
	assert_eq(PlayerManager.fill_with_ai, before, "otra Y la vuelve")
