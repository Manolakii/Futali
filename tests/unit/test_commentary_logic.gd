extends GutTest
## Tests del relator y del grito de gol.


func test_plain_goal_is_level_zero() -> void:
	assert_eq(CommentaryLogic.goal_hype(&"shot", 6.0, 0, false, 14.0), 0)


func test_chilena_is_top() -> void:
	assert_eq(CommentaryLogic.goal_hype(&"chilena", 5.0, 0, false, 14.0), 3)


func test_hype_adds_up_and_caps() -> void:
	assert_eq(CommentaryLogic.goal_hype(&"shot", 16.0, 0, false, 14.0), 1, "de lejos")
	assert_eq(CommentaryLogic.goal_hype(&"shot", 16.0, 2, false, 14.0), 2, "de lejos y de primera")
	assert_eq(CommentaryLogic.goal_hype(&"volley", 16.0, 3, true, 14.0), 3, "tope")


func test_goal_word_grows() -> void:
	var a: String = CommentaryLogic.goal_word(0)
	var b: String = CommentaryLogic.goal_word(2)
	assert_gt(b.length(), a.length())
	assert_string_contains(CommentaryLogic.goal_word(3), "GOLA")


func test_pick_never_repeats() -> void:
	for last in 4:
		for r in [0.0, 0.3, 0.6, 0.99]:
			var i: int = CommentaryLogic.pick_index(4, last, r)
			assert_ne(i, last)
			assert_between(i, 0, 3)
	assert_eq(CommentaryLogic.pick_index(1, 0, 0.5), 0, "si hay una sola, se repite")
	assert_eq(CommentaryLogic.pick_index(0, -1, 0.5), -1)


func test_can_speak() -> void:
	assert_true(CommentaryLogic.can_speak(2, 1, 0.1, 3.0), "lo importante pisa")
	assert_false(CommentaryLogic.can_speak(1, 1, 0.5, 3.0), "espera el cooldown")
	assert_true(CommentaryLogic.can_speak(1, 1, 3.5, 3.0))
	assert_true(CommentaryLogic.can_speak(3, 3, 0.2, 3.0), "un gol pisa al saque")
	assert_false(CommentaryLogic.can_speak(2, 3, 0.2, 3.0), "lo menos importante no pisa al gol")


func test_fill() -> void:
	assert_eq(CommentaryLogic.fill("¡{name} la clavó!", {"name": "Tali"}), "¡Tali la clavó!")
