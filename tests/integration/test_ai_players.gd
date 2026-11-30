extends GutTest
## La IA de campo juega de verdad en la escena: va a buscar la pelota, patea y pasa.

const SCENE := preload("res://scenes/match.tscn")

var scene: Node3D
var field: FieldPlay
var ball: Ball


func before_each() -> void:
	Balance.reload_all()
	scene = SCENE.instantiate()
	add_child_autofree(scene)
	field = scene.get_node("FieldPlay")
	ball = scene.get_node("Ball")
	await wait_physics_frames(2)
	field.fill_mode = FieldPlay.FillMode.AI
	field.spawn_players()
	field.kickoff_pending = false
	field.kickoff_lock_left = 0.0
	# El humano (P1) afuera, así juegan solo las IA.
	field.players[0].position = Vector3(-13.0, 0.0, 8.0)


func after_each() -> void:
	Engine.time_scale = 1.0


func test_test_scene_fills_with_ai() -> void:
	var ai: Array = field.players.filter(func(p: Player) -> bool: return p.is_ai())
	assert_eq(ai.size(), 3, "P2, P3 y P4 son IA")


func test_ai_with_ball_near_goal_shoots() -> void:
	watch_signals(Events)
	var p3: Player = field.players[2]
	for p: Player in field.players:
		if p != p3:
			p.position = Vector3(-13.0, 0.0, -8.0 + p.player_index)
	# Que Pipo no salga a cortarle (acá se prueba que la IA patea).
	var pipo: Goalkeeper = field.keepers[1]
	pipo.stats = pipo.stats.duplicate()
	pipo.stats.rush_trigger_distance = 0.0
	pipo.stats.loose_ball_distance = 0.0
	p3.reset_to(Vector2(7.0, 1.0))
	ball.reset_to_center()
	ball.state.position = Vector2(7.7, 1.0)
	await wait_seconds(1.5)
	assert_signal_emitted(Events, "ball_kicked", "la IA pateó")
	assert_eq(ball.last_player, p3, "fue P3 (aunque después la haya tocado el arquero)")


func test_ai_chases_loose_ball() -> void:
	ball.reset_to_center()
	ball.state.position = Vector2(4.0, 2.0)
	var ai_touched: bool = false
	for i in 150:
		await wait_physics_frames(1)
		var toucher: Player = ball.last_player as Player
		if toucher != null and toucher.is_ai():
			ai_touched = true
			break
	assert_true(ai_touched, "alguna IA fue a buscarla y la tocó")


func test_ai_kicker_takes_kickoff_backward() -> void:
	field.reset_for_kickoff(1)
	field.players[0].position = Vector3(-13.0, 0.0, 8.0)
	watch_signals(Events)
	await wait_seconds(2.5)
	assert_false(field.kickoff_pending, "la IA sacó")
	assert_signal_emitted(Events, "ball_kicked")


func test_ai_does_not_crowd_own_keeper() -> void:
	# P3 (IA, equipo 0) cerca de su arco; su arquero agarra la pelota.
	var p3: Player = field.players[2]
	p3.reset_to(Vector2(-11.0, 2.0))
	var keeper: Goalkeeper = field.keepers[0]
	ball.reset_to_center()
	ball.hold(keeper)
	keeper.state = Goalkeeper.State.HOLDING
	keeper.set("_state_left", 5.0) # Que la retenga un rato largo.
	await wait_seconds(0.8)
	assert_gt(p3.ground_position().distance_to(keeper.ground_position()), 3.5, "se abrió, no lo fue a buscar")


func test_ai_comes_to_receive_a_pass() -> void:
	var p1: Player = field.players[0]
	var p3: Player = field.players[2]
	for p: Player in field.players:
		if p != p1 and p != p3:
			p.position = Vector3(12.0, 0.0, -8.0)
	p1.reset_to(Vector2(-8.0, 0.0))
	p3.reset_to(Vector2(2.0, 0.0))
	ball.reset_to_center()
	ball.state.position = Vector2(-5.3, 0.0)
	ball.kick(Vector2(6.0, 0.0), 0.0, p1)
	ball.chain_team = 0
	var start_dist: float = p3.ground_position().distance_to(ball.state.position)
	await wait_seconds(0.6)
	assert_lt(p3.position.x, 2.0, "fue hacia la pelota, no para atrás")
	assert_lt(p3.ground_position().distance_to(ball.state.position), start_dist - 2.0)


func test_ai_offers_in_open_space() -> void:
	var p1: Player = field.players[0]
	var p3: Player = field.players[2]
	var p2: Player = field.players[1]
	p1.reset_to(Vector2(-4.0, 0.0))
	ball.reset_to_center()
	ball.state.position = Vector2(-3.3, 0.0)
	await wait_physics_frames(4)
	assert_eq(field.controller, p1)
	# Un rival parado justo adelante y arriba: la IA no se tiene que esconder atrás de él.
	p2.set_physics_process(false)
	p2.position = Vector3(1.0, 0.0, -3.0)
	p3.reset_to(Vector2(-8.0, -4.0))
	await wait_seconds(1.5)
	assert_gt((p3.position.x - p1.position.x), 1.0, "se ofrece adelante")
	assert_gt(p3.ground_position().distance_to(p2.ground_position()), 2.0, "lejos del rival")
