extends GutTest
## Fase 5: Champaka (arco izquierdo) y Pipo (arco derecho) con personalidad.

const SCENE := preload("res://scenes/match.tscn")

var scene: Node3D
var field: FieldPlay
var ball: Ball
var champaka: Goalkeeper
var pipo: Goalkeeper


func before_each() -> void:
	Balance.reload_all()
	scene = SCENE.instantiate()
	add_child_autofree(scene)
	field = scene.get_node("FieldPlay")
	ball = scene.get_node("Ball")
	await wait_physics_frames(2)
	field.fill_mode = FieldPlay.FillMode.NONE
	field.spawn_players()
	field.kickoff_pending = false
	field.kickoff_lock_left = 0.0
	champaka = field.keepers[0]
	pipo = field.keepers[1]
	ball.reset_to_center()


func after_each() -> void:
	GameSettings.keeper_blunders = false
	Engine.time_scale = 1.0


## Tira desde `from` hacia `to` a `speed`, rasante.
func _shoot(from: Vector2, to: Vector2, speed: float) -> void:
	ball.release()
	ball.state.position = from
	ball.state.height = 0.0
	ball.state.vertical_speed = 0.0
	ball.state.spin = 0.0
	ball.state.velocity = (to - from).normalized() * speed


func test_each_goal_has_its_keeper() -> void:
	assert_eq(champaka.stats.id, &"champaka")
	assert_eq(pipo.stats.id, &"pipo")
	assert_gt(champaka.stats.dive_reach, pipo.stats.dive_reach, "Champaka estira más")
	assert_gt(pipo.stats.lateral_speed, champaka.stats.lateral_speed, "Pipo es más rápido")
	assert_gt(pipo.stats.rush_max_out, champaka.stats.rush_max_out, "Pipo sale más")


func test_pipo_reacts_later_to_his_blind_side() -> void:
	# Pipo mira hacia -x: su izquierda (el parche) es +z.
	pipo.reset_position()
	_shoot(Vector2(6.0, 0.0), Vector2(15.0, 2.6), 14.0)
	await wait_physics_frames(2)
	assert_eq(pipo.state, Goalkeeper.State.REACTING)
	var blind_time: float = pipo._state_left
	pipo.reset_position()
	ball.reset_to_center()
	await wait_physics_frames(2)
	pipo.reset_position()
	_shoot(Vector2(6.0, 0.0), Vector2(15.0, -2.6), 14.0)
	await wait_physics_frames(2)
	assert_eq(pipo.state, Goalkeeper.State.REACTING)
	assert_gt(blind_time, pipo._state_left + 0.1, "del lado del parche tarda más")


func test_champaka_belly_clears_hard_low_shot() -> void:
	watch_signals(Events)
	champaka.reset_position()
	_shoot(Vector2(-8.0, 0.0), Vector2(-15.0, 0.0), 26.0)
	await wait_physics_frames(30)
	var params: Array = get_signal_parameters(Events, "keeper_saved")
	assert_not_null(params, "atajó")
	assert_eq(params[0], GoalkeeperLogic.Save.CLEAR, "¡Panzazo!")
	assert_eq(MatchState.rules.score, [0, 0])


func test_pipo_has_no_belly_clear() -> void:
	watch_signals(Events)
	pipo.reset_position()
	_shoot(Vector2(8.0, 0.0), Vector2(15.0, 0.0), 26.0)
	await wait_physics_frames(30)
	var params: Array = get_signal_parameters(Events, "keeper_saved")
	assert_not_null(params, "atajó")
	assert_ne(params[0], GoalkeeperLogic.Save.CLEAR)


func test_fatigue_rises_with_shots_and_recovers() -> void:
	for i in 3:
		champaka.reset_position()
		_shoot(Vector2(-6.0, 0.0), Vector2(-15.0, 0.0), 12.0)
		await wait_physics_frames(40)
		ball.reset_to_center()
		await wait_physics_frames(2)
	assert_gt(champaka.fatigue, 40.0, "se cansó")
	var tired: float = champaka.fatigue
	await wait_seconds(1.0)
	assert_lt(champaka.fatigue, tired, "descansa")


func test_tired_keeper_reacts_slower() -> void:
	pipo.reset_position()
	_shoot(Vector2(6.0, 0.0), Vector2(15.0, -2.0), 14.0)
	await wait_physics_frames(2)
	var fresh: float = pipo._state_left
	ball.reset_to_center()
	await wait_physics_frames(2)
	pipo.reset_position()
	pipo.fatigue = 100.0
	_shoot(Vector2(6.0, 0.0), Vector2(15.0, -2.0), 14.0)
	await wait_physics_frames(2)
	assert_almost_eq(pipo._state_left - fresh, Balance.goalkeeper_common.fatigue_reaction_max, 0.03, "cansado tarda más")


func test_blunder_at_most_once_per_minute() -> void:
	GameSettings.keeper_blunders = true
	champaka.stats = champaka.stats.duplicate()
	champaka.stats.blunder_chance = 1.0
	watch_signals(Events)
	# Rasante, un poco al costado (para que se tire): se le escapa entre las piernas.
	champaka.reset_position()
	_shoot(Vector2(-7.0, 0.0), Vector2(-15.0, 1.2), 13.0)
	for i in 90:
		await wait_physics_frames(1)
		if MatchState.is_celebrating():
			break
	assert_signal_emit_count(Events, "keeper_blunder", 1)
	# El segundo, enseguida: no puede volver a equivocarse.
	MatchState.rules._celebration_elapsed = 99.0
	MatchState.skip_celebration()
	await wait_physics_frames(3)
	ball.reset_to_center()
	champaka.reset_position()
	_shoot(Vector2(-7.0, 0.0), Vector2(-15.0, 1.2), 13.0)
	await wait_physics_frames(60)
	assert_signal_emit_count(Events, "keeper_blunder", 1, "como mucho uno cada 60 s")


func test_keeper_reacts_with_a_line() -> void:
	champaka.reset_position()
	watch_signals(Events)
	_shoot(Vector2(-6.0, 0.0), Vector2(-15.0, 0.0), 12.0)
	for i in 90:
		await wait_physics_frames(1)
		if champaka.saves > 0:
			break
	assert_eq(champaka.saves, 1, "atajó")
	await wait_physics_frames(2)
	assert_true(champaka._bubble.visible, "festeja con una frase")


func test_pipo_goes_for_loose_ball_champaka_does_not() -> void:
	ball.state.position = Vector2(10.5, 1.0)
	ball.state.velocity = Vector2.ZERO
	await wait_seconds(1.2)
	assert_true(ball.is_held(), "Pipo salió a buscarla")
	ball.reset_to_center()
	await wait_physics_frames(2)
	pipo.reset_position()
	ball.release()
	ball.state.position = Vector2(-10.0, 1.0)
	ball.state.velocity = Vector2.ZERO
	await wait_seconds(1.2)
	assert_false(ball.is_held(), "Champaka no sale de la línea")
