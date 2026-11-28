extends GutTest
## Tests del minijuego del súper tiro.


func test_cursor_goes_and_comes_back() -> void:
	assert_almost_eq(SuperShotLogic.cursor(0.0, 1.0), 0.0, 0.0001)
	assert_almost_eq(SuperShotLogic.cursor(0.25, 1.0), 0.5, 0.0001)
	assert_almost_eq(SuperShotLogic.cursor(0.5, 1.0), 1.0, 0.0001)
	assert_almost_eq(SuperShotLogic.cursor(0.75, 1.0), 0.5, 0.0001)
	assert_almost_eq(SuperShotLogic.cursor(1.25, 1.0), 0.5, 0.0001, "y vuelve a empezar")


func test_grade() -> void:
	assert_eq(SuperShotLogic.grade(0.71, 0.7, 0.07, 0.18), SuperShotLogic.Grade.PERFECT)
	assert_eq(SuperShotLogic.grade(0.82, 0.7, 0.07, 0.18), SuperShotLogic.Grade.GOOD)
	assert_eq(SuperShotLogic.grade(0.2, 0.7, 0.07, 0.18), SuperShotLogic.Grade.MISS)


func test_in_zone() -> void:
	assert_true(SuperShotLogic.in_zone(Vector2(5.0, 0.0), 15.0, 13.0))
	assert_false(SuperShotLogic.in_zone(Vector2(-2.0, 0.0), 15.0, 13.0))
