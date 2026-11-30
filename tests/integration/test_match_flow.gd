extends GutTest
## El partido completo en la escena: festejo salteable, fin, gol de oro y revancha.
## Y el arquero atajando de verdad.

const SCENE := preload("res://scenes/match.tscn")

var scene: Node3D
var field: FieldPlay
var flow: MatchFlow
var ball: Ball


func before_each() -> void:
	Balance.reload_all()
	scene = SCENE.instantiate()
	add_child_autofree(scene)
	field = scene.get_node("FieldPlay")
	flow = scene.get_node("MatchFlow")
	ball = scene.get_node("Ball")
	await wait_physics_frames(2)
	field.fill_mode = FieldPlay.FillMode.DUMMIES
	field.spawn_players()
	# Que los jugadores no molesten.
	for i in field.players.size():
		field.players[i].position = Vector3(-6.0 + i * 3.0, 0.0, 8.0)


func after_each() -> void:
	Engine.time_scale = 1.0


func _press_any_button() -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = JOY_BUTTON_A
	ev.pressed = true
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	var up := InputEventJoypadButton.new()
	up.button_index = JOY_BUTTON_A
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()


func _score_in_right_goal() -> void:
	for k: Goalkeeper in field.keepers:
		k.set_physics_process(false)
		k.position = Vector3(k.side * 20.0, 0.0, 0.0)
	ball.state.position = Vector2(13.0, 0.0)
	ball.state.velocity = Vector2(25.0, 0.0)
	await wait_seconds(0.3)


func test_match_starts_with_kickoff() -> void:
	assert_true(MatchState.is_playing())
	assert_eq(field.kickoff_team, MatchState.rules.kickoff_team)
	# Mientras se espera el saque, el reloj no corre.
	assert_eq(MatchState.rules.time_left, Balance.match_settings.duration_seconds, "reloj frenado en el saque")
	assert_true(MatchState.rules.clock_held)


func test_clock_runs_after_kickoff_taken() -> void:
	field.kickoff_pending = false
	await wait_physics_frames(10)
	assert_false(MatchState.rules.clock_held)
	assert_lt(MatchState.rules.time_left, Balance.match_settings.duration_seconds, "ahora sí corre")


func test_clock_hold_has_a_limit() -> void:
	field.reset_for_kickoff(0)
	field.kickoff_wait = Balance.match_settings.kickoff_clock_hold_max + 0.1
	await wait_physics_frames(10)
	assert_false(MatchState.rules.clock_held, "el reloj ya corre: no se puede hacer tiempo")
	assert_false(field.kickoff_pending, "el saque quedó libre")
	assert_true(field.kickoff_lock_left <= 0.0, "los rivales ya pueden pasar la mitad")


func test_rival_can_enter_center_after_wait() -> void:
	field.reset_for_kickoff(0)
	field.kickoff_wait = Balance.match_settings.kickoff_clock_hold_max + 0.1
	await wait_physics_frames(3)
	var rival: Player = null
	for p: Player in field.players:
		if p.team == 1:
			rival = p
	rival.position = Vector3(0.5, 0.0, 0.0)
	await wait_physics_frames(3)
	assert_almost_eq(rival.position.x, 0.5, 0.2, "entró al círculo sin que lo saquen")


func test_celebration_can_be_skipped() -> void:
	await _score_in_right_goal()
	assert_true(MatchState.is_celebrating())
	await wait_seconds(Balance.match_settings.celebration_min_time + 0.1)
	_press_any_button()
	await wait_physics_frames(2)
	assert_true(MatchState.is_playing(), "se salteó el festejo")
	assert_almost_eq(ball.state.position.length(), 0.0, 0.01)


func test_time_up_shows_result_and_rematch() -> void:
	await _score_in_right_goal()
	MatchState.skip_celebration()
	MatchState.rules.time_left = 0.05
	await wait_seconds(Balance.match_settings.celebration_min_time + 0.3)
	MatchState.skip_celebration()
	field.kickoff_pending = false # Sacaron: ahora el reloj corre.
	await wait_physics_frames(10)
	assert_true(MatchState.rules.is_finished())
	assert_eq(MatchState.rules.winner, 0)
	assert_true(flow.is_showing_result())
	await wait_seconds(Balance.match_settings.result_input_delay + 0.1)
	_press_any_button()
	await wait_physics_frames(2)
	assert_true(MatchState.is_playing(), "arrancó la revancha")
	assert_eq(MatchState.rules.score, [0, 0])


func test_golden_goal() -> void:
	watch_signals(Events)
	field.kickoff_pending = false
	MatchState.rules.time_left = 0.05
	await wait_physics_frames(5)
	assert_signal_emitted(Events, "golden_goal_started")
	assert_true(MatchState.rules.golden_goal)
	await _score_in_right_goal()
	await wait_seconds(Balance.match_settings.celebration_time + 0.2)
	assert_true(MatchState.rules.is_finished(), "el gol de oro termina el partido")
	assert_eq(MatchState.rules.winner, 0)


func test_keeper_catches_soft_shot() -> void:
	watch_signals(Events)
	ball.state.position = Vector2(6.0, 0.0)
	ball.state.velocity = Vector2(15.0, 0.0)
	await wait_seconds(0.8)
	assert_signal_emitted(Events, "keeper_saved")
	assert_true(ball.is_held(), "la atrapó")
	assert_eq(MatchState.rules.score, [0, 0])
	await wait_seconds(Balance.goalkeeper_common.hold_time + 0.2)
	assert_false(ball.is_held(), "y sacó")


func test_keeper_rebounds_cannon() -> void:
	watch_signals(Events)
	ball.state.position = Vector2(5.0, 0.0)
	ball.state.velocity = Vector2(33.0, 0.0)
	await wait_seconds(0.5)
	assert_signal_emitted(Events, "keeper_saved")
	var params: Array = get_signal_parameters(Events, "keeper_saved")
	assert_eq(params[0], GoalkeeperLogic.Save.REBOUND, "a más de 30 m/s rebota al frente")
	assert_lt(ball.state.velocity.x, 0.0, "rebotó al frente")
	assert_eq(MatchState.rules.score, [0, 0])


func test_keeper_on_the_ground_leaves_the_rebound() -> void:
	# Su debilidad: después de tirarse queda en el piso. El rebote es gol.
	field.kickoff_pending = false
	var keeper: Goalkeeper = field.keepers[1]
	keeper.position = Vector3(13.9, 0.0, 2.0)
	keeper.state = Goalkeeper.State.DOWN
	keeper.set("_state_left", 1.0)
	ball.state.position = Vector2(9.0, -1.0)
	ball.kick((Vector2(15.0, -2.2) - ball.state.position).normalized() * 22.0, 0.0, null)
	await wait_seconds(0.6)
	assert_eq(MatchState.rules.score, [1, 0])


func _key(key: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.keycode = key
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func test_kickoff_shot_goes_backward() -> void:
	# Saca el equipo 0 (P1, teclado): aunque patee al arco, la pelota va para atrás.
	field.reset_for_kickoff(0)
	var p1: Player = field.players[0]
	await wait_physics_frames(2)
	_key(KEY_D, true)
	await wait_physics_frames(8)
	_key(KEY_SPACE, true)
	await wait_physics_frames(2)
	_key(KEY_SPACE, false)
	await wait_physics_frames(4)
	_key(KEY_D, false)
	assert_eq(ball.last_player, p1, "pateó P1")
	assert_lt(ball.state.velocity.x, 0.0, "salió para atrás")
	assert_false(field.kickoff_pending, "el saque ya se hizo")


func test_kicker_cannot_dribble_kickoff() -> void:
	field.reset_for_kickoff(0)
	await wait_physics_frames(2)
	_key(KEY_D, true)
	await wait_seconds(0.5)
	_key(KEY_D, false)
	assert_null(field.controller, "en el saque no se conduce")
