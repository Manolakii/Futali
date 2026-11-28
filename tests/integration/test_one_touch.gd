extends GutTest
## Pase de primera: P3 (compañero, cápsula quieta) le pasa a P1 (teclado).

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
	for key: Key in [KEY_SPACE, KEY_D]:
		_key(key, false)
	Engine.time_scale = 1.0


func _key(key: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.keycode = key
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


## P3 le pasa a P1: la pelota sale desde cerca de P3 hacia P1.
func _pass_from_p3_to_p1() -> void:
	p1.reset_to(Vector2(0.0, 0.0))
	p3.reset_to(Vector2(-6.0, 0.0))
	ball.state.position = Vector2(-5.2, 0.0)
	ball.kick(Vector2(14.0, 0.0), 0.0, p3)
	ball.chain_team = 0


func test_one_timer_is_stronger_and_flagged() -> void:
	watch_signals(Events)
	_pass_from_p3_to_p1()
	_key(KEY_SPACE, true)
	await wait_seconds(0.45)
	_key(KEY_SPACE, false)
	await wait_physics_frames(3)
	assert_signal_emitted(Events, "one_touch_kick")
	assert_true(ball.one_timer)
	assert_eq(ball.pass_chain, 1)
	assert_gt(ball.speed(), Balance.player_base.shot_speed * 1.05, "salió más fuerte que un tiro normal")


func test_controlled_too_long_is_normal() -> void:
	watch_signals(Events)
	_pass_from_p3_to_p1()
	await wait_seconds(1.2)
	assert_eq(field.controller, p1, "la controló")
	_key(KEY_SPACE, true)
	await wait_physics_frames(2)
	_key(KEY_SPACE, false)
	await wait_physics_frames(3)
	assert_signal_not_emitted(Events, "one_touch_kick")
	assert_false(ball.one_timer)


func test_rival_touch_breaks_chain() -> void:
	_pass_from_p3_to_p1()
	ball.pass_chain = 2
	var p2: Player = field.players[1]
	p2.reset_to(Vector2(-3.0, 0.0))
	await wait_seconds(0.4)
	assert_eq(field.controller, p2, "la cortó el rival")
	assert_eq(ball.pass_chain, 0)
	assert_eq(ball.chain_team, -1)
