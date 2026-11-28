extends GutTest
## Pase "medio teledirigido", pase por arriba y remates aéreos.
## P1 (teclado) y P3 (compañero, cápsula quieta).

const SCENE := preload("res://scenes/match.tscn")

var scene: Node3D
var field: FieldPlay
var ball: Ball
var p1: Player
var p3: Player


func before_each() -> void:
	Balance.reload_all()
	scene = SCENE.instantiate()
	add_child_autofree(scene)
	field = scene.get_node("FieldPlay")
	ball = scene.get_node("Ball")
	await wait_physics_frames(2)
	field.fill_mode = FieldPlay.FillMode.DUMMIES
	field.spawn_players()
	field.kickoff_lock_left = 0.0
	field.kickoff_pending = false
	for k: Goalkeeper in field.keepers:
		k.set_physics_process(false)
		k.position = Vector3(k.side * 20.0, 0.0, 0.0)
	p1 = field.players[0]
	p3 = field.players[2]
	for p: Player in field.players:
		p.position = Vector3(-12.0, 0.0, 8.0)
	ball.reset_to_center()


func after_each() -> void:
	for key: Key in [KEY_SPACE, KEY_D, KEY_W, KEY_A, KEY_S, KEY_J, KEY_I]:
		_key(key, false)
	Engine.time_scale = 1.0


func _key(key: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.keycode = key
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


## P1 con la pelota al pie en (0,0), mirando a la derecha; P3 arriba a la derecha.
func _setup_pass() -> void:
	p1.reset_to(Vector2(0.0, 0.0))
	p3.reset_to(Vector2(8.0, -5.0))
	ball.state.position = Vector2(0.75, 0.0)
	await wait_physics_frames(5)


func test_pass_goes_to_mate_even_if_aim_is_off() -> void:
	await _setup_pass()
	# Apunta derecho (a la derecha), y el compañero está a ~32° de ahí: el pase lo busca.
	_key(KEY_J, true)
	await wait_physics_frames(2)
	_key(KEY_J, false)
	await wait_physics_frames(2)
	var to_mate: Vector2 = (p3.ground_position() - ball.state.position).normalized()
	assert_gt(ball.state.velocity.normalized().dot(to_mate), 0.97, "va hacia el compañero")
	assert_eq(ball.homing_target, p3, "y dobla un poco hacia él en el aire")
	await wait_seconds(0.7)
	assert_lt(ball.state.position.distance_to(p3.ground_position()), 1.6, "le llegó")


func test_pass_far_from_mate_goes_where_aimed() -> void:
	await _setup_pass()
	_key(KEY_S, true)
	await wait_physics_frames(3)
	_key(KEY_J, true)
	await wait_physics_frames(2)
	_key(KEY_J, false)
	_key(KEY_S, false)
	await wait_physics_frames(2)
	assert_gt(ball.state.velocity.y, 0.0, "fue para abajo, donde apuntó")
	assert_null(ball.homing_target)


func test_lofted_pass_arrives_high_at_mate() -> void:
	await _setup_pass()
	_key(KEY_I, true)
	_key(KEY_J, true)
	await wait_physics_frames(2)
	_key(KEY_J, false)
	_key(KEY_I, false)
	await wait_physics_frames(4)
	assert_gt(ball.state.height, 0.3, "salió por arriba")
	# Esperamos a que llegue cerca de P3 y miramos a qué altura viene.
	var arrived_height: float = -1.0
	for i in 120:
		await wait_physics_frames(1)
		if ball.state.position.distance_to(p3.ground_position()) < 1.2:
			arrived_height = ball.state.height
			break
	assert_between(arrived_height, 0.3, 2.0, "llega a media altura, para rematar")


## La pelota viene por el aire hacia P1 a cierta altura.
func _cross_to_p1(height: float, from_side: float) -> void:
	p1.reset_to(Vector2(8.0, 0.0))
	ball.state.position = Vector2(8.0 - from_side * 4.0, 2.0)
	ball.state.height = height
	# Parábola: sube un poco y llega más o menos a la misma altura.
	ball.state.vertical_speed = 3.4
	ball.state.velocity = (Vector2(8.0, 0.0) - ball.state.position).normalized() * 9.0
	ball.last_kick_player = p3
	ball.chain_team = 0


func test_header() -> void:
	watch_signals(Events)
	_cross_to_p1(1.5, 1.0)
	await wait_physics_frames(10)
	_key(KEY_SPACE, true)
	await wait_physics_frames(2)
	_key(KEY_SPACE, false)
	await wait_seconds(0.4)
	assert_signal_emitted(Events, "aerial_strike")
	assert_eq(get_signal_parameters(Events, "aerial_strike")[0], &"header")
	assert_gt(ball.state.velocity.x, 5.0, "va al arco rival")


func test_volley_and_one_touch() -> void:
	watch_signals(Events)
	_cross_to_p1(0.8, 1.0)
	p1.facing = Vector2.RIGHT
	await wait_physics_frames(10)
	_key(KEY_SPACE, true)
	await wait_physics_frames(2)
	_key(KEY_SPACE, false)
	await wait_seconds(0.4)
	assert_eq(get_signal_parameters(Events, "aerial_strike")[0], &"volley")
	assert_signal_emitted(Events, "one_touch_kick", "el centro de un compañero rematado de aire es de primera")


func test_chilena_with_back_to_goal() -> void:
	watch_signals(Events)
	# Viene desde el arco rival y P1 lo mira de frente (de espaldas al arco).
	_cross_to_p1(0.8, -1.0)
	p1.facing = Vector2.LEFT
	await wait_physics_frames(10)
	_key(KEY_A, true)
	_key(KEY_SPACE, true)
	await wait_physics_frames(2)
	_key(KEY_SPACE, false)
	_key(KEY_A, false)
	await wait_seconds(0.5)
	assert_eq(get_signal_parameters(Events, "aerial_strike")[0], &"chilena")
	assert_eq(MatchState.rules.score[0], 1, "para atrás, al arco... ¡y adentro!")


func test_missed_jump_leaves_player_on_ground() -> void:
	watch_signals(Events)
	p1.reset_to(Vector2(0.0, 0.0))
	ball.state.position = Vector2(2.4, 0.0)
	ball.state.height = 2.2
	ball.state.velocity = Vector2(0.0, 12.0)
	_key(KEY_SPACE, true)
	await wait_physics_frames(2)
	_key(KEY_SPACE, false)
	await wait_seconds(0.5)
	assert_signal_not_emitted(Events, "aerial_strike")
