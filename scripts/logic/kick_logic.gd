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
