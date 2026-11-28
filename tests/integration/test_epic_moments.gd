extends GutTest
## Jugadas épicas: cámara lenta desde que patea hasta que se define el tiro.

const SCENE := preload("res://scenes/match.tscn")

var scene: Node3D
var field: FieldPlay
var ball: Ball
var fx: FeelFx
var p1: Player


func before_each() -> void:
	Balance.reload_all()
	scene = SCENE.instantiate()
	add_child_autofree(scene)
	field = scene.get_node("FieldPlay")
	ball = scene.get_node("Ball")
	fx = scene.get_node("FeelFx")
	await wait_physics_frames(2)
	field.fill_mode = FieldPlay.FillMode.DUMMIES
	field.spawn_players()
	field.kickoff_pending = false
	field.kickoff_lock_left = 0.0
	p1 = field.players[0]
	for i in range(1, field.players.size()):
		field.players[i].position = Vector3(-12.0, 0.0, 8.0 - i)


func after_each() -> void:
	Engine.time_scale = 1.0


## P1 patea desde (8, 0) con velocidad y carga dadas hacia `target`.
func _kick(target: Vector2, speed: float, power: float, kind: StringName = &"shot") -> void:
	p1.reset_to(Vector2(7.2, 0.0))
	ball.reset_to_center()
	ball.state.position = Vector2(8.0, 0.0)
	ball.kick((target - ball.state.position).normalized() * speed, 0.0, p1)
	Events.ball_kicked.emit(kind, power, ball.get_center())


func test_bomb_on_target_goes_slow_motion_until_decided() -> void:
	watch_signals(Events)
	_kick(Vector2(15.0, 2.6), 31.0, 1.0)
	await wait_frames(4)
	assert_true(fx.is_epic(), "bombazo al arco: jugada épica")
	# Primero el hitstop del bombazo, después la cámara lenta.
	for i in 60:
		if Engine.time_scale != Balance.feel.hitstop_time_scale:
			break
		await wait_frames(1)
	assert_almost_eq(Engine.time_scale, Balance.feel.epic_time_scale, 0.01, "en cámara lenta")
	# Se define (gol o atajada) y vuelve a la normalidad.
	for i in 400:
		await wait_frames(1)
		if not fx.is_epic():
			break
	assert_false(fx.is_epic(), "terminó")
	await wait_frames(3)
	assert_eq(Engine.time_scale, 1.0, "volvió a la velocidad normal")
	assert_signal_emitted(Events, "epic_moment_ended")


func test_weak_shot_is_not_epic() -> void:
	_kick(Vector2(15.0, 1.0), 22.0, 0.2)
	await wait_frames(8)
	assert_false(fx.is_epic())


func test_bomb_wide_is_not_epic() -> void:
	_kick(Vector2(15.0, 7.0), 31.0, 1.0)
	await wait_frames(8)
	assert_false(fx.is_epic(), "va afuera: no es épica")


func test_slow_motion_ends_after_goal() -> void:
	for k: Goalkeeper in field.keepers:
		k.set_physics_process(false)
		k.position = Vector3(k.side * 20.0, 0.0, 0.0)
	_kick(Vector2(15.0, 0.0), 31.0, 1.0)
	await wait_frames(4)
	assert_true(fx.is_epic())
	for i in 400:
		await wait_frames(1)
		if not fx.is_epic():
			break
	assert_eq(MatchState.rules.score, [1, 0], "fue gol")
	assert_false(fx.is_epic(), "y la cámara lenta terminó")
	await wait_frames(3)
	assert_eq(Engine.time_scale, 1.0)


func test_cooldown_between_epics() -> void:
	_kick(Vector2(15.0, 2.6), 31.0, 1.0)
	await wait_frames(4)
	for i in 400:
		await wait_frames(1)
		if not fx.is_epic():
			break
	_kick(Vector2(15.0, -2.6), 31.0, 1.0)
	await wait_frames(4)
	assert_false(fx.is_epic(), "hay un rato entre una y otra")


func test_camera_follows_the_ball_toward_goal() -> void:
	var cam: CameraRig = scene.get_node("Camera")
	_kick(Vector2(15.0, 2.6), 31.0, 1.0)
	await wait_frames(4)
	assert_true(cam.focus_active, "la cámara sigue la jugada")
	var first: Vector3 = cam.focus_point
	assert_gt(first.x, 8.0, "mira entre la pelota y el arco, no al medio de la cancha")
	await wait_frames(25)
	if fx.is_epic():
		assert_gt(cam.focus_point.x, first.x, "y se va corriendo hacia el arco con la pelota")
