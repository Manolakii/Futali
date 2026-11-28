extends GutTest
## El súper tiro: minijuego, gol doble, atajada, barrida que lo corta, duelo del
## arquero para el que defiende, enfriamiento y zona.
## P1 (teclado, equipo 0) ataca hacia la derecha; P2 y P4 son cápsulas quietas.

const SCENE := preload("res://scenes/match.tscn")

var scene: Node3D
var field: FieldPlay
var ball: Ball
var duel: SuperDuel
var p1: Player


func before_each() -> void:
	Balance.reload_all()
	scene = SCENE.instantiate()
	add_child_autofree(scene)
	field = scene.get_node("FieldPlay")
	ball = scene.get_node("Ball")
	duel = scene.get_node("SuperDuel")
	await wait_physics_frames(2)
	field.fill_mode = FieldPlay.FillMode.DUMMIES
	field.spawn_players()
	field.kickoff_pending = false
	field.kickoff_lock_left = 0.0
	p1 = field.players[0]
	for i in range(1, field.players.size()):
		field.players[i].position = Vector3(-12.0, 0.0, 8.0 - i)


func after_each() -> void:
	for key: Key in [KEY_SPACE, KEY_D, KEY_J]:
		_key(key, false)
	Engine.time_scale = 1.0


func _key(key: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.keycode = key
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


## P1 cerca del arco rival con la pelota al pie, mantiene X hasta que arranca el minijuego.
func _start_aiming(at: Vector2 = Vector2(6.0, 0.0)) -> void:
	p1.reset_to(at)
	ball.reset_to_center()
	ball.state.position = at + Vector2(0.75, 0.0)
	await wait_physics_frames(4)
	_key(KEY_SPACE, true)
	await wait_seconds(Balance.player_base.charge_full_time + 0.15)


## Suelta X con el cursor justo en lo dorado.
func _release_perfect() -> void:
	p1.set("_super_sweet", p1.super_cursor())
	_key(KEY_SPACE, false)
	await wait_physics_frames(2)


func test_minigame_starts_and_plants_player() -> void:
	await _start_aiming()
	assert_true(p1.is_super_aiming(), "arrancó el minijuego")
	assert_false(p1.is_overcharged(), "no se 'pasa de carga' en el minijuego")
	_key(KEY_D, true)
	await wait_physics_frames(10)
	_key(KEY_D, false)
	assert_lt(p1.velocity.length(), 0.5, "plantado")


func test_perfect_super_shot_is_worth_two() -> void:
	Balance.super_shot.ai_keeper_save_chance = 0.0
	watch_signals(Events)
	await _start_aiming()
	await _release_perfect()
	assert_signal_emitted(Events, "super_shot_fired")
	assert_true(ball.super_shot)
	assert_almost_eq(ball.speed(), Balance.super_shot.speed, 1.0)
	assert_false(field.super_ready(0), "el equipo gastó su súper")
	await wait_seconds(0.8)
	assert_eq(MatchState.rules.score, [2, 0], "¡gol doble!")


func test_keeper_can_stop_it() -> void:
	Balance.super_shot.ai_keeper_save_chance = 1.0
	watch_signals(Events)
	await _start_aiming()
	await _release_perfect()
	await wait_seconds(0.8)
	assert_signal_emitted(Events, "keeper_saved")
	assert_eq(MatchState.rules.score, [0, 0])


func test_tackle_cancels_minigame() -> void:
	await _start_aiming()
	p1.knock_down()
	await wait_physics_frames(2)
	assert_false(p1.is_super_aiming(), "lo barrieron: perdió todo")
	_key(KEY_SPACE, false)
	await wait_physics_frames(2)
	assert_false(ball.super_shot)


func test_bad_release_is_not_super() -> void:
	await _start_aiming()
	p1.set("_super_sweet", fposmod(p1.super_cursor() + 0.5, 1.0))
	_key(KEY_SPACE, false)
	await wait_physics_frames(2)
	assert_false(ball.super_shot, "le erró: no hay súper tiro")
	assert_gt(ball.speed(), 10.0, "pero pateó igual")


func test_cooldown_blocks_second_super() -> void:
	Balance.super_shot.ai_keeper_save_chance = 1.0
	await _start_aiming()
	await _release_perfect()
	await wait_seconds(0.5)
	await _start_aiming()
	assert_false(p1.is_super_aiming(), "hasta que pase el enfriamiento, no")


func test_out_of_zone_is_normal_charge() -> void:
	await _start_aiming(Vector2(-6.0, 0.0))
	assert_false(p1.is_super_aiming(), "lejos del arco no hay súper")


func test_human_defender_duel_saves() -> void:
	# Súper tiro del equipo 1 hacia nuestro arco (izquierda); P1 (humano) defiende.
	watch_signals(Events)
	var p2: Player = field.players[1]
	ball.reset_to_center()
	ball.state.position = Vector2(-7.0, 0.5)
	ball.kick(Vector2(-34.0, 0.0), 0.5, p2)
	ball.super_shot = true
	ball.super_team = 1
	Events.super_shot_fired.emit(1, ball.get_center())
	assert_true(duel.active, "arrancó el minijuego del arquero")
	duel.sweet = duel.cursor()
	_key(KEY_SPACE, true)
	await wait_physics_frames(1)
	_key(KEY_SPACE, false)
	assert_true(ball.super_save_ready, "acertó: el arquero lo va a tapar")
	await wait_seconds(0.6)
	assert_eq(MatchState.rules.score, [0, 0])
