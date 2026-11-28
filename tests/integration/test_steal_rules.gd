extends GutTest
## Las reglas de robo de PERSONAJES.md, jugadas en la escena de verdad.
## P1 (teclado) contra P2 (cápsula quieta, equipo rival).

const SCENE := preload("res://scenes/match.tscn")

var scene: Node3D
var field: FieldPlay
var ball: Ball
var p1: Player
var p2: Player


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
	p1 = field.players[0]
	p2 = field.players[1]
	for i in range(2, field.players.size()):
		field.players[i].position = Vector3(-12.0 + i, 0.0, 7.0)


func after_each() -> void:
	for key: Key in [KEY_D, KEY_A, KEY_J, KEY_L]:
		_key(key, false)
	Engine.time_scale = 1.0


func _key(key: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.keycode = key
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _tap(key: Key) -> void:
	_key(key, true)
	await wait_physics_frames(2)
	_key(key, false)


## Deja a P2 quieto en `pos`, mirando a `facing`, con la pelota al pie.
func _give_ball_to_p2(pos: Vector2, facing: Vector2) -> void:
	p2.position = Vector3(pos.x, 0.0, pos.y)
	p2.facing = facing
	ball.reset_to_center()
	ball.state.position = pos + facing * 0.66
	await wait_physics_frames(10)


func test_dummy_controls_ball() -> void:
	await _give_ball_to_p2(Vector2(2.0, 0.0), Vector2.LEFT)
	assert_eq(field.controller, p2)


func test_touching_carried_ball_does_not_steal() -> void:
	# P2 la tiene mirando hacia P1; P1 se mete y la toca: igual la sigue teniendo P2.
	await _give_ball_to_p2(Vector2(2.0, 0.0), Vector2.LEFT)
	p1.position = Vector3(-1.0, 0.0, 0.0)
	_key(KEY_D, true)
	await wait_seconds(0.4)
	_key(KEY_D, false)
	assert_eq(field.controller, p2, "el que la lleva tiene mucho control")


func test_touch_steal_can_be_turned_on() -> void:
	Balance.player_base.touch_steals_carried_ball = true
	await _give_ball_to_p2(Vector2(2.0, 0.0), Vector2.LEFT)
	p1.position = Vector3(-1.0, 0.0, 0.0)
	_key(KEY_D, true)
	await wait_seconds(0.4)
	_key(KEY_D, false)
	assert_eq(field.controller, p1)


func test_loose_ball_goes_to_first_touch() -> void:
	ball.state.position = Vector2(0.0, 0.0)
	p1.position = Vector3(-1.5, 0.0, 0.0)
	_key(KEY_D, true)
	await wait_seconds(0.3)
	_key(KEY_D, false)
	assert_eq(field.controller, p1)


func test_body_bump_only_staggers() -> void:
	# P2 la tiene mirando para el otro lado; P1 lo choca por la espalda.
	await _give_ball_to_p2(Vector2(2.0, 0.0), Vector2.RIGHT)
	p1.position = Vector3(0.0, 0.0, 0.0)
	var staggered := false
	_key(KEY_D, true)
	for i in 30:
		await wait_physics_frames(1)
		staggered = staggered or p2.is_staggered()
	_key(KEY_D, false)
	assert_true(staggered, "se tambaleó")
	assert_eq(field.controller, p2, "pero la sigue teniendo")


func test_tackle_ball_first_carries_ball() -> void:
	# Barrida de frente: toca la pelota, se la lleva puesta y nadie se cae.
	await _give_ball_to_p2(Vector2(2.0, 0.0), Vector2.LEFT)
	p1.position = Vector3(-0.5, 0.0, 0.0)
	p1.facing = Vector2.RIGHT
	await _tap(KEY_L)
	await wait_physics_frames(8)
	assert_eq(field.tackle_carrier, p1, "se la lleva puesta")
	assert_null(field.controller, "mientras tanto no es de nadie")
	assert_lt(ball.state.position.distance_to(p1.ground_position()), 1.0, "va pegada al pie")
	assert_false(p2.is_down(), "nadie se cae")
	await wait_seconds(Balance.player_base.tackle_duration)
	assert_null(field.tackle_carrier, "la soltó")
	assert_eq(p1.state, Player.State.STUCK, "todavía se está levantando")
	await wait_seconds(Balance.player_base.tackle_recovery + 0.05)
	assert_eq(p1.state, Player.State.NORMAL, "se levantó")


func test_tackle_player_first_knocks_down() -> void:
	watch_signals(Events)
	await _give_ball_to_p2(Vector2(2.0, 0.0), Vector2.RIGHT)
	p1.position = Vector3(-0.5, 0.0, 0.0)
	p1.facing = Vector2.RIGHT
	await _tap(KEY_L)
	await wait_physics_frames(6)
	assert_true(p2.is_down(), "lo volteó")
	assert_eq(p1.state, Player.State.STUCK, "el que barrió no se levanta al toque")
	assert_ne(field.controller, p2, "la pelota quedó suelta")
	assert_signal_emitted(Events, "player_tackled")
	await wait_seconds(Balance.player_base.knockdown_time + 0.1)
	assert_false(p2.is_down(), "se levantó solo")


func test_missed_tackle_gets_stuck() -> void:
	p1.position = Vector3(-6.0, 0.0, 5.0)
	p1.facing = Vector2.LEFT
	await _tap(KEY_L)
	await wait_seconds(Balance.player_base.tackle_duration + 0.05)
	assert_eq(p1.state, Player.State.STUCK, "erró y quedó clavado")


func test_push_moves_rival() -> void:
	ball.state.position = Vector2(10.0, 6.0)
	p2.position = Vector3(1.0, 0.0, 0.0)
	p1.position = Vector3(0.0, 0.0, 0.0)
	p1.facing = Vector2.RIGHT
	await _tap(KEY_J)
	await wait_seconds(0.4)
	assert_gt(p2.position.x, 1.4, "lo corrió")
	assert_false(p2.is_down(), "pero no lo volteó")


func test_kicking_a_rivals_ball_is_not_allowed() -> void:
	# P2 la lleva; P1 se pega y aprieta pase y tiro: no se la puede patear.
	await _give_ball_to_p2(Vector2(2.0, 0.0), Vector2.LEFT)
	p1.reset_to(Vector2(0.4, 0.0))
	p1.facing = Vector2.RIGHT
	for key: Key in [KEY_J, KEY_SPACE]:
		await _tap(key)
		await wait_physics_frames(4)
	assert_eq(field.controller, p2, "la sigue teniendo P2")
	assert_ne(ball.last_kick_player, p1, "P1 no la pateó")


func test_b_next_to_rival_with_ball_is_a_tackle() -> void:
	await _give_ball_to_p2(Vector2(2.0, 0.0), Vector2.LEFT)
	p1.reset_to(Vector2(0.3, 0.0))
	p1.facing = Vector2.RIGHT
	await _tap(KEY_L)
	await wait_physics_frames(2)
	assert_true(p1.is_sliding() or p1.state == Player.State.STUCK, "barrió, no pateó")
