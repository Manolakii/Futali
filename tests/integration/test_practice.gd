extends GutTest
## Modo práctica: sin reloj ni final, rival a elección y cambiable en vivo.

const MATCH_SCENE := preload("res://scenes/match.tscn")

var scene: Node3D
var field: FieldPlay
var ball: Ball
var flow: MatchFlow


func _start(practice: StringName) -> void:
	Balance.reload_all()
	PlayerManager.lobby = LobbyLogic.new()
	PlayerManager.lobby.join(LobbyLogic.KEYBOARD)
	for j in PlayerManager.MATCH_OPTIONS.size():
		if PlayerManager.MATCH_OPTIONS[j].get("practice", &"") == practice:
			PlayerManager.match_option = j
	PlayerManager.roster_active = true
	scene = MATCH_SCENE.instantiate()
	add_child_autofree(scene)
	field = scene.get_node("FieldPlay")
	ball = scene.get_node("Ball")
	flow = scene.get_node("MatchFlow")
	await wait_physics_frames(3)


func after_each() -> void:
	PlayerManager.roster_active = false
	PlayerManager.match_option = PlayerManager.DEFAULT_MATCH_OPTION
	PlayerManager.lobby = LobbyLogic.new()
	Engine.time_scale = 1.0


func _key(key: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		ev.keycode = key
		ev.pressed = pressed
		Input.parse_input_event(ev)
		Input.flush_buffered_events()


func test_practice_vs_keeper_only() -> void:
	await _start(&"none")
	assert_eq(field.players.size(), 1, "solo yo (y los arqueros)")
	assert_true(MatchState.rules.practice)
	assert_eq(MatchState.rules.clock_text(), "PRÁCTICA")
	assert_false(field.kickoff_pending, "sin saque del medio")
	assert_lt(ball.state.position.distance_to(field.players[0].ground_position()), 1.5, "la pelota a mis pies")


func test_practice_never_ends_and_ball_comes_back() -> void:
	await _start(&"none")
	for k: Goalkeeper in field.keepers:
		k.set_physics_process(false)
		k.position = Vector3(k.side * 20.0, 0.0, 0.0)
	MatchState.rules.time_left = 0.0
	ball.state.position = Vector2(13.0, 0.0)
	ball.state.velocity = Vector2(20.0, 0.0)
	await wait_seconds(Balance.match_settings.celebration_time + 0.8)
	assert_false(MatchState.rules.is_finished(), "la práctica no termina")
	assert_eq(MatchState.rules.score[0], 1)
	assert_lt(ball.state.position.distance_to(field.players[0].ground_position()), 1.5, "la pelota volvió a mis pies")


func test_practice_with_dummy_and_presser() -> void:
	await _start(&"dummy")
	assert_eq(field.players.size(), 2)
	assert_true(field.players[1].is_dummy)
	await _start(&"press")
	var rival: Player = field.players[1]
	assert_true(rival.is_ai())
	assert_true(rival.brain.defender_only, "solo defiende")


func test_f2_cycles_practice_rival() -> void:
	await _start(&"none")
	_key(KEY_F2)
	await wait_physics_frames(3)
	assert_eq(PlayerManager.practice_mode(), &"dummy")
	assert_eq(field.players.size(), 2)
	_key(KEY_F2)
	await wait_physics_frames(3)
	assert_eq(PlayerManager.practice_mode(), &"press")


func test_presser_gives_the_ball_back() -> void:
	await _start(&"press")
	var me: Player = field.players[0]
	var rival: Player = field.players[1]
	ball.state.position = rival.ground_position() + Vector2(-0.7, 0.0)
	rival.facing = Vector2.LEFT
	me.reset_to(Vector2(-4.0, 0.0))
	# Se mira la dirección justo cuando la patea (después puede rebotar en mí).
	var kick_vx: float = 999.0
	for i in 100:
		await wait_physics_frames(1)
		if ball.last_kick_player == rival:
			kick_vx = ball.state.velocity.x
			break
	assert_eq(ball.last_kick_player, rival, "la pateó")
	assert_lt(kick_vx, 0.5, "hacia mí, no al arco")
