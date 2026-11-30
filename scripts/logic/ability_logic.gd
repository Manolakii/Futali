class_name AbilityLogic
extends RefCounted
## Las habilidades de los personajes (PERSONAJES.md): cooldown, cuándo se pueden
## usar, qué tiro sale en el Tiro de mercenario, la Furia y la pared de Stewie.
## Funciones puras.

const CANNON := &"cannon"
const CURVE := &"curve"
const CHIP := &"chip"


## Se puede usar si no está en cooldown ni activa, y (si la necesita) con la pelota al pie.
static func can_activate(cooldown_left: float, active: bool, needs_ball: bool, has_ball: bool) -> bool:
	if cooldown_left > 0.0 or active:
		return false
	return has_ball or not needs_ball


## Cuánto del cooldown ya se recargó (0 = recién usada, 1 = lista).
static func ready_ratio(cooldown_left: float, cooldown: float) -> float:
	if cooldown <= 0.0:
		return 1.0
	return clampf(1.0 - cooldown_left / cooldown, 0.0, 1.0)


## Tiro de mercenario: lejos, cañonazo; a media distancia, comba; cerca, picada.
static func mercenary_mode(distance_to_goal: float, near: float, far: float) -> StringName:
	if distance_to_goal > far:
		return CANNON
	if distance_to_goal >= near:
		return CURVE
	return CHIP


## Multiplicador de un stat: el normal del personaje, o el de la Furia mientras dura
## (si la Furia no lo cambia, `fury_value` es 0).
static func stat_mult(normal: float, fury_value: float, fury_active: bool) -> float:
	if fury_active and fury_value > 0.0:
		return fury_value
	return normal


## Pelota dividida con alguien en Furia: gana el primero que esté en Furia (-1 = nadie).
static func fury_winner(in_fury: Array[bool]) -> int:
	for i in in_fury.size():
		if in_fury[i]:
			return i
	return -1


## Para dónde sale corriendo Stewie: en diagonal hacia adelante, hacia el medio de la cancha.
static func helper_run_direction(pos: Vector2, attack_side: float, diagonal: float) -> Vector2:
	var toward_center: float = -signf(pos.y) if absf(pos.y) > 0.5 else 1.0
	return Vector2(attack_side, toward_center * diagonal).normalized()


## La pared: Stewie la devuelve de primera adonde va a estar Uwey.
static func wall_return_target(uwey_pos: Vector2, uwey_velocity: Vector2, lead_time: float) -> Vector2:
	return uwey_pos + uwey_velocity * lead_time
