class_name KickLogic
extends RefCounted
## Cálculos de las patadas. Funciones puras.


class ShotResult:
	var speed: float = 0.0
	## Velocidad hacia arriba con la que sale.
	var lift: float = 0.0
	## Desvío en grados (solo si se pasó de carga).
	var deviation_deg: float = 0.0
	var overcharged: bool = false


## Cuánto está cargado el tiro, de 0 a 1.
static func charge_ratio(charge_time: float, s: PlayerBaseStats) -> float:
	var span: float = maxf(0.001, s.charge_full_time - s.charge_tap_time)
	return clampf((charge_time - s.charge_tap_time) / span, 0.0, 1.0)


static func is_overcharged(charge_time: float, s: PlayerBaseStats) -> bool:
	return charge_time > s.overcharge_time


class CurveShot:
	## Dirección en la que sale (abierta).
	var launch: Vector2 = Vector2.ZERO
	## Efecto en rad/s para que se cierre hacia el objetivo.
	var spin: float = 0.0


## Tiro con comba: sale abierto `curve_deg` grados y gira de a poco para llegar a
## `target`. Se abre hacia el lado contrario al centro del arco y se cierra hacia
## adentro (la clásica al segundo palo). Con giro constante, el ángulo inicial es la
## mitad del giro total, así que spin = 2 · ángulo / tiempo de vuelo.
static func curve_shot(origin: Vector2, target: Vector2, goal_center: Vector2, speed: float, curve_deg: float) -> CurveShot:
	var res := CurveShot.new()
	var to_target: Vector2 = target - origin
	var aim: Vector2 = to_target.normalized()
	if aim == Vector2.ZERO or speed <= 0.0 or curve_deg <= 0.0:
		res.launch = aim
		return res
	var to_center: Vector2 = goal_center - origin
	var bend: float = signf(aim.angle_to(to_center))
	if bend == 0.0:
		bend = 1.0
	var theta: float = deg_to_rad(curve_deg)
	var flight_time: float = to_target.length() / speed
	res.launch = aim.rotated(-bend * theta)
	res.spin = bend * 2.0 * theta / maxf(0.05, flight_time)
	return res


## ¿Esta patada es "de primera"? La pelota la pateó último un compañero, hace poco,
## y el que patea no la controló (o la controló menos que `window`).
static func is_one_touch(passer_is_teammate: bool, time_since_pass: float, max_flight: float, controlled_for: float, window: float) -> bool:
	return passer_is_teammate and time_since_pass <= max_flight and controlled_for <= window


## Multiplicador de potencia según cuántos toques de primera van encadenados.
static func one_touch_power(links: int, per_link: float, max_links: int) -> float:
	return 1.0 + per_link * clampi(links, 0, max_links)


## En el saque del medio la pelota no puede ir para adelante: si apuntás hacia el
## arco rival, sale espejada hacia atrás. Al costado sí se puede.
static func kickoff_direction(aim: Vector2, attack_side: float) -> Vector2:
	var out: Vector2 = aim
	if out.x * attack_side > 0.0:
		out.x = -out.x
	if out.length_squared() < 1e-8:
		out = Vector2(-attack_side, 0.0)
	return out.normalized()


## Tiro según cuánto tiempo se mantuvo apretado.
## Si se pasa de carga, sale alto y torcido hacia un lado al azar.
static func shot_from_charge(charge_time: float, s: PlayerBaseStats, rng: RandomNumberGenerator) -> ShotResult:
	var res := ShotResult.new()
	res.speed = lerpf(s.shot_speed, s.charged_shot_max_speed, charge_ratio(charge_time, s))
	if is_overcharged(charge_time, s):
		res.overcharged = true
		res.lift = s.overcharge_lift
		var side: float = 1.0 if rng.randf() < 0.5 else -1.0
		res.deviation_deg = side * rng.randf_range(s.overcharge_deviation_deg * 0.5, s.overcharge_deviation_deg)
	return res
