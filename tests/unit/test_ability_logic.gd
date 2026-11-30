extends GutTest
## Tests de las habilidades (cooldown, Tiro de mercenario, Furia, pared de Stewie).


func test_can_activate() -> void:
	assert_true(AbilityLogic.can_activate(0.0, false, false, false))
	assert_false(AbilityLogic.can_activate(3.0, false, false, true), "en cooldown")
	assert_false(AbilityLogic.can_activate(0.0, true, false, true), "ya está activa")
	assert_false(AbilityLogic.can_activate(0.0, false, true, false), "necesita la pelota")
	assert_true(AbilityLogic.can_activate(0.0, false, true, true))


func test_ready_ratio() -> void:
	assert_eq(AbilityLogic.ready_ratio(12.0, 12.0), 0.0)
	assert_eq(AbilityLogic.ready_ratio(6.0, 12.0), 0.5)
	assert_eq(AbilityLogic.ready_ratio(0.0, 12.0), 1.0)


func test_mercenary_mode_by_distance() -> void:
	assert_eq(AbilityLogic.mercenary_mode(20.0, 8.0, 15.0), AbilityLogic.CANNON)
	assert_eq(AbilityLogic.mercenary_mode(10.0, 8.0, 15.0), AbilityLogic.CURVE)
	assert_eq(AbilityLogic.mercenary_mode(5.0, 8.0, 15.0), AbilityLogic.CHIP)


func test_fury_stat_mult() -> void:
	assert_eq(AbilityLogic.stat_mult(0.95, 1.15, false), 0.95)
	assert_eq(AbilityLogic.stat_mult(0.95, 1.15, true), 1.15)
	assert_eq(AbilityLogic.stat_mult(1.05, 0.0, true), 1.05, "la Furia no cambia el peso")


func test_fury_wins_contest() -> void:
	assert_eq(AbilityLogic.fury_winner([false, true, false] as Array[bool]), 1)
	assert_eq(AbilityLogic.fury_winner([false, false] as Array[bool]), -1)


func test_stewie_runs_forward_toward_center() -> void:
	var d: Vector2 = AbilityLogic.helper_run_direction(Vector2(0.0, 5.0), 1.0, 0.7)
	assert_gt(d.x, 0.0, "para adelante")
	assert_lt(d.y, 0.0, "hacia el medio")
	d = AbilityLogic.helper_run_direction(Vector2(0.0, -5.0), -1.0, 0.7)
	assert_lt(d.x, 0.0)
	assert_gt(d.y, 0.0)


func test_wall_return_leads_the_runner() -> void:
	assert_eq(AbilityLogic.wall_return_target(Vector2(1, 0), Vector2(6, 0), 0.5), Vector2(4, 0))
