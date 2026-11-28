class_name ArenaGeometry
extends RefCounted
## Geometría de la cancha en 2D: x es el largo (los arcos están en x = ±largo/2)
## e y es el ancho (en 3D pasa a ser z). Funciones puras, sin nodos.


## Resultado de acomodar un círculo adentro de la cancha.
class Contact:
	var position: Vector2 = Vector2.ZERO
	## Normales de las paredes tocadas, apuntando hacia adentro.
	var normals: Array[Vector2] = []
	## true si esa pared es la red del arco (rebota poco).
	var soft: Array[bool] = []

	func add(normal: Vector2, is_soft: bool) -> void:
		normals.append(normal)
		soft.append(is_soft)


## Acomoda un círculo de radio `radius` para que no atraviese paredes ni palos.
## `top_height` es la altura del punto más alto del objeto: si pasa por debajo del
## travesaño, puede entrar al arco. Para los jugadores se usa INF (no entran).
static func resolve_circle(pos: Vector2, radius: float, top_height: float, f: FieldSettings) -> Contact:
	var c := Contact.new()
	var hl: float = f.length * 0.5
	var hw: float = f.width * 0.5
	var ghw: float = f.goal_width * 0.5
	var p: Vector2 = pos

	var fits_mouth: bool = top_height <= f.goal_height and absf(p.y) < ghw
	if absf(p.x) > hl and fits_mouth:
		# Adentro del arco: laterales y red del fondo.
		var side: float = signf(p.x)
		var max_y: float = maxf(0.0, ghw - radius)
		if absf(p.y) > max_y:
			var sy: float = signf(p.y)
			p.y = sy * max_y
			c.add(Vector2(0.0, -sy), true)
		var max_x: float = hl + f.goal_depth - radius
		if absf(p.x) > max_x:
			p.x = side * max_x
			c.add(Vector2(-side, 0.0), true)
	elif fits_mouth:
		pass # Boca del arco: no hay pared, puede entrar.
	else:
		p = _resolve_rounded_rect(p, radius, hl, hw, f.corner_radius, c)

	# Palos: círculos en las cuatro esquinas de las bocas.
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var post := Vector2(sx * hl, sy * ghw)
			var d: Vector2 = p - post
			var min_d: float = radius + f.post_radius
			if d.length_squared() < min_d * min_d:
				var n: Vector2 = d.normalized() if d.length_squared() > 1e-10 else Vector2(-sx, 0.0)
				p = post + n * min_d
				c.add(n, false)

	c.position = p
	return c


## Rectángulo con esquinas redondeadas = rectángulo chico "inflado" por el radio de esquina.
static func _resolve_rounded_rect(p: Vector2, radius: float, hl: float, hw: float, corner: float, c: Contact) -> Vector2:
	var cr: float = clampf(corner, radius, minf(hl, hw))
	var core := Vector2(hl - cr, hw - cr)
	var q: Vector2 = p.clamp(-core, core)
	var d: Vector2 = p - q
	var limit: float = cr - radius
	var dl: float = d.length()
	if dl > limit and dl > 1e-6:
		var outward: Vector2 = d / dl
		c.add(-outward, false)
		return q + outward * limit
	return p


## Lado del arco donde entró la pelota (-1 izquierda, 1 derecha) o 0 si no fue gol.
## Es gol cuando la pelota pasó entera la línea.
static func goal_side(pos: Vector2, ball_radius: float, f: FieldSettings) -> int:
	if absf(pos.x) > f.length * 0.5 + ball_radius and absf(pos.y) < f.goal_width * 0.5:
		return int(signf(pos.x))
	return 0
