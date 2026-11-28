extends GutTest
## Amague (esquiva barridas si lo hacés justo) y paredes que aturden.
## P1 (teclado, equipo 0) contra P2 (equipo 1).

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
	field.kickoff_pending = false
	field.kickoff_lock_left = 0.0
	p1 = field.players[0]
	p2 = field.players[1]
	for i in range(2, field.players.size()):
		field.players[i].position = Vector3(-12.0, 0.0, 8.0 - i)
	ball.reset_to_center()
	ball.state.position = Vector2(0.0, -8.0)


func after_each() -> void:
	for key: Key in [KEY_U, KEY_L, KEY_J, KEY_D, KEY_S]:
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


## P2 barre hacia la izquierda, contra P1 que está a 2 m.
func _p2_tackles_p1() -> void:
	p2.input.virtual = true
	p2.input.move = Vector2.LEFT
	p2.facing = Vector2.LEFT
	p2.input.set_virtual(PlayerInput.TACKLE, true)
	await wait_physics_frames(1)
	p2.input.set_virtual(PlayerInput.TACKLE, false)


func test_tackle_without_dodge_knocks_down() -> void:
	p1.reset_to(Vector2(0.0, 0.0))
	p2.reset_to(Vector2(2.0, 0.0))
	await _p2_tackles_p1()
	await wait_physics_frames(15)
	assert_true(p1.is_down(), "sin amagar, te voltea")


func test_dodge_avoids_tackle() -> void:
	watch_signals(Events)
	p1.reset_to(Vector2(0.0, 0.0))
	p2.reset_to(Vector2(2.0, 0.0))
	_key(KEY_U, true)
	await _p2_tackles_p1()
	_key(KEY_U, false)
	await wait_physics_frames(15)
	assert_false(p1.is_down(), "amagó justo: pasó de largo")
	assert_signal_emitted(Events, "tackle_dodged")


func test_dodge_too_early_does_not_help() -> void:
	p1.reset_to(Vector2(0.0, 0.0))
	p2.reset_to(Vector2(2.6, 0.0))
	await _tap(KEY_U)
	await wait_seconds(Balance.player_base.dodge_window + 0.15)
	p1.reset_to(Vector2(0.0, 0.0))
	await _p2_tackles_p1()
	await wait_physics_frames(15)
	assert_true(p1.is_down(), "amagó antes de tiempo: lo voltean igual")


func test_dodge_keeps_the_ball() -> void:
	p1.reset_to(Vector2(0.0, 0.0))
	ball.state.position = Vector2(0.6, 0.0)
	ball.state.velocity = Vector2.ZERO
	await wait_physics_frames(5)
	assert_eq(field.controller, p1, "la tiene P1")
	_key(KEY_S, true)
	await _tap(KEY_U)
	await wait_physics_frames(12)
	_key(KEY_S, false)
	assert_eq(field.controller, p1, "amagó y la sigue teniendo")
	assert_gt(p1.ground_position().y, 1.0, "se corrió para el costado")


func test_push_against_wall_stuns() -> void:
	watch_signals(Events)
	var wall_z: float = Balance.field.width * 0.5
	p2.reset_to(Vector2(0.0, wall_z - 0.45))
	p1.reset_to(Vector2(0.0, wall_z - 1.4))
	p1.facing = Vector2(0.0, 1.0)
	await _tap(KEY_J)
	await wait_physics_frames(20)
	assert_true(p2.is_stunned(), "contra la pared: aturdido")
	assert_signal_emitted(Events, "player_wall_stunned")


func test_push_in_the_open_does_not_stun() -> void:
	p2.reset_to(Vector2(0.0, 1.0))
	p1.reset_to(Vector2(0.0, 0.0))
	p1.facing = Vector2(0.0, 1.0)
	await _tap(KEY_J)
	await wait_physics_frames(20)
	assert_false(p2.is_down(), "en el medio de la cancha, solo lo corre")


func test_wall_stun_loses_the_ball() -> void:
	var wall_z: float = Balance.field.width * 0.5
	p2.reset_to(Vector2(0.0, wall_z - 0.45))
	p2.facing = Vector2(1.0, 0.0)
	ball.state.position = p2.ground_position() + Vector2(0.6, 0.0)
	ball.state.velocity = Vector2.ZERO
	await wait_physics_frames(5)
	assert_eq(field.controller, p2, "la tiene P2")
	p1.reset_to(Vector2(0.0, wall_z - 1.4))
	p1.facing = Vector2(0.0, 1.0)
	await _tap(KEY_J)
	await wait_physics_frames(10)
	assert_true(p2.is_stunned())
	assert_ne(field.controller, p2, "aturdido, perdió la pelota")


func test_ai_dodges_sometimes() -> void:
	Balance.ai.dodge_chance = 1.0
	p2.make_ai()
	p2.reset_to(Vector2(2.0, 0.0))
	p1.reset_to(Vector2(0.0, 0.0))
	p1.facing = Vector2.RIGHT
	await _tap(KEY_L)
	await wait_physics_frames(15)
	assert_false(p2.is_down(), "la IA amagó la barrida")
