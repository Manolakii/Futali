class_name FieldSettings
extends Resource
## Medidas de la cancha, en metros. Los valores reales están en data/field.tres.

@export_group("Cancha")
@export_range(10.0, 60.0, 0.5) var length: float
@export_range(8.0, 40.0, 0.5) var width: float
@export_range(0.0, 6.0, 0.1) var corner_radius: float
@export_range(2.0, 15.0, 0.5) var ceiling_height: float
@export_range(0.2, 3.0, 0.1) var wall_visual_height: float
@export_group("Arcos")
@export_range(1.0, 10.0, 0.1) var goal_width: float
@export_range(0.5, 4.0, 0.1) var goal_height: float
@export_range(0.5, 4.0, 0.1) var goal_depth: float
@export_range(0.02, 0.3, 0.01) var post_radius: float
@export_range(0.0, 5.0, 0.1) var goal_reset_delay: float
@export_group("Jugadores")
## Dónde arranca cada jugador (P1, P2, P3, P4), en metros (x = largo, y = ancho).
@export var spawn_points: PackedVector2Array
