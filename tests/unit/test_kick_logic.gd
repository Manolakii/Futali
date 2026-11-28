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
