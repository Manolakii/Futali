class_name BallPhysics
extends RefCounted
## Física arcade de la pelota: posición en el piso + altura aparte.
## Funciones puras: reciben el estado y lo avanzan un paso.


class BallState:
	## Posición en el piso (x = largo, y = ancho).
	var position: Vector2 = Vector2.ZERO
	## Altura de la parte de abajo de la pelota sobre el piso.
	var height: float = 0.0
	var velocity: Vector2 = Vector2.ZERO
	var vertical_speed: float = 0.0
	## Efecto (comba): cuánto gira la dirección de la pelota, en radianes por segundo.
	var spin: float = 0.0

	func is_grounded() -> bool:
		return height <= 0.0 and vertical_speed == 0.0


class StepResult:
	## Velocidad de choque contra la pared más fuerte de este paso (0 si no chocó).
	var wall_impact: float = 0.0
	var wall_point: Vector2 = Vector2.ZERO
	var wall_normal: Vector2 = Vector2.ZERO
	## Velocidad vertical con la que picó en el piso (0 si no picó).
	var ground_impact: float = 0.0
	## -1 o 1 si la pelota está adentro de un arco, 0 si no.
	var goal_side: int = 0


static func step(s: BallState, dt: float, b: BallSettings, f: FieldSettings) -> StepResult:
	var r := StepResult.new()
	var diameter: float = b.radius * 2.0
	_step_vertical(s, dt, b, f, r)

	# Comba: la dirección va girando de a poco. Rodando, se pierde rápido.
	if s.spin != 0.0:
		s.velocity = s.velocity.rotated(s.spin * dt)
		var decay: float = b.ground_spin_decay if s.is_grounded() else b.air_spin_decay
		s.spin *= exp(-decay * dt)
		if absf(s.spin) < 0.01:
			s.spin = 0.0

	# Fricción del piso (solo rodando).
	if s.is_grounded():
		var speed: float = s.velocity.length()
		if speed > 0.0:
			var new_speed: float = maxf(0.0, speed - (b.ground_friction + b.ground_drag * speed) * dt)
			s.velocity *= new_speed / speed

	s.velocity = s.velocity.limit_length(b.max_speed)

	# Movimiento en sub-pasos, para que no atraviese los palos a mucha velocidad.
	var travel: float = s.velocity.length() * dt
	var steps: int = maxi(1, ceili(travel / (b.radius * 0.8)))
	var sub_dt: float = dt / float(steps)
	for i in steps:
		s.position += s.velocity * sub_dt
		var c := ArenaGeometry.resolve_circle(s.position, b.radius, s.height + diameter, f)
		s.position = c.position
		for j in c.normals.size():
			var n: Vector2 = c.normals[j]
			var vn: float = s.velocity.dot(n)
			if vn >= 0.0:
				continue
			var restitution: float = b.net_restitution if c.soft[j] else b.wall_restitution
			var tangent: Vector2 = s.velocity - n * vn
			s.velocity = tangent * b.wall_tangent_keep - n * vn * restitution
			s.spin = 0.0 # Al chocar pierde el efecto.
			if not c.soft[j] and -vn > r.wall_impact:
				r.wall_impact = -vn
				r.wall_point = s.position - n * b.radius
				r.wall_normal = n

	r.goal_side = ArenaGeometry.goal_side(s.position, b.radius, f)
	return r


static func _step_vertical(s: BallState, dt: float, b: BallSettings, f: FieldSettings, r: StepResult) -> void:
	if s.height > 0.0 or s.vertical_speed > 0.0:
		s.vertical_speed -= b.gravity * dt
		s.height += s.vertical_speed * dt
		s.velocity *= maxf(0.0, 1.0 - b.air_drag * dt)
		if s.height <= 0.0:
			s.height = 0.0
			var impact: float = -s.vertical_speed
			if impact > b.ground_bounce_min_speed:
				s.vertical_speed = impact * b.ground_restitution
				s.spin *= 0.5
				s.velocity *= b.ground_bounce_keep
				r.ground_impact = impact
			else:
				s.vertical_speed = 0.0

	# Techo invisible (o el techo del arco, si está adentro).
	var roof: float = f.ceiling_height
	if absf(s.position.x) > f.length * 0.5:
		roof = f.goal_height
	var diameter: float = b.radius * 2.0
	if s.height + diameter > roof:
		s.height = maxf(0.0, roof - diameter)
		if s.vertical_speed > 0.0:
			s.vertical_speed = -s.vertical_speed * b.ceiling_restitution
