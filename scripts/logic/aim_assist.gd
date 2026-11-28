class_name AimAssist
extends RefCounted
## Ayuda suave al apuntar. Función pura.


## Corrige `dir` hasta `max_deg` grados hacia el objetivo más cercano.
## `segments` son pares de puntos [a0, b0, a1, b1, ...]: cada par es un segmento
## (la boca de un arco); un punto solo (un compañero) es un segmento con a = b.
## Si ya apunta adentro de un segmento, no toca nada. Si está a más de
## `window_deg` de todos, tampoco: la ayuda es suave, no un autoapuntado.
static func assist(dir: Vector2, origin: Vector2, segments: Array[Vector2], max_deg: float, window_deg: float) -> Vector2:
	if dir.length_squared() < 1e-8 or segments.size() < 2:
		return dir
	var best: float = INF
	for i in range(0, segments.size() - 1, 2):
		var to_a: Vector2 = segments[i] - origin
		var to_b: Vector2 = segments[i + 1] - origin
		var ang_a: float = dir.angle_to(to_a)
		var ang_b: float = dir.angle_to(to_b)
		var in_front: bool = absf(ang_a) < PI * 0.5 and absf(ang_b) < PI * 0.5
		if in_front and signf(ang_a) * signf(ang_b) < 0.0:
			return dir # Ya apunta adentro.
		var closest: float = ang_a if absf(ang_a) < absf(ang_b) else ang_b
		if absf(closest) < absf(best):
			best = closest
	if absf(best) > deg_to_rad(window_deg):
		return dir
	var turn: float = signf(best) * minf(absf(best), deg_to_rad(max_deg))
	return dir.rotated(turn)
