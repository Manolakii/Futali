extends GutTest
## Tests del movimiento y la stamina.

var s: PlayerBaseStats


func before_each() -> void:
	s = PlayerBaseStats.new()
	s.stamina_max = 100.0
	s.sprint_drain = 35.0
	s.stamina_regen = 25.0
	s.stamina_regen_delay = 0.5


func test_accelerates_toward_target() -> void:
	var v := MovementLogic.approach_velocity(Vector2.ZERO, Vector2(7.0, 0.0), 45.0, 60.0, 0.1)
	assert_almost_eq(v.x, 4.5, 0.001)


func test_brakes_with_deceleration() -> void:
	var v := MovementLogic.approach_velocity(Vector2(7.0, 0.0), Vector2.ZERO, 45.0, 60.0, 0.1)
	assert_almost_eq(v.x, 1.0, 0.001)


func test_turn_rate_limited() -> void:
	var f := MovementLogic.rotate_toward(Vector2.RIGHT, Vector2.LEFT.rotated(0.01), 720.0, 0.1)
	assert_almost_eq(absf(rad_to_deg(Vector2.RIGHT.angle_to(f))), 72.0, 0.01)


func test_stamina_drains_and_waits_before_regen() -> void:
	var st := MovementLogic.step_stamina(100.0, true, 0.0, s, 1.0)
	assert_almost_eq(st, 65.0, 0.001)
	assert_eq(MovementLogic.step_stamina(st, false, 0.2, s, 0.1), st, "todavía no recarga")
	assert_almost_eq(MovementLogic.step_stamina(st, false, 0.6, s, 1.0), 90.0, 0.001)


func test_stamina_limits() -> void:
	assert_eq(MovementLogic.step_stamina(5.0, true, 0.0, s, 1.0), 0.0)
	assert_eq(MovementLogic.step_stamina(99.0, false, 2.0, s, 1.0), 100.0)
