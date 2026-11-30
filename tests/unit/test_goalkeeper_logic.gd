extends GutTest
## Tests de cómo piensa el arquero.


func test_crossing_point_ground_shot() -> void:
	var c := GoalkeeperLogic.predict_crossing(Vector2(5.0, 0.0), 0.0, Vector2(10.0, 2.0), 0.0, 14.0, 15.0)
	assert_true(c.valid)
	assert_almost_eq(c.time, 0.9, 0.0001)
	assert_almost_eq(c.point.y, 1.8, 0.0001)
	assert_eq(c.height, 0.0)


func test_crossing_point_going_away_is_invalid() -> void:
	var c := GoalkeeperLogic.predict_crossing(Vector2(5.0, 0.0), 0.0, Vector2(-10.0, 0.0), 0.0, 14.0, 15.0)
	assert_false(c.valid)


func test_crossing_height_of_lob() -> void:
	# 10 m de distancia a 10 m/s: llega en 1 s. Altura = 9·1 − 7,5·1 = 1,5 m.
	var c := GoalkeeperLogic.predict_crossing(Vector2(4.0, 0.0), 0.0, Vector2(10.0, 0.0), 9.0, 14.0, 15.0)
	assert_almost_eq(c.height, 1.5, 0.0001)


func test_ideal_position_on_line_ball_to_goal() -> void:
	var p := GoalkeeperLogic.ideal_position(Vector2(5.0, 5.0), 15.0, 1.0, 1.0, 3.5)
	assert_almost_eq(p.x, 14.0, 0.0001)
	assert_almost_eq(p.y, 0.5, 0.0001)


func test_ideal_position_clamped() -> void:
	var p := GoalkeeperLogic.ideal_position(Vector2(14.0, 8.0), 15.0, 1.0, 1.0, 2.0)
	assert_lte(absf(p.y), 2.0)


func test_cross_shot() -> void:
	var ball := Vector2(5.0, 0.0)
	assert_false(GoalkeeperLogic.is_cross_shot(ball, Vector2(14.0, 0.5), Vector2(14.0, -0.5), 35.0))
	assert_true(GoalkeeperLogic.is_cross_shot(Vector2(12.0, 0.0), Vector2(14.0, 2.0), Vector2(14.0, -2.0), 35.0))


func test_reaction_time_sums() -> void:
	assert_almost_eq(GoalkeeperLogic.reaction_time(0.2, 0.1, 0.25, false, false), 0.2, 0.0001)
	assert_almost_eq(GoalkeeperLogic.reaction_time(0.2, 0.1, 0.25, true, true), 0.55, 0.0001)
	assert_almost_eq(GoalkeeperLogic.reaction_time(0.2, 0.1, 0.25, true, false, 0.15), 0.45, 0.0001)


func test_can_reach() -> void:
	# A 2 m, con 1,15 de estirada y 0,2 s a 5 m/s (= 1 m): llega.
	assert_true(GoalkeeperLogic.can_reach(0.0, 2.0, 0.0, 0.2, 5.0, 1.15, 2.2))
	# Con 0,1 s (= 0,5 m) no llega.
	assert_false(GoalkeeperLogic.can_reach(0.0, 2.0, 0.0, 0.1, 5.0, 1.15, 2.2))
	# Muy alta: no llega aunque esté al lado.
	assert_false(GoalkeeperLogic.can_reach(0.0, 0.0, 2.5, 1.0, 5.0, 1.15, 2.2))


func test_save_outcome_by_speed() -> void:
	assert_eq(GoalkeeperLogic.save_outcome(15.0, 20.0, 30.0), GoalkeeperLogic.Save.CATCH)
	assert_eq(GoalkeeperLogic.save_outcome(25.0, 20.0, 30.0), GoalkeeperLogic.Save.PARRY)
	assert_eq(GoalkeeperLogic.save_outcome(32.0, 20.0, 30.0), GoalkeeperLogic.Save.REBOUND)


func test_freest_teammate() -> void:
	var mates: Array[Vector2] = [Vector2(-5.0, 0.0), Vector2(0.0, 5.0)]
	var rivals: Array[Vector2] = [Vector2(-5.5, 0.5), Vector2(-4.0, -1.0)]
	assert_eq(GoalkeeperLogic.freest_teammate(mates, rivals, 4.0, -15.0), 1)
	var none: Array[Vector2] = []
	assert_eq(GoalkeeperLogic.freest_teammate(none, rivals, 4.0, -15.0), -1)


func test_curved_crossing_without_spin_matches_straight() -> void:
	var a := GoalkeeperLogic.predict_crossing(Vector2(5.0, 0.0), 0.0, Vector2(10.0, 2.0), 0.0, 14.0, 15.0)
	var b := GoalkeeperLogic.predict_crossing_curved(Vector2(5.0, 0.0), 0.0, Vector2(10.0, 2.0), 0.0, 0.0, 14.0, 15.0)
	assert_almost_eq(a.point.y, b.point.y, 0.0001)


func test_curved_crossing_sees_the_curve() -> void:
	# Sale apuntando afuera (y = +4 al llegar), pero la comba la cierra hacia adentro.
	var straight := GoalkeeperLogic.predict_crossing(Vector2(5.0, 0.0), 0.0, Vector2(10.0, 4.0), 0.0, 14.0, 15.0)
	var curved := GoalkeeperLogic.predict_crossing_curved(Vector2(5.0, 0.0), 0.0, Vector2(10.0, 4.0), 0.0, -0.8, 14.0, 15.0)
	assert_true(curved.valid)
	assert_lt(curved.point.y, straight.point.y - 0.5, "la curva la mete hacia adentro")


func test_rush_out_grows_as_attacker_comes() -> void:
	var far := GoalkeeperLogic.rush_out_distance(9.0, 0.4, 1.1, 3.4)
	var near := GoalkeeperLogic.rush_out_distance(5.0, 0.4, 1.1, 3.4)
	assert_almost_eq(far, 3.4, 0.0001, "tope: borde del área")
	assert_almost_eq(near, 2.0, 0.0001)
	assert_almost_eq(GoalkeeperLogic.rush_out_distance(1.0, 0.4, 1.1, 3.4), 1.1, 0.0001, "nunca más atrás que su lugar")


# --- Fase 5: personalidad ---

func test_blind_side_left_eye() -> void:
	# Pipo en el arco derecho (side = 1) mira hacia -x: su izquierda es +z.
	assert_true(GoalkeeperLogic.is_blind_side(1.0, 0.0, 1.0, 1.0), "tiro a su izquierda")
	assert_false(GoalkeeperLogic.is_blind_side(-1.0, 0.0, 1.0, 1.0), "a su derecha ve bien")
	# En el arco izquierdo (side = -1) mira hacia +x: su izquierda es -z.
	assert_true(GoalkeeperLogic.is_blind_side(-1.0, 0.0, -1.0, 1.0))
	assert_false(GoalkeeperLogic.is_blind_side(1.0, 0.0, 1.0, 0.0), "sin parche, nada")


func test_belly_clear_only_low_and_hard() -> void:
	assert_true(GoalkeeperLogic.is_belly_clear(25.0, 0.2, 20.0, 0.5))
	assert_false(GoalkeeperLogic.is_belly_clear(15.0, 0.2, 20.0, 0.5), "flojo: la atrapa")
	assert_false(GoalkeeperLogic.is_belly_clear(25.0, 1.0, 20.0, 0.5), "alto: no es de panza")
	assert_false(GoalkeeperLogic.is_belly_clear(25.0, 0.2, 0.0, 0.5), "Pipo no tiene panzazo")


func test_fatigue_rises_and_recovers() -> void:
	var f: float = 0.0
	for i in 5:
		f = GoalkeeperLogic.fatigue_after_shot(f, 25.0, 100.0)
	assert_eq(f, 100.0, "tope")
	f = GoalkeeperLogic.fatigue_recover(f, 10.0, 3.0)
	assert_eq(f, 70.0)
	assert_eq(GoalkeeperLogic.fatigue_recover(5.0, 10.0, 3.0), 0.0)


func test_fatigue_reaction_extra_steps_and_caps() -> void:
	assert_eq(GoalkeeperLogic.fatigue_reaction_extra(20.0, 25.0, 0.03, 0.12), 0.0)
	assert_almost_eq(GoalkeeperLogic.fatigue_reaction_extra(50.0, 25.0, 0.03, 0.12), 0.06, 0.0001)
	assert_almost_eq(GoalkeeperLogic.fatigue_reaction_extra(100.0, 25.0, 0.05, 0.12), 0.12, 0.0001, "tope")


func test_blunder_chance_grows_with_fatigue() -> void:
	assert_almost_eq(GoalkeeperLogic.blunder_chance(0.04, 0.0, 25.0, 0.01), 0.04, 0.0001)
	assert_almost_eq(GoalkeeperLogic.blunder_chance(0.04, 75.0, 25.0, 0.01), 0.07, 0.0001)


func test_one_blunder_per_minute() -> void:
	assert_true(GoalkeeperLogic.blunder_allowed(5.0, -1.0, 60.0), "nunca se equivocó")
	assert_false(GoalkeeperLogic.blunder_allowed(30.0, 0.0, 60.0), "hace 30 s: no")
	assert_true(GoalkeeperLogic.blunder_allowed(61.0, 0.0, 60.0))
