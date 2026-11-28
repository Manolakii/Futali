extends GutTest
## Tests de la pelota dividida y de la barrida.


func _score(dist: float, facing: Vector2, to_ball: Vector2, weight: float = 1.0, max_weight: float = 1.0) -> float:
	return DuelLogic.contest_score(dist, facing, to_ball, weight, max_weight, 1.4, 0.7)


func test_closer_wins() -> void:
	var near := _score(0.5, Vector2.RIGHT, Vector2.RIGHT)
	var far := _score(1.0, Vector2.RIGHT, Vector2.RIGHT)
	assert_gt(near, far)


func test_facing_the_ball_wins() -> void:
	var looking := _score(0.7, Vector2.RIGHT, Vector2.RIGHT)
	var back_turned := _score(0.7, Vector2.LEFT, Vector2.RIGHT)
	assert_gt(looking, back_turned)


func test_weight_matters_little() -> void:
	# El más pesado (×1,05) no le gana a uno más liviano (×0,92) que está mejor parado.
	var heavy_far := _score(1.0, Vector2.RIGHT, Vector2.RIGHT, 1.05, 1.05)
	var light_near := _score(0.6, Vector2.RIGHT, Vector2.RIGHT, 0.92, 1.05)
	assert_gt(light_near, heavy_far)
	# Pero si están igual de bien, desempata el peso.
	var heavy := _score(0.7, Vector2.RIGHT, Vector2.RIGHT, 1.05, 1.05)
	var light := _score(0.7, Vector2.RIGHT, Vector2.RIGHT, 0.92, 1.05)
	assert_gt(heavy, light)


func test_best_index() -> void:
	var scores: Array[float] = [0.2, 0.9, 0.5]
	assert_eq(DuelLogic.best_index(scores), 1)
	var empty: Array[float] = []
	assert_eq(DuelLogic.best_index(empty), -1)


func test_tackle_nothing() -> void:
	var hit: Array[bool] = [false]
	var dist: Array[float] = [3.0]
	assert_eq(DuelLogic.first_tackle_contact(false, 2.0, hit, dist), DuelLogic.TACKLE_NONE)


func test_tackle_ball_first() -> void:
	var hit: Array[bool] = [true]
	var dist: Array[float] = [0.7]
	assert_eq(DuelLogic.first_tackle_contact(true, 0.4, hit, dist), DuelLogic.TACKLE_BALL)


func test_tackle_player_first() -> void:
	var hit: Array[bool] = [false, true]
	var dist: Array[float] = [2.0, 0.5]
	assert_eq(DuelLogic.first_tackle_contact(true, 0.55, hit, dist), 1)


func test_tackle_threatens_when_aimed_at_me() -> void:
	assert_true(DuelLogic.tackle_threatens(Vector2(2, 0), Vector2.ZERO, Vector2.RIGHT, 3.0, 40.0))
	assert_false(DuelLogic.tackle_threatens(Vector2(2, 0), Vector2.ZERO, Vector2.LEFT, 3.0, 40.0), "va para el otro lado")
	assert_false(DuelLogic.tackle_threatens(Vector2(5, 0), Vector2.ZERO, Vector2.RIGHT, 3.0, 40.0), "muy lejos")
	assert_false(DuelLogic.tackle_threatens(Vector2(0, 2), Vector2.ZERO, Vector2.RIGHT, 3.0, 40.0), "de costado")


func test_dodge_goes_sideways_out_of_the_line() -> void:
	var d: Vector2 = DuelLogic.dodge_direction(Vector2(2, 0.3), Vector2.ZERO, Vector2.RIGHT)
	assert_almost_eq(d.x, 0.0, 0.001, "de costado")
	assert_gt(d.y, 0.0, "para el lado donde ya estaba")
	d = DuelLogic.dodge_direction(Vector2(2, -0.3), Vector2.ZERO, Vector2.RIGHT)
	assert_lt(d.y, 0.0)


func test_wall_stun_threshold() -> void:
	assert_true(DuelLogic.wall_stuns(3.0, 2.0))
	assert_false(DuelLogic.wall_stuns(1.0, 2.0), "suave no aturde")
	assert_false(DuelLogic.wall_stuns(5.0, 0.0), "apagado")
