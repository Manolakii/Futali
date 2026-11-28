class_name AiLogic
extends RefCounted
## Decisiones del jugador de campo IA. Funciones puras.


## El que tiene que ir a buscar la pelota: el más cercano del equipo.
## Devuelve el índice en `mates` (posiciones de los del equipo, incluido él).
static func chaser_index(mates: Array[Vector2], ball: Vector2) -> int:
	var best: int = -1
	var best_d: float = INF
	for i in mates.size():
		var d: float = mates[i].distance_to(ball)
		if d < best_d:
			best_d = d
			best = i
	return best


## Adónde ir para llegar a una pelota que se mueve (un poco adelante de ella).
static func intercept_point(ball_pos: Vector2, ball_vel: Vector2, runner_pos: Vector2, runner_speed: float) -> Vector2:
	var t: float = ball_pos.distance_to(runner_pos) / maxf(1.0, runner_speed)
	return ball_pos + ball_vel * clampf(t, 0.0, 1.0)


## ¿El pasillo de `from` a `to` está libre de rivales?
static func lane_open(from: Vector2, to: Vector2, rivals: Array[Vector2], width: float) -> bool:
	for r: Vector2 in rivals:
		if GoalkeeperLogic.distance_to_segment(r, from, to) < width:
			return false
	return true


## Dónde se ofrece el compañero del que lleva la pelota: adelante y del otro costado.
static func support_spot(carrier: Vector2, attack_side: float, ahead: float, side: float, half_length: float, half_width: float) -> Vector2:
	var lateral: float = -signf(carrier.y) * side if absf(carrier.y) > 0.5 else side
	var spot := Vector2(carrier.x + attack_side * ahead, carrier.y + lateral)
	spot.x = clampf(spot.x, -half_length + 2.0, half_length - 2.0)
	spot.y = clampf(spot.y, -half_width + 1.5, half_width - 1.5)
	return spot


## Mejor lugar para ofrecerse al que lleva la pelota: prueba varios puntos adelante
## y a los costados y se queda con el más libre (pasillo limpio, lejos de rivales,
## un poco más adelante, y sin cambiar mucho de lo que venía haciendo).
static func best_support_spot(carrier: Vector2, me: Vector2, attack_side: float, rivals: Array[Vector2], lane_width: float, half_length: float, half_width: float, keeper_depth: float, keeper_half_width: float = 3.5) -> Vector2:
	var best := Vector2.ZERO
	var best_score: float = -INF
	for ahead: float in [2.5, 5.0, 8.0]:
		for side: float in [-5.0, -2.5, 2.5, 5.0]:
			var spot := Vector2(carrier.x + attack_side * ahead, carrier.y + side)
			# Ni pegado a las paredes ni metido en el área chica (a los costados
			# del área sí puede ir más al fondo, para el centro).
			spot.y = clampf(spot.y, -half_width + 1.5, half_width - 1.5)
			var depth: float = keeper_depth if absf(spot.y) < keeper_half_width + 0.5 else 1.5
			spot.x = clampf(spot.x, -half_length + depth, half_length - depth)
			var nearest: float = 6.0
			for r: Vector2 in rivals:
				nearest = minf(nearest, r.distance_to(spot))
			var score: float = nearest
			if lane_open(carrier, spot, rivals, lane_width):
				score += 3.0
			score += ahead * 0.15
			score -= me.distance_to(spot) * 0.12
			# Lejos del que la lleva (si no, lo "presiona" en vez de ofrecerse).
			var gap: float = spot.distance_to(carrier)
			if gap < 4.0:
				score -= (4.0 - gap) * 1.5
			# Que para llegar no tenga que cruzarse por delante del que la lleva.
			if GoalkeeperLogic.distance_to_segment(carrier, me, spot) < 1.5:
				score -= 2.5
			if score > best_score:
				best_score = score
				best = spot
	return best


## ¿El compañero está en zona de centro? (cerca del fondo y abierto por un costado)
static func in_cross_zone(carrier: Vector2, goal_x: float, attack_side: float, depth: float, goal_half_width: float) -> bool:
	return (goal_x - carrier.x) * attack_side < depth and absf(carrier.y) > goal_half_width + 0.5


## Adónde ir a buscar el centro: primer palo, segundo palo o punto penal.
## Devuelve los tres lugares (en ese orden) según de qué lado está el que centra.
static func box_run_spots(carrier: Vector2, goal_x: float, attack_side: float, near_depth: float, far_depth: float, penalty_depth: float) -> Array[Vector2]:
	var side: float = signf(carrier.y) if carrier.y != 0.0 else 1.0
	var spots: Array[Vector2] = [
		Vector2(goal_x - attack_side * near_depth, side * 1.6),
		Vector2(goal_x - attack_side * far_depth, -side * 2.0),
		Vector2(goal_x - attack_side * penalty_depth, -side * 0.5),
	]
	return spots


## El lugar con menos marca (el rival más cercano, más lejos). Para no cambiar de
## idea a cada rato, sigue con `current` salvo que otro esté claramente más libre.
static func pick_freest(spots: Array[Vector2], rivals: Array[Vector2], current: int, hysteresis: float) -> int:
	var best: int = 0
	var best_free: float = -INF
	var frees: Array[float] = []
	for i in spots.size():
		var free: float = 20.0
		for r: Vector2 in rivals:
			free = minf(free, r.distance_to(spots[i]))
		frees.append(free)
		if free > best_free:
			best_free = free
			best = i
	if current >= 0 and current < spots.size() and frees[current] + hysteresis >= best_free:
		return current
	return best


## Dónde se para para defender: entre la pelota y su arco, a `fraction` del camino.
static func cover_spot(ball: Vector2, own_goal: Vector2, fraction: float) -> Vector2:
	return own_goal.lerp(ball, clampf(fraction, 0.0, 1.0))


## Punto al que apunta un tiro: el palo más lejos del arquero (o al azar si está al medio).
static func shot_target(goal_x: float, keeper_z: float, goal_half_width: float, margin: float) -> Vector2:
	var side: float = -signf(keeper_z) if absf(keeper_z) > 0.2 else 1.0
	return Vector2(goal_x, side * maxf(0.0, goal_half_width - margin))
