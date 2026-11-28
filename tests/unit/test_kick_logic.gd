extends GutTest
## Tests del tiro cargado.

var s: PlayerBaseStats
var rng := RandomNumberGenerator.new()


func before_each() -> void:
	s = PlayerBaseStats.new()
	s.shot_speed = 22.0
	s.charged_shot_max_speed = 32.0
	s.charge_tap_time = 0.1
	s.charge_full_time = 0.7
	s.overcharge_time = 1.0
	s.overcharge_lift = 5.0
	s.overcharge_deviation_deg = 14.0
	rng.seed = 1234


func test_tap_is_normal_shot() -> void:
	var r := KickLogic.shot_from_charge(0.05, s, rng)
	assert_almost_eq(r.speed, 22.0, 0.001)
	assert_false(r.overcharged)
	assert_eq(r.lift, 0.0)


func test_full_charge_is_max_speed() -> void:
	var r := KickLogic.shot_from_charge(0.8, s, rng)
	assert_almost_eq(r.speed, 32.0, 0.001)
	assert_false(r.overcharged)


func test_half_charge() -> void:
	var r := KickLogic.shot_from_charge(0.4, s, rng)
	assert_almost_eq(r.speed, 27.0, 0.001)


func test_overcharge_goes_high_and_crooked() -> void:
	for i in 20:
		var r := KickLogic.shot_from_charge(1.2, s, rng)
		assert_true(r.overcharged)
		assert_eq(r.lift, 5.0)
		assert_between(absf(r.deviation_deg), 7.0, 14.0)


func test_kickoff_forward_becomes_backward() -> void:
	var d := KickLogic.kickoff_direction(Vector2(1.0, 0.0), 1.0)
	assert_almost_eq(d.x, -1.0, 0.0001)
	var diag := KickLogic.kickoff_direction(Vector2(1.0, 1.0).normalized(), 1.0)
	assert_lt(diag.x, 0.0)
	assert_gt(diag.y, 0.0, "mantiene el costado")


func test_kickoff_backward_and_sideways_allowed() -> void:
	assert_eq(KickLogic.kickoff_direction(Vector2(-1.0, 0.0), 1.0), Vector2(-1.0, 0.0))
	assert_eq(KickLogic.kickoff_direction(Vector2(0.0, 1.0), 1.0), Vector2(0.0, 1.0))
	assert_eq(KickLogic.kickoff_direction(Vector2(1.0, 0.0), -1.0), Vector2(1.0, 0.0), "el equipo que ataca a la izquierda saca hacia la derecha")


func test_curve_shot_opens_away_from_center_and_bends_back() -> void:
	# Desde la izquierda del arco, apuntando al palo derecho (lejos del centro hacia +y).
	var origin := Vector2(5.0, 0.0)
	var target := Vector2(15.0, 2.5)
	var c := KickLogic.curve_shot(origin, target, Vector2(15.0, 0.0), 17.0, 14.0)
	var aim: Vector2 = (target - origin).normalized()
	assert_gt(c.launch.angle_to(aim) * c.spin, 0.0, "sale abierto y el efecto lo cierra hacia el objetivo")
	assert_almost_eq(absf(rad_to_deg(c.launch.angle_to(aim))), 14.0, 0.01)


func test_curve_shot_lands_near_target() -> void:
	# Integrando el giro constante, llega al objetivo.
	var origin := Vector2(4.0, -3.0)
	var target := Vector2(15.0, 2.4)
	var speed: float = 17.0
	var c := KickLogic.curve_shot(origin, target, Vector2(15.0, 0.0), speed, 14.0)
	var pos: Vector2 = origin
	var vel: Vector2 = c.launch * speed
	var dt: float = 1.0 / 240.0
	for i in 2000:
		vel = vel.rotated(c.spin * dt)
		pos += vel * dt
		if pos.x >= 15.0:
			break
	assert_almost_eq(pos.y, target.y, 0.25)


func test_one_touch_rules() -> void:
	assert_true(KickLogic.is_one_touch(true, 0.8, 2.5, 0.0, 0.25), "volea directa")
	assert_true(KickLogic.is_one_touch(true, 0.8, 2.5, 0.2, 0.25), "la controló un instante")
	assert_false(KickLogic.is_one_touch(true, 0.8, 2.5, 0.4, 0.25), "la controló demasiado")
	assert_false(KickLogic.is_one_touch(false, 0.8, 2.5, 0.0, 0.25), "no era de un compañero")
	assert_false(KickLogic.is_one_touch(true, 3.0, 2.5, 0.0, 0.25), "el pase era viejo")


func test_one_touch_power_chain() -> void:
	assert_eq(KickLogic.one_touch_power(0, 0.12, 3), 1.0)
	assert_almost_eq(KickLogic.one_touch_power(1, 0.12, 3), 1.12, 0.0001)
	assert_almost_eq(KickLogic.one_touch_power(5, 0.12, 3), 1.36, 0.0001, "tope de 3")


func test_lofted_pass_lands_at_target_height() -> void:
	var lift: float = 8.5
	var g: float = 15.0
	var speed: float = KickLogic.lofted_speed(10.0, lift, g, 1.0, 4.0, 25.0)
	# Simulamos: al recorrer 10 m, ¿a qué altura está?
	var t: float = 10.0 / speed
	var h: float = lift * t - 0.5 * g * t * t
	assert_almost_eq(h, 1.0, 0.05)


func test_lofted_pass_speed_is_clamped() -> void:
	assert_eq(KickLogic.lofted_speed(100.0, 8.5, 15.0, 1.0, 4.0, 20.0), 20.0)
	assert_eq(KickLogic.lofted_speed(0.5, 8.5, 15.0, 1.0, 4.0, 20.0), 4.0)


func test_homing_turns_limited() -> void:
	var v := KickLogic.home_velocity(Vector2(10.0, 0.0), Vector2(0.0, 1.0), 0.1)
	assert_almost_eq(v.angle(), 0.1, 0.0001)
	assert_almost_eq(v.length(), 10.0, 0.0001, "no cambia la velocidad, solo la dirección")


func test_aerial_kind() -> void:
	assert_eq(KickLogic.aerial_kind(1.5, Vector2.RIGHT, Vector2.RIGHT, 1.2, 100.0), &"header")
	assert_eq(KickLogic.aerial_kind(0.8, Vector2.RIGHT, Vector2.RIGHT, 1.2, 100.0), &"volley")
	assert_eq(KickLogic.aerial_kind(0.8, Vector2.LEFT, Vector2.RIGHT, 1.2, 100.0), &"chilena", "de espaldas")
