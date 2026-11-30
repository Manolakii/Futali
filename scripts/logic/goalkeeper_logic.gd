class_name GoalkeeperLogic
extends RefCounted
## Cómo piensa el arquero (ARQUERO_IA.md). Funciones puras.

## CLEAR = el Panzazo de Champaka: la despeja de panza, lejos y para adelante.
enum Save { CATCH, PARRY, REBOUND, CLEAR }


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


## Como predict_crossing, pero con comba: la dirección gira `spin` rad/s.
## Se calcula paso a paso (sin comba, da lo mismo que predict_crossing).
static func predict_crossing_curved(pos: Vector2, height: float, vel: Vector2, vertical_speed: float, spin: float, line_x: float, gravity: float, max_time: float = 2.5) -> Crossing:
	if absf(spin) < 0.001:
		return predict_crossing(pos, height, vel, vertical_speed, line_x, gravity)
	var c := Crossing.new()
	var p: Vector2 = pos
	var v: Vector2 = vel
	var dt: float = 1.0 / 120.0
	var t: float = 0.0
	var side: float = signf(line_x - pos.x)
	while t < max_time:
		var next: Vector2 = p + v * dt
		if signf(line_x - next.x) != side:
			var frac: float = (line_x - p.x) / maxf(1e-6, next.x - p.x)
			c.valid = true
			c.time = t + dt * frac
			c.point = p.lerp(next, frac)
			if height > 0.0 or vertical_speed > 0.0:
				c.height = maxf(0.0, height + vertical_speed * c.time - 0.5 * gravity * c.time * c.time)
			return c
		p = next
		v = v.rotated(spin * dt)
		t += dt
	return c


## Punto ideal: sobre la línea pelota → centro del arco, a `line_distance` de la línea de gol.
## `side` es el lado del arco (-1 o 1). `max_z` limita cuánto se corre de costado
## (no conviene que pase el palo). Si la pelota está cerca de la línea de fondo,
## se pega a la línea para tapar el primer palo.
static func ideal_position(ball_pos: Vector2, goal_x: float, side: float, line_distance: float, max_z: float, near_line_depth: float = 0.0) -> Vector2:
	var depth: float = absf(goal_x - ball_pos.x)
	var dist: float = line_distance
	if near_line_depth > 0.0:
		dist = line_distance * clampf(depth / near_line_depth, 0.25, 1.0)
	var x: float = goal_x - side * dist
	var to_goal: Vector2 = Vector2(goal_x, 0.0) - ball_pos
	var z: float = 0.0
	if absf(to_goal.x) > 0.01:
		var t: float = clampf((x - ball_pos.x) / to_goal.x, 0.0, 1.0)
		z = ball_pos.y + to_goal.y * t
	return Vector2(x, clampf(z, -max_z, max_z))


## Cuánto sale a achicar: una fracción de la distancia a la pelota, entre su
## lugar de siempre y el máximo (el borde del área chica, más o menos).
static func rush_out_distance(ball_distance: float, fraction: float, min_out: float, max_out: float) -> float:
	return clampf(ball_distance * fraction, min_out, max_out)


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


## Distancia del punto `p` al segmento a-b (por dónde pasó la pelota en un paso).
static func distance_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var len_sq: float = ab.length_squared()
	if len_sq < 1e-10:
		return p.distance_to(a)
	var t: float = clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
	return p.distance_to(a + ab * t)


## Alcance de costado según la altura de la pelota: arriba, estirado, llega menos
## (por eso el colocado al ángulo es un arma).
static func reach_at_height(reach: float, ball_height: float, high_height: float, high_mult: float) -> float:
	return reach * high_mult if ball_height > high_height else reach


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


# --- Personalidad (Fase 5) ---

## ¿El punto cae del lado ciego? `blind_sign`: 1 = tuerto del ojo izquierdo,
## -1 = del derecho, 0 = ve bien. El arquero mira hacia la cancha (hacia -side en x),
## así que su izquierda queda hacia z * side > 0.
static func is_blind_side(target_z: float, keeper_z: float, side: float, blind_sign: float) -> bool:
	if blind_sign == 0.0:
		return false
	return (target_z - keeper_z) * side * blind_sign > 0.0


## Panzazo: rasante y fuerte, la despeja de panza (si el arquero lo tiene).
static func is_belly_clear(speed: float, height: float, min_speed: float, max_height: float) -> bool:
	return min_speed > 0.0 and speed >= min_speed and height <= max_height


## Cansancio: sube con cada tiro (hasta el tope) y baja con el tiempo.
static func fatigue_after_shot(fatigue: float, per_shot: float, max_fatigue: float) -> float:
	return minf(max_fatigue, fatigue + per_shot)


static func fatigue_recover(fatigue: float, per_second: float, dt: float) -> float:
	return maxf(0.0, fatigue - per_second * dt)


## Cuánto tarda de más por el cansancio: un extra por cada escalón (25), con tope.
static func fatigue_reaction_extra(fatigue: float, step: float, per_step: float, max_extra: float) -> float:
	if step <= 0.0:
		return 0.0
	return minf(max_extra, floorf(fatigue / step) * per_step)


## Probabilidad de mandarse un moco: la base, más un poco por cada escalón de cansancio.
static func blunder_chance(base: float, fatigue: float, step: float, per_step: float) -> float:
	if step <= 0.0:
		return base
	return clampf(base + floorf(fatigue / step) * per_step, 0.0, 1.0)


## Como mucho un error cada `cooldown` segundos (`last` < 0 = nunca se equivocó).
static func blunder_allowed(now: float, last: float, cooldown: float) -> bool:
	return last < 0.0 or now - last >= cooldown
