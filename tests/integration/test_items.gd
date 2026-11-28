extends GutTest
## Objetos: se ganan al ser volteado yendo abajo (o empatados), y se usan con LT / Q.
## P1 (teclado, equipo 0) contra P2 (cápsula quieta, equipo 1).

const SCENE := preload("res://scenes/match.tscn")

var scene: Node3D
var field: FieldPlay
var ball: Ball
var items: Items
var p1: Player
var p2: Player


func before_each() -> void:
	Balance.reload_all()
	scene = SCENE.instantiate()
	add_child_autofree(scene)
	field = scene.get_node("FieldPlay")
	ball = scene.get_node("Ball")
	items = scene.get_node("Items")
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
	ball.state.position = Vector2(0.0, 8.0)


func after_each() -> void:
	for key: Key in [KEY_Q, KEY_L, KEY_D]:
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


## P1 barre a P2 por la espalda y lo voltea.
func _tackle_p2() -> void:
	p2.reset_to(Vector2(2.0, 0.0))
	p1.reset_to(Vector2(-0.3, 0.0))
	p1.facing = Vector2.RIGHT
	await _tap(KEY_L)
	await wait_physics_frames(8)


func test_victim_gets_item_when_tied() -> void:
	watch_signals(Events)
	await _tackle_p2()
	assert_true(p2.is_down())
	assert_ne(p2.item, &"", "empatados: le tocó un objeto")
	assert_signal_emitted(Events, "item_awarded")


func test_no_item_when_winning() -> void:
	MatchState.rules.score = [0, 2] as Array[int]
	await _tackle_p2()
	assert_true(p2.is_down())
	assert_eq(p2.item, &"", "va ganando: nada")


func test_can_trips_rival() -> void:
	p1.item = ItemLogic.CAN
	p1.reset_to(Vector2(-4.0, 0.0))
	p1.facing = Vector2.RIGHT
	p2.reset_to(Vector2(3.0, 0.0))
	await _tap(KEY_Q)
	assert_eq(p1.item, &"", "lo usó")
	await wait_seconds(0.7)
	assert_true(p2.is_down(), "la lata lo volteó")


func test_scrap_trips_whoever_steps_on_it() -> void:
	p1.item = ItemLogic.SCRAP
	p1.reset_to(Vector2(0.0, 0.0))
	p1.facing = Vector2.RIGHT
	await _tap(KEY_Q)
	assert_eq(items.active_count(ItemLogic.SCRAP), 1, "dejó la trampa atrás")
	# P2 camina por arriba de la trampa (atrás de P1).
	p2.set_physics_process(false)
	for x in range(-30, 0):
		p2.position = Vector3(x * 0.1, 0.0, 0.0)
		await wait_physics_frames(1)
		if p2.is_down():
			break
	assert_true(p2.is_down(), "se tropezó con la chatarra")
	assert_eq(items.active_count(ItemLogic.SCRAP), 0, "la trampa se gastó")


func test_spores_make_rival_dizzy() -> void:
	p1.item = ItemLogic.SPORES
	p1.reset_to(Vector2(0.0, 0.0))
	p1.facing = Vector2.RIGHT
	p2.reset_to(Vector2(Balance.items.spores_throw_distance, 0.0))
	await _tap(KEY_Q)
	await wait_physics_frames(4)
	assert_true(p2.is_dizzy(), "quedó mareado")


func test_ai_uses_can() -> void:
	field.fill_mode = FieldPlay.FillMode.AI
	field.spawn_players()
	field.kickoff_pending = false
	var ai: Player = field.players[1]
	ai.item = ItemLogic.CAN
	ai.reset_to(Vector2(4.0, 0.0))
	field.players[0].reset_to(Vector2(-3.0, 0.0))
	watch_signals(Events)
	await wait_seconds(1.0)
	assert_signal_emitted(Events, "item_used", "la IA tiró la lata")
