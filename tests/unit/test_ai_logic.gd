extends GutTest
## Tests de las decisiones de la IA.


func test_chaser_is_closest() -> void:
	var mates: Array[Vector2] = [Vector2(-5.0, 0.0), Vector2(1.0, 1.0)]
	assert_eq(AiLogic.chaser_index(mates, Vector2(2.0, 0.0)), 1)


func test_intercept_ahead_of_moving_ball() -> void:
	var p := AiLogic.intercept_point(Vector2(0.0, 0.0), Vector2(10.0, 0.0), Vector2(0.0, 7.0), 7.0)
	assert_gt(p.x, 5.0, "va adonde va a estar")


func test_lane_open() -> void:
	var rivals: Array[Vector2] = [Vector2(5.0, 3.0)]
	assert_true(AiLogic.lane_open(Vector2.ZERO, Vector2(10.0, 0.0), rivals, 1.4))
	rivals = [Vector2(5.0, 0.5)]
	assert_false(AiLogic.lane_open(Vector2.ZERO, Vector2(10.0, 0.0), rivals, 1.4))


func test_support_spot_ahead_and_other_side() -> void:
	var s := AiLogic.support_spot(Vector2(0.0, 3.0), 1.0, 5.0, 4.0, 15.0, 9.0)
	assert_eq(s.x, 5.0)
	assert_lt(s.y, 0.0, "se abre del otro lado")


func test_cover_spot_between_ball_and_goal() -> void:
	var c := AiLogic.cover_spot(Vector2(0.0, 0.0), Vector2(-15.0, 0.0), 0.5)
	assert_eq(c, Vector2(-7.5, 0.0))


func test_shot_target_far_post() -> void:
	assert_lt(AiLogic.shot_target(15.0, 1.0, 3.0, 0.5).y, 0.0, "el arquero está arriba: patea abajo")
	assert_gt(AiLogic.shot_target(15.0, -1.0, 3.0, 0.5).y, 0.0)


func test_best_support_spot_avoids_rivals_and_goes_forward() -> void:
	var rivals: Array[Vector2] = [Vector2(4.0, -3.0), Vector2(5.0, -5.0)]
	var spot := AiLogic.best_support_spot(Vector2(0.0, 0.0), Vector2(-3.0, 0.0), 1.0, rivals, 1.4, 15.0, 9.0, 4.5)
	assert_gt(spot.x, 0.0, "adelante")
	assert_gt(spot.y, 0.0, "del lado libre")
	assert_lte(spot.x, 15.0 - 4.5, "sin meterse en el área del arquero")
