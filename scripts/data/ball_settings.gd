class_name BallSettings
extends Resource
## Física de la pelota. Los valores reales están en data/ball.tres.

@export_group("Pelota")
@export_range(0.05, 0.6, 0.01) var radius: float
@export_range(0.0, 60.0, 0.5) var max_speed: float
@export_group("Aire")
@export_range(1.0, 40.0, 0.5) var gravity: float
@export_range(0.0, 2.0, 0.01) var air_drag: float
@export_range(0.0, 1.0, 0.01) var ceiling_restitution: float
@export_group("Piso")
## Frenado fijo rodando, en m/s².
@export_range(0.0, 20.0, 0.1) var ground_friction: float
## Frenado proporcional a la velocidad, por segundo.
@export_range(0.0, 2.0, 0.01) var ground_drag: float
@export_range(0.0, 1.0, 0.01) var ground_restitution: float
## Por debajo de esta velocidad vertical deja de picar.
@export_range(0.0, 10.0, 0.1) var ground_bounce_min_speed: float
## Cuánta velocidad horizontal conserva en cada pique.
@export_range(0.0, 1.0, 0.01) var ground_bounce_keep: float
@export_group("Efecto")
## Cuánto efecto pierde por segundo en el aire y rodando.
@export_range(0.0, 10.0, 0.05) var air_spin_decay: float
@export_range(0.0, 20.0, 0.1) var ground_spin_decay: float
@export_group("Paredes")
@export_range(0.0, 1.0, 0.01) var wall_restitution: float
@export_range(0.0, 1.0, 0.01) var wall_tangent_keep: float
@export_range(0.0, 1.0, 0.01) var net_restitution: float
