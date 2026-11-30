extends GutTest
## Pedidos después de probar: arquero en el mano a mano, pase directo con A,
## saque protegido, el que saca mira a su arco, IA que se ofrece y que defiende.

const SCENE := preload("res://scenes/match.tscn")

var scene: Node3D
var field: FieldPlay
var ball: Ball
var p1: Player


func _setup(fill: FieldPlay.FillMode) -> void:
	Balance.reload_all()
	scene = SCENE.instantiate()
	add_child_autofree(scene)
	field = scene.get_node("FieldPlay")
	ball = scene.get_node("Ball")
	await wait_physics_frames(2)
	field.fill_mode = fill
	field.spawn_players()
	p1 = field.players[0]


func after_each() -> void:
	for key: Key in [KEY_SPACE, KEY_D, KEY_W, KEY_A, KEY_S, KEY_J, KEY_L]:
		_key(key, false)
	Engine.time_scale = 1.0


func _key(key: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.keycode = key
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _free_play() -> void:
	field.kickoff_pending = false
	field.kickoff_lock_left = 0.0


func test_keeper_does_not_dive_at_a_dribble_and_comes_out() -> void:
	await _setup(FieldPlay.FillMode.DUMMIES)
	_free_play()
	for i in range(1, field.players.size()):
		field.players[i].position = Vector3(-12.0, 0.0, 8.0)
	var keeper: Goalkeeper = field.keepers[1]
	p1.reset_to(Vector2(5.0, 0.0))
	ball.reset_to_center()
	ball.state.position = Vector2(5.8, 0.0)
	await wait_physics_frames(3)
	_key(KEY_D, true)
	var max_out: float = 0.0
	for i in 60:
		await wait_physics_frames(1)
		assert_ne(keeper.state, Goalkeeper.State.DIVING, "no se tira a una pelota que alguien lleva")
		max_out = maxf(max_out, 15.0 - keeper.position.x)
	_key(KEY_D, false)
	assert_gt(max_out, keeper.stats.line_distance + 0.3, "salió a achicar")
	var limit: float = Balance.goalkeeper_common.area_length + keeper.stats.area_extra_out
	assert_lte(max_out, limit + 0.01, "sin salir más de lo que puede")


func test_a_with_neutral_stick_passes_to_mate() -> void:
	await _setup(FieldPlay.FillMode.DUMMIES)
	_free_play()
	var p3: Player = field.players[2]
	for i in [1, 3]:
		field.players[i].position = Vector3(12.0, 0.0, 8.0)
	p1.reset_to(Vector2(0.0, 0.0))
	p1.facing = Vector2.LEFT # mirando para el otro lado
	p3.reset_to(Vector2(6.0, 4.0))
	ball.reset_to_center()
	ball.state.position = Vector2(-0.7, 0.0)
	await wait_physics_frames(5)
	_key(KEY_J, true)
	await wait_physics_frames(2)
	_key(KEY_J, false)
	await wait_physics_frames(2)
	var to_mate: Vector2 = (p3.ground_position() - ball.state.position).normalized()
	assert_gt(ball.state.velocity.normalized().dot(to_mate), 0.95, "A sin stick: directo al compañero")


func test_kickoff_rivals_stay_out_until_taken_and_kicker_faces_own_goal() -> void:
	await _setup(FieldPlay.FillMode.DUMMIES)
	field.reset_for_kickoff(1)
	await wait_physics_frames(2)
	var kicker: Player = field.players[1]
	assert_almost_eq(kicker.facing.x, 1.0, 0.01, "el que saca (equipo 1) mira a su arco (derecha)")
	# P1 (rival) quiere meterse al círculo; pasa más de 1 s.
	_key(KEY_D, true)
	await wait_seconds(1.6)
	_key(KEY_D, false)
	assert_true(field.kickoff_pending, "todavía no sacó")
	assert_gte(p1.ground_position().length(), Balance.field.center_circle_radius, "no entró al círculo")
	assert_lte(p1.position.x, 0.0, "ni pasó la mitad")


func test_ai_mate_spreads_out_when_i_dribble() -> void:
	await _setup(FieldPlay.FillMode.AI)
	_free_play()
	var p3: Player = field.players[2]
	for i in [1, 3]:
		field.players[i].set_physics_process(false)
		field.players[i].position = Vector3(12.0, 0.0, 8.0 - i)
	p1.reset_to(Vector2(-6.0, 0.0))
	p3.reset_to(Vector2(-4.0, 1.0))
	ball.reset_to_center()
	ball.state.position = Vector2(-5.3, 0.0)
	_key(KEY_D, true)
	var min_gap: float = INF
	for i in 60:
		await wait_physics_frames(1)
		if i > 30:
			min_gap = minf(min_gap, p3.ground_position().distance_to(p1.ground_position()))
	_key(KEY_D, false)
	assert_gt(min_gap, 2.5, "no me viene a presionar")
	assert_gt(p3.position.x, p1.position.x, "se ofrece adelante")


func test_ai_mate_defends_near_our_goal() -> void:
	await _setup(FieldPlay.FillMode.AI)
	_free_play()
	var p2: Player = field.players[1] # rival IA
	var p3: Player = field.players[2] # compañero IA
	var p4: Player = field.players[3]
	p4.set_physics_process(false)
	p4.position = Vector3(10.0, 0.0, 8.0)
	p2.set_physics_process(false) # el rival se queda quieto con la pelota cerca de nuestro arco
	p2.reset_to(Vector2(-8.0, 2.0))
	p2.facing = Vector2.LEFT
	ball.reset_to_center()
	ball.state.position = Vector2(-8.66, 2.0)
	p1.position = Vector3(5.0, 0.0, -8.0) # yo lejos
	p3.reset_to(Vector2(-2.0, -3.0))
	await wait_seconds(1.5)
	var did_something: bool = p3.is_sliding() or p3.state == Player.State.STUCK \
		or p3.ground_position().distance_to(p2.ground_position()) < 2.5
	assert_true(did_something, "fue a presionar o barrer al rival cerca de nuestro arco")


func test_ai_mate_attacks_the_box_on_a_cross() -> void:
	await _setup(FieldPlay.FillMode.AI)
	_free_play()
	var p3: Player = field.players[2]
	var p2: Player = field.players[1]
	var p4: Player = field.players[3]
	for p: Player in [p2, p4]:
		p.set_physics_process(false)
	# Un rival marca el primer palo; el otro, lejos.
	p2.position = Vector3(12.6, 0.0, 1.4)
	p4.position = Vector3(-10.0, 0.0, -7.0)
	p1.reset_to(Vector2(11.5, 6.5))
	p1.set_physics_process(false)
	p1.facing = Vector2.RIGHT
	ball.reset_to_center()
	ball.state.position = Vector2(12.3, 6.5)
	p3.reset_to(Vector2(4.0, 2.0))
	# Que Pipo no salga a buscar la pelota (acá está suelta porque P1 está congelado).
	field.keepers[1].stats = field.keepers[1].stats.duplicate()
	field.keepers[1].stats.loose_ball_distance = 0.0
	await wait_seconds(2.0)
	var g: Vector2 = p3.ground_position()
	assert_gt(g.x, 8.0, "se metió al área")
	assert_lt(g.y, 0.5, "fue al segundo palo o al punto penal, no al primero (marcado)")
	assert_gt(g.distance_to(p1.ground_position()), 4.0, "no se me vino encima")


func test_keeper_smothers_attacker_who_gets_too_close() -> void:
	await _setup(FieldPlay.FillMode.DUMMIES)
	_free_play()
	for i in range(1, field.players.size()):
		field.players[i].position = Vector3(-12.0, 0.0, 8.0)
	var keeper: Goalkeeper = field.keepers[1]
	p1.reset_to(Vector2(8.0, 0.5))
	ball.reset_to_center()
	ball.state.position = Vector2(8.8, 0.5)
	await wait_physics_frames(3)
	_key(KEY_D, true)
	var smothered: bool = false
	for i in 120:
		await wait_physics_frames(1)
		if ball.is_held():
			smothered = true
			break
	_key(KEY_D, false)
	assert_true(smothered, "se le tiró a los pies y se la sacó")
	assert_eq(MatchState.rules.score, [0, 0])
