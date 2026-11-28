class_name ItemLogic
extends RefCounted
## Reglas de los objetos. Funciones puras.

const SPORES := &"spores"
const SCRAP := &"scrap"
const CAN := &"can"
const ALL: Array[StringName] = [SPORES, SCRAP, CAN]
const NAMES: Dictionary = {SPORES: "Esporas", SCRAP: "Chatarra", CAN: "Lata"}


## ¿Le toca objeto al que recibió el golpe? Solo si su equipo va perdiendo
## (o empatado, si `when_tied`), y si no tiene ya uno.
static func should_award(own_score: int, rival_score: int, when_tied: bool, already_has: bool) -> bool:
	if already_has:
		return false
	if own_score < rival_score:
		return true
	return when_tied and own_score == rival_score


static func pick(rng: RandomNumberGenerator) -> StringName:
	return ALL[rng.randi_range(0, ALL.size() - 1)]


static func display_name(item: StringName) -> String:
	return NAMES.get(item, "")


## ¿Hay un rival en la mira? (para que la IA tire la lata)
static func target_in_sight(origin: Vector2, facing: Vector2, targets: Array[Vector2], max_range: float, max_angle_deg: float) -> bool:
	for t: Vector2 in targets:
		var to: Vector2 = t - origin
		if to.length() <= max_range and rad_to_deg(absf(facing.angle_to(to))) <= max_angle_deg:
			return true
	return false
