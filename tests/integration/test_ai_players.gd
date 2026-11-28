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


func test_ai_goes_for_loose_ball_and_kicks() -> void:
	watch_signals(Events)
	ball.reset_to_center()
	ball.state.position = Vector2(4.0, 2.0)
	await wait_seconds(5.0)
	assert_signal_emitted(Events, "ball_kicked", "alguna IA pateó")
	var params: Array = get_signal_parameters(Events, "ball_kicked")
	assert_not_null(params)


func test_ai_kicker_takes_kickoff_backward() -> void:
	field.reset_for_kickoff(1)
	field.players[0].position = Vector3(-13.0, 0.0, 8.0)
	watch_signals(Events)
	await wait_seconds(2.5)
	assert_false(field.kickoff_pending, "la IA sacó")
	assert_signal_emitted(Events, "ball_kicked")
