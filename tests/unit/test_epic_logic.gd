extends GutTest
## Tests de cuándo una jugada es épica (cámara lenta).


func _crossing(y: float, h: float, valid: bool = true) -> GoalkeeperLogic.Crossing:
	var c := GoalkeeperLogic.Crossing.new()
	c.valid = valid
	c.point = Vector2(15.0, y)
	c.height = h
	return c


func test_heads_to_goal() -> void:
	assert_true(EpicLogic.heads_to_goal(_crossing(2.0, 0.5), 3.0, 2.2, 0.44, 0.6))
	assert_true(EpicLogic.heads_to_goal(_crossing(3.4, 0.5), 3.0, 2.2, 0.44, 0.6), "al palo cuenta")
	assert_false(EpicLogic.heads_to_goal(_crossing(5.0, 0.5), 3.0, 2.2, 0.44, 0.6), "afuera")
	assert_false(EpicLogic.heads_to_goal(_crossing(0.0, 3.0), 3.0, 2.2, 0.44, 0.6), "por arriba del travesaño")
	assert_false(EpicLogic.heads_to_goal(_crossing(0.0, 0.5, false), 3.0, 2.2, 0.44, 0.6), "va para el otro lado")


func test_is_epic() -> void:
	assert_true(EpicLogic.is_epic(&"chilena", 0.0, 0.75, true, 10.0, 18.0))
	assert_true(EpicLogic.is_epic(&"shot", 0.9, 0.75, true, 10.0, 18.0), "bombazo al arco")
	assert_false(EpicLogic.is_epic(&"shot", 0.3, 0.75, true, 10.0, 18.0), "tiro flojo")
	assert_false(EpicLogic.is_epic(&"shot", 1.0, 0.75, false, 10.0, 18.0), "bombazo afuera")
	assert_false(EpicLogic.is_epic(&"shot", 1.0, 0.75, true, 25.0, 18.0), "desde muy lejos")
	assert_false(EpicLogic.is_epic(&"pass", 1.0, 0.75, true, 5.0, 18.0))
