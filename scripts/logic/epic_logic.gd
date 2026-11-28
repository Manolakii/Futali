class_name EpicLogic
extends RefCounted
## ¿Esta patada merece cámara lenta épica? Funciones puras.


## Un tiro va "al arco o al palo" si cruza la línea de gol entre los palos (con
## un margen, para los que pegan en el palo) y por debajo del travesaño.
static func heads_to_goal(crossing: GoalkeeperLogic.Crossing, goal_half_width: float, goal_height: float, ball_diameter: float, margin: float) -> bool:
	if not crossing.valid:
		return false
	return absf(crossing.point.y) <= goal_half_width + margin \
		and crossing.height + ball_diameter <= goal_height + margin


## Jugada épica: una chilena que va al arco, o un bombazo (bien cargado o una
## volea) al arco o al palo, desde no muy lejos.
static func is_epic(kind: StringName, power: float, min_power: float, heads_to_goal_: bool, distance: float, max_distance: float) -> bool:
	if not heads_to_goal_ or distance > max_distance:
		return false
	match kind:
		&"chilena", &"volley":
			return true
		&"shot":
			return power >= min_power
	return false
