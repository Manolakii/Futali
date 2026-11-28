class_name SuperShotLogic
extends RefCounted
## El minijuego del súper tiro. Funciones puras.

enum Grade { PERFECT, GOOD, MISS }


## Posición del cursor (0 a 1) que va y viene: 0 → 1 → 0 en `period` segundos.
static func cursor(elapsed: float, period: float) -> float:
	var phase: float = fposmod(elapsed / maxf(0.01, period), 1.0)
	return phase * 2.0 if phase < 0.5 else (1.0 - phase) * 2.0


## Qué tan bien lo soltó: perfecto (súper tiro), bueno (tiro cargado) o mal.
static func grade(cursor_pos: float, sweet: float, perfect_half_width: float, good_half_width: float) -> Grade:
	var d: float = absf(cursor_pos - sweet)
	if d <= perfect_half_width:
		return Grade.PERFECT
	if d <= good_half_width:
		return Grade.GOOD
	return Grade.MISS


## ¿Está lo bastante cerca del arco rival?
static func in_zone(pos: Vector2, goal_x: float, zone_distance: float) -> bool:
	return pos.distance_to(Vector2(goal_x, 0.0)) <= zone_distance
