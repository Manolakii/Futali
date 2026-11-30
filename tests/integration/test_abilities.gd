extends GutTest
## Fase 6: los personajes (multiplicadores) y sus habilidades (E / LB).
## P1 (teclado, equipo 0) cambia de personaje en cada test; P2 es una cápsula quieta.

const SCENE := preload("res://scenes/match.tscn")
const TALI := 0
const CROCO := 1
const AGUCCI := 2
const UWEY := 3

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
	for i in range(1, field.players.size()):
		field.players[i].position = Vector3(-12.0, 0.0, 8.0 - i)
	ball.reset_to_center()
	ball.state.position = Vector2(0.0, -8.0)


func after_each() -> void:
	for key: Key in [KEY_E, KEY_D, KEY_J]:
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


func _become(character: int) -> void:
	p1.character = character
	p1.ability = AbilityRunner.new(p1, Balance.characters[character].ability)


## Le pone la pelota al pie a P1 en `spot`, mirando a la derecha.
func _ball_at_feet(spot: Vector2) -> void:
	p1.reset_to(spot)
	p1.facing = Vector2.RIGHT
	ball.state.position = spot + Vector2(0.6, 0.0)
	ball.state.velocity = Vector2.ZERO
	await wait_physics_frames(4)


func test_characters_loaded_with_abilities() -> void:
	var ids: Array[StringName] = []
	for c: CharacterStats in Balance.characters:
		assert_not_null(c.ability, c.display_name + " tiene habilidad")
		ids.append(c.ability.id)
		for m: StringName in [&"speed_mult", &"accel_mult", &"shot_power_mult", &"weight_mult"]:
			assert_between(float(c.get(m)), 0.85, 1.15, "±15 %")
	assert_eq(ids, [&"fury", &"mercenary_shot", &"shadow_step", &"wall_pass"] as Array[StringName])


func test_croco_runs_faster_than_tali() -> void:
	_become(TALI)
	p1.reset_to(Vector2(-10.0, 0.0))
	_key(KEY_D, true)
	await wait_physics_frames(40)
	var tali_speed: float = p1.velocity.x
	_key(KEY_D, false)
	_become(CROCO)
	p1.reset_to(Vector2(-10.0, 0.0))
	_key(KEY_D, true)
	await wait_physics_frames(40)
	_key(KEY_D, false)
	assert_almost_eq(p1.velocity.x, Balance.player_base.run_speed * 1.08, 0.1, "Croco ×1,08")
	assert_gt(p1.velocity.x, tali_speed + 0.5)


func test_fury_makes_tali_a_beast_for_a_while() -> void:
	_become(TALI)
	watch_signals(Events)
	await _tap(KEY_E)
	assert_true(p1.is_fury(), "¡Furia!")
	assert_signal_emitted(Events, "ability_used")
	assert_almost_eq(p1.speed_mult(), 1.15, 0.001)
	assert_almost_eq(p1.push_mult(), 2.0, 0.001)
	await _tap(KEY_E)
	assert_gt(p1.ability.cooldown_left, 0.0, "en cooldown")
	p1.ability.active_left = 0.01
	Engine.time_scale = 1.0
	await wait_seconds(0.3) # (el rugido tiene un hitstop cortito)
	assert_false(p1.is_fury(), "se terminó")
	assert_almost_eq(p1.speed_mult(), 0.95, 0.001, "vuelve a Tali normal")


func test_fury_wins_contested_ball() -> void:
	_become(TALI)
	p1.ability.active_left = 3.0
	var winner: Player = field._pick_winner([p2, p1] as Array[Player], Balance.player_base)
	assert_eq(winner, p1, "en Furia gana la dividida")


func test_mercenary_shot_needs_the_ball() -> void:
	_become(CROCO)
	p1.reset_to(Vector2(0.0, 0.0))
	await _tap(KEY_E)
	assert_eq(p1.ability.cooldown_left, 0.0, "sin pelota no gasta el cooldown")


func test_mercenary_cannon_from_far() -> void:
	_become(CROCO)
	await _ball_at_feet(Vector2(-5.0, 0.0))
	assert_eq(field.controller, p1)
	await _tap(KEY_E)
	assert_almost_eq(ball.state.velocity.length(), 36.0, 1.5, "cañonazo de lejos")
	assert_gt(p1.ability.cooldown_left, 0.0)


func test_mercenary_chip_from_close() -> void:
	_become(CROCO)
	await _ball_at_feet(Vector2(9.5, 0.0))
	await _tap(KEY_E)
	assert_gt(ball.state.vertical_speed + ball.state.height, 1.0, "picada por arriba")
	assert_lt(ball.state.velocity.length(), 12.0)


func test_shadow_step_goes_through_rivals_with_the_ball() -> void:
	_become(AGUCCI)
	await _ball_at_feet(Vector2(0.0, 0.0))
	p2.reset_to(Vector2(2.0, 0.0))
	_key(KEY_D, true)
	await _tap(KEY_E)
	assert_true(p1.is_intangible(), "intangible en el dash")
	await wait_physics_frames(14)
	_key(KEY_D, false)
	assert_gt(p1.ground_position().x, 3.5, "pasó de largo, atravesando al rival")
	assert_eq(field.controller, p1, "con la pelota pegada")


func test_shadow_step_cannot_be_tackled() -> void:
	_become(AGUCCI)
	p1.reset_to(Vector2(0.0, 0.0))
	p2.reset_to(Vector2(2.0, 0.0))
	p2.input.virtual = true
	p2.input.move = Vector2.LEFT
	p2.facing = Vector2.LEFT
	p2.input.set_virtual(PlayerInput.TACKLE, true)
	_key(KEY_D, true)
	await _tap(KEY_E)
	p2.input.set_virtual(PlayerInput.TACKLE, false)
	await wait_physics_frames(15)
	_key(KEY_D, false)
	assert_false(p1.is_down(), "no lo pueden barrer")


func test_wall_pass_with_stewie() -> void:
	_become(UWEY)
	await _ball_at_feet(Vector2(-6.0, 0.0))
	await _tap(KEY_E)
	var stewie: Stewie = field.helper_of(p1)
	assert_not_null(stewie, "apareció Stewie")
	await _tap(KEY_J)
	var returned: bool = false
	for i in 120:
		await wait_physics_frames(1)
		if ball.last_kicker == stewie:
			returned = true
			break
	assert_true(returned, "Stewie la devolvió de primera")
	var back: bool = false
	for i in 90:
		await wait_physics_frames(1)
		if field.controller == p1:
			back = true
			break
	assert_true(back, "me volvió a mí: la pared")


func test_stewie_leaves_after_a_while() -> void:
	_become(UWEY)
	p1.reset_to(Vector2(-6.0, 0.0))
	await _tap(KEY_E)
	var stewie: Stewie = field.helper_of(p1)
	assert_not_null(stewie)
	await wait_seconds((Balance.characters[UWEY].ability as WallPassAbility).duration + 0.8)
	assert_null(field.helper_of(p1), "se fue saludando")
