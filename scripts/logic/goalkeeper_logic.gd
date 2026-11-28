class_name GoalkeeperLogic
extends RefCounted
## Cómo piensa el arquero (ARQUERO_IA.md). Funciones puras.

enum Save { CATCH, PARRY, REBOUND }


## Por dónde y cuándo la pelota cruza el plano x = line_x.
class Crossing:
	var valid: bool = false
	var time: float = 0.0
	var point: Vector2 = Vector2.ZERO
	var height: float = 0.0


static func predict_crossing(pos: Vector2, height: float, vel: Vector2, vertical_speed: float, line_x: float, gravity: float) -> Crossing:
	var c := Crossing.new()
	var dx: float = line_x - pos.x
	if absf(vel.x) < 0.01 or signf(dx) != signf(vel.x):
		return c
	c.valid = true
	c.time = dx / vel.x
	c.point = pos + vel * c.time
	if height > 0.0 or vertical_speed > 0.0:
		c.height = maxf(0.0, height + vertical_speed * c.time - 0.5 * gravity * c.time * c.time)
	return c


## Punto ideal: sobre la línea pelota → centro del arco, a `line_distance` de la línea de gol.
## `side` es el lado del arco (-1 o 1). `max_z` limita cuánto se corre de costado.
static func ideal_position(ball_pos: Vector2, goal_x: float, side: float, line_distance: float, max_z: float) -> Vector2:
	var x: float = goal_x - side * line_distance
	var to_goal: Vector2 = Vector2(goal_x, 0.0) - ball_pos
	var z: float = 0.0
	if absf(to_goal.x) > 0.01:
		var t: float = clampf((x - ball_pos.x) / to_goal.x, 0.0, 1.0)
		z = ball_pos.y + to_goal.y * t
	return Vector2(x, clampf(z, -max_z, max_z))


## Tiro cruzado: visto desde la pelota, el punto de llegada queda lejos de donde está el arquero.
static func is_cross_shot(ball_pos: Vector2, keeper_pos: Vector2, arrival: Vector2, cross_angle_deg: float) -> bool:
	var to_keeper: Vector2 = keeper_pos - ball_pos
	var to_arrival: Vector2 = arrival - ball_pos
	if to_keeper.length_squared() < 1e-6 or to_arrival.length_squared() < 1e-6:
		return false
	return rad_to_deg(absf(to_keeper.angle_to(to_arrival))) > cross_angle_deg


## reacción = base + extra por cruzado + extra por globo + otros extras (punto ciego, cansancio).
static func reaction_time(base: float, cross_extra: float, lob_extra: float, is_cross: bool, is_lob: bool, other_extra: float = 0.0) -> float:
	var t: float = base + other_extra
	if is_cross:
		t += cross_extra
	if is_lob:
		t += lob_extra
	return t


## ¿Llega? Lo que se mueve en el tiempo que le queda + lo que estira el cuerpo.
static func can_reach(keeper_z: float, target_z: float, target_height: float, time_available: float, lateral_speed: float, reach: float, height_reach: float) -> bool:
	if target_height > height_reach:
		return false
	var needed: float = absf(target_z - keeper_z) - reach
	return needed <= lateral_speed * maxf(0.0, time_available)


## Qué pasa cuando la toca, según lo fuerte que viene.
static func save_outcome(speed: float, catch_max_speed: float, parry_max_speed: float) -> Save:
	if speed < catch_max_speed:
		return Save.CATCH
	if speed < parry_max_speed:
		return Save.PARRY
	return Save.REBOUND


## Índice del compañero más libre (el que tiene menos rivales cerca). -1 si no hay.
## Si empatan, el más adelantado (más lejos del propio arco).
static func freest_teammate(mates: Array[Vector2], rivals: Array[Vector2], marking_radius: float, own_goal_x: float) -> int:
	var best: int = -1
	var best_marks: int = 0
	var best_advance: float = 0.0
	for i in mates.size():
		var marks: int = 0
		for r: Vector2 in rivals:
			if r.distance_to(mates[i]) < marking_radius:
				marks += 1
		var advance: float = absf(mates[i].x - own_goal_x)
		if best < 0 or marks < best_marks or (marks == best_marks and advance > best_advance):
			best = i
			best_marks = marks
			best_advance = advance
	return best
