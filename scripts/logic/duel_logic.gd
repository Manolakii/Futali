class_name DuelLogic
extends RefCounted
## Reglas de la pelota peleada (PERSONAJES.md, "Choques y robos"). Funciones puras.

## Resultados de first_tackle_contact.
const TACKLE_NONE := -2
const TACKLE_BALL := -1


## Puntaje para desempatar una pelota dividida (cuando dos la tocan casi juntos).
## `proximity_share` del puntaje (0,7) es estar cerca y mirando hacia la pelota;
## el resto (0,3) es el peso.
static func contest_score(distance: float, facing: Vector2, to_ball: Vector2, weight: float, max_weight: float, control_radius: float, proximity_share: float) -> float:
	var closeness: float = 1.0 - clampf(distance / maxf(0.001, control_radius), 0.0, 1.0)
	var orientation: float = 1.0
	if to_ball.length_squared() > 1e-8 and facing.length_squared() > 1e-8:
		orientation = (facing.normalized().dot(to_ball.normalized()) + 1.0) * 0.5
	var proximity: float = (closeness + orientation) * 0.5
	var weight_score: float = weight / max_weight if max_weight > 0.0 else 1.0
	return proximity_share * proximity + (1.0 - proximity_share) * weight_score


## Índice del puntaje más alto (-1 si no hay).
static func best_index(scores: Array[float]) -> int:
	var best: int = -1
	for i in scores.size():
		if best < 0 or scores[i] > scores[best]:
			best = i
	return best


## Qué toca primero una barrida: la pelota (TACKLE_BALL), un jugador (su índice)
## o nada (TACKLE_NONE). Si toca varias cosas en el mismo instante, gana la más
## cercana al pie; si empatan, la pelota.
static func first_tackle_contact(ball_hit: bool, ball_distance: float, victim_hit: Array[bool], victim_distance: Array[float]) -> int:
	var result: int = TACKLE_BALL if ball_hit else TACKLE_NONE
	var best: float = ball_distance if ball_hit else INF
	for i in victim_hit.size():
		if victim_hit[i] and victim_distance[i] < best:
			best = victim_distance[i]
			result = i
	return result
