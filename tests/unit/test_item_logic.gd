extends GutTest
## Tests de los objetos.


func test_award_only_to_losing_or_tied() -> void:
	assert_true(ItemLogic.should_award(0, 2, true, false), "va perdiendo")
	assert_true(ItemLogic.should_award(1, 1, true, false), "empatado (si está prendido)")
	assert_false(ItemLogic.should_award(1, 1, false, false), "empatado (si está apagado)")
	assert_false(ItemLogic.should_award(3, 1, true, false), "va ganando: nada")
	assert_false(ItemLogic.should_award(0, 2, true, true), "ya tiene uno")


func test_pick_is_one_of_three() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var seen := {}
	for i in 60:
		seen[ItemLogic.pick(rng)] = true
	assert_eq(seen.size(), 3)


func test_target_in_sight() -> void:
	var targets: Array[Vector2] = [Vector2(8.0, 1.0)]
	assert_true(ItemLogic.target_in_sight(Vector2.ZERO, Vector2.RIGHT, targets, 14.0, 15.0))
	assert_false(ItemLogic.target_in_sight(Vector2.ZERO, Vector2.UP, targets, 14.0, 15.0), "mira para otro lado")
	assert_false(ItemLogic.target_in_sight(Vector2.ZERO, Vector2.RIGHT, targets, 5.0, 15.0), "muy lejos")
