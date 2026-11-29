extends GutTest
## Todo exagerado: gol en cámara lenta con la cámara encima, grito según el gol y relator.

const SCENE := preload("res://scenes/match.tscn")

var scene: Node3D
var field: FieldPlay
var ball: Ball
var fx: FeelFx
var camera: CameraRig
var commentator: Commentator
var said: Array[String] = []


func before_each() -> void:
	Balance.reload_all()
	said.clear()
	scene = SCENE.instantiate()
	add_child_autofree(scene)
	field = scene.get_node("FieldPlay")
	ball = scene.get_node("Ball")
	fx = scene.get_node("FeelFx")
	camera = scene.get_node("Camera")
	commentator = scene.get_node("Commentator")
	commentator.spoke.connect(func(t: String) -> void: said.append(t))
	await wait_physics_frames(2)
	field.fill_mode = FieldPlay.FillMode.DUMMIES
	field.spawn_players()
	field.kickoff_pending = false
	for i in field.players.size():
		field.players[i].position = Vector3(-6.0 + i * 3.0, 0.0, 8.0)


func after_each() -> void:
	Engine.time_scale = 1.0


func _score_in_right_goal() -> void:
	for k: Goalkeeper in field.keepers:
		k.set_physics_process(false)
		k.position = Vector3(k.side * 20.0, 0.0, 0.0)
	ball.state.position = Vector2(13.0, 0.0)
	ball.state.velocity = Vector2(25.0, 0.0)
	for i in 60:
		await wait_physics_frames(1)
		if MatchState.is_celebrating():
			return


func test_goal_goes_slow_motion_with_camera_on_goal() -> void:
	await _score_in_right_goal()
	await wait_physics_frames(2)
	assert_true(fx.is_epic(), "cámara lenta en el gol")
	assert_almost_eq(Engine.time_scale, Balance.feel.goal_slowmo_scale, 0.001)
	assert_true(camera.focus_active, "la cámara se va al arco")
	assert_almost_eq(camera.focus_zoom, Balance.feel.goal_camera_zoom, 0.001)
	# Y después vuelve a la normalidad (se espera en tiempo real).
	var start: int = Time.get_ticks_msec()
	while fx.is_epic() and Time.get_ticks_msec() - start < 4000:
		await wait_physics_frames(1)
	assert_false(fx.is_epic())
	await wait_physics_frames(2)
	assert_eq(Engine.time_scale, 1.0)
	assert_false(camera.focus_active)


func test_goal_slowmo_can_be_turned_off() -> void:
	Balance.feel.goal_slowmo_time = 0.0
	await _score_in_right_goal()
	await wait_physics_frames(2)
	assert_false(fx.is_epic())


func test_commentator_calls_the_goal() -> void:
	await _score_in_right_goal()
	await wait_physics_frames(2)
	assert_false(said.is_empty(), "el relator gritó el gol")


func test_chilena_goal_is_top_hype() -> void:
	Events.ball_kicked.emit(&"aerial", 0.0, Vector3(10.0, 1.5, 0.0))
	Events.aerial_strike.emit(&"chilena", Vector3(10.0, 1.5, 0.0))
	ball.state.position = Vector2(15.5, 0.0)
	assert_eq(commentator.goal_hype(), 3)


func test_plain_close_goal_is_low_hype() -> void:
	Events.ball_kicked.emit(PlayerInput.SHOT, 0.3, Vector3(11.0, 0.0, 0.0))
	ball.state.position = Vector2(15.5, 0.0)
	assert_eq(commentator.goal_hype(), 0)


func test_commentator_respects_cooldown_but_goals_interrupt() -> void:
	commentator._last_spoke_msec = -100000
	assert_true(commentator.say(&"tackle", 1, {"name": "X"}))
	assert_false(commentator.say(&"dodge", 1, {"name": "X"}), "espera el cooldown")
	assert_true(commentator.say(&"goal", 3, {"name": "X", "keeper": "Pipo"}), "un gol pisa")


func test_last_seconds_warning() -> void:
	said.clear()
	MatchState.rules.time_left = Balance.commentary.last_seconds - 0.5
	commentator._last_spoke_msec = -100000
	await wait_seconds(0.15)
	assert_eq(said.size(), 1, "avisó una vez")
	await wait_seconds(0.15)
	assert_eq(said.size(), 1, "no repite")
