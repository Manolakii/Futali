extends GutTest
## Prueba de humo de la escena: aprieta teclas de verdad y mira que la cápsula
## conduzca, patee y que el gol vuelva la pelota al medio.

const SCENE := preload("res://scenes/match.tscn")

var scene: Node3D
var field: FieldPlay
var player: Player
var ball: Ball


func before_each() -> void:
	Balance.reload_all()
	scene = SCENE.instantiate()
	add_child_autofree(scene)
	field = scene.get_node("FieldPlay")
	ball = scene.get_node("Ball")
	await wait_physics_frames(2)
	field.fill_mode = FieldPlay.FillMode.DUMMIES
	field.spawn_players()
	# Sin candado de saque ni arqueros: acá se prueban otras cosas.
	field.kickoff_lock_left = 0.0
	field.kickoff_pending = false
	for k: Goalkeeper in field.keepers:
		k.set_physics_process(false)
		k.position = Vector3(k.side * 20.0, 0.0, 0.0)
	ball.reset_to_center()
	player = field.players[0]
	# Las cápsulas quietas lejos, para que no molesten.
	for i in range(1, field.players.size()):
		field.players[i].position = Vector3(-12.0 + i, 0.0, 7.0)
	player.position = Vector3(-3.0, 0.0, 0.0)


func after_each() -> void:
	for key: Key in [KEY_D, KEY_SPACE, KEY_K, KEY_I]:
		_key(key, false)
	Engine.time_scale = 1.0


func _key(key: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.keycode = key
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func test_keyboard_is_p1_without_joysticks() -> void:
	assert_true(player.input.use_keyboard)
	assert_false(player.is_dummy)


func test_dribble_carries_ball() -> void:
	_key(KEY_D, true)
	await wait_seconds(1.2)
	_key(KEY_D, false)
	assert_gt(ball.state.position.x, 3.0, "la pelota avanzó con el jugador")
	assert_lt(ball.state.position.distance_to(player.ground_position()), 1.6, "sigue pegada al pie")
	assert_eq(field.controller, player)


func test_shot_is_fast() -> void:
	_key(KEY_D, true)
	await wait_seconds(0.6)
	_key(KEY_SPACE, true)
	await wait_physics_frames(2)
	_key(KEY_SPACE, false)
	await wait_physics_frames(3)
	_key(KEY_D, false)
	assert_gt(ball.speed(), 18.0, "el tiro salió fuerte")


func test_lob_goes_up() -> void:
	_key(KEY_D, true)
	await wait_seconds(0.5)
	_key(KEY_K, true)
	await wait_physics_frames(3)
	_key(KEY_K, false)
	_key(KEY_D, false)
	await wait_physics_frames(6)
	assert_gt(ball.state.height, 0.5, "el globo se levantó")


func test_goal_scores_and_kicks_off() -> void:
	watch_signals(Events)
	ball.state.position = Vector2(12.0, 0.0)
	ball.state.velocity = Vector2(25.0, 0.0)
	ball.last_player = player
	await wait_seconds(0.5)
	assert_signal_emitted(Events, "goal_scored")
	assert_eq(MatchState.rules.score, [1, 0], "gol del equipo 0 (ataca a la derecha)")
	await wait_seconds(Balance.match_settings.celebration_time + 0.3)
	assert_almost_eq(ball.state.position.length(), 0.0, 0.01, "la pelota volvió al medio")
	assert_eq(field.kickoff_team, 1, "saca el que recibió el gol")


func test_debug_panel_lists_numbers() -> void:
	var panel := scene.get_node("DebugPanel")
	var content: VBoxContainer = panel.get("_content")
	assert_gt(content.get_child_count(), 60, "hay una fila por cada número de data/")


func test_no_charge_without_ball() -> void:
	player.position = Vector3(-10.0, 0.0, 5.0)
	_key(KEY_SPACE, true)
	await wait_seconds(0.5)
	assert_false(player.is_charging(), "sin pelota no carga")
	_key(KEY_SPACE, false)


func test_charge_starts_when_reaching_ball() -> void:
	_key(KEY_SPACE, true)
	await wait_physics_frames(5)
	assert_false(player.is_charging())
	_key(KEY_D, true)
	await wait_seconds(0.6)
	assert_true(player.is_charging(), "cargando con la pelota al pie")
	_key(KEY_D, false)
	_key(KEY_SPACE, false)


func test_placed_shot_lifts_softly() -> void:
	_key(KEY_D, true)
	await wait_seconds(0.5)
	_key(KEY_I, true)
	_key(KEY_SPACE, true)
	await wait_physics_frames(3)
	_key(KEY_SPACE, false)
	_key(KEY_I, false)
	_key(KEY_D, false)
	await wait_physics_frames(8)
	assert_gt(ball.state.height, 0.3, "el colocado se levanta")
	assert_lt(ball.speed(), Balance.player_base.shot_speed, "y es más suave que el tiro")


func test_respawn_keeps_clean_names() -> void:
	field.spawn_players()
	field.spawn_players()
	await wait_physics_frames(1)
	assert_eq(field.players[0].name, &"P1")


func test_placed_shot_has_curve() -> void:
	_key(KEY_D, true)
	await wait_seconds(0.5)
	_key(KEY_I, true)
	_key(KEY_SPACE, true)
	await wait_physics_frames(3)
	_key(KEY_SPACE, false)
	_key(KEY_I, false)
	_key(KEY_D, false)
	await wait_physics_frames(2)
	assert_ne(ball.state.spin, 0.0, "el colocado sale con efecto")
	var heading_before: float = ball.state.velocity.angle()
	await wait_physics_frames(15)
	assert_gt(absf(angle_difference(heading_before, ball.state.velocity.angle())), 0.05, "y dobla en el aire")
