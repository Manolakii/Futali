class_name MovementLogic
extends RefCounted
## Movimiento de los jugadores. Funciones puras.


## Lleva la velocidad hacia la buscada. Frena con `decel` (más fuerte) cuando
## soltás el stick o vas para el otro lado, así frenar se siente firme.
static func approach_velocity(vel: Vector2, target: Vector2, accel: float, decel: float, dt: float) -> Vector2:
	var braking: bool = target.length_squared() < vel.length_squared() or target.dot(vel) < 0.0
	var rate: float = decel if braking else accel
	return vel.move_toward(target, rate * dt)


## Gira `facing` hacia `desired` como mucho `max_deg_per_s` grados por segundo.
static func rotate_toward(facing: Vector2, desired: Vector2, max_deg_per_s: float, dt: float) -> Vector2:
	if desired.length_squared() < 1e-8:
		return facing
	var ang: float = facing.angle_to(desired)
	var step: float = deg_to_rad(max_deg_per_s) * dt
	return facing.rotated(clampf(ang, -step, step)).normalized()


## Stamina del sprint: baja mientras corrés y se recarga un rato después de soltar.
static func step_stamina(stamina: float, sprinting: bool, time_since_sprint: float, s: PlayerBaseStats, dt: float) -> float:
	if sprinting:
		return maxf(0.0, stamina - s.sprint_drain * dt)
	if time_since_sprint >= s.stamina_regen_delay:
		return minf(s.stamina_max, stamina + s.stamina_regen * dt)
	return stamina
