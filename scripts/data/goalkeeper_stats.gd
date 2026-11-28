class_name GoalkeeperStats
extends Resource
## Números de un arquero (ARQUERO_IA.md). Los valores reales están en data/goalkeepers/.

@export var id: StringName
@export var display_name: String
@export_group("Cuerpo")
@export_range(0.2, 1.5, 0.01) var body_radius: float
@export_range(1.0, 3.5, 0.05) var body_height: float
@export_group("Ubicarse")
## Metros delante de la línea de gol.
@export_range(0.0, 4.0, 0.05) var line_distance: float
## m/s moviéndose de costado en el arco.
@export_range(0.5, 15.0, 0.1) var lateral_speed: float
## m/s al salir (0 si no sale). Se usa en la Fase 5.
@export_range(0.0, 15.0, 0.1) var rush_speed: float
@export_group("Atajar")
## Hasta dónde llega de costado al tirarse, desde el centro del cuerpo.
@export_range(0.2, 4.0, 0.05) var dive_reach: float
## Hasta qué altura llega.
@export_range(0.5, 4.0, 0.05) var height_reach: float
@export_range(0.0, 1.0, 0.01) var reaction_base: float
@export_range(0.0, 1.0, 0.01) var reaction_cross_extra: float
@export_range(0.0, 1.0, 0.01) var reaction_lob_extra: float
## Se usa en la Fase 5 (Pipo).
@export_range(0.0, 1.0, 0.01) var blind_side_extra: float
@export_range(0.1, 1.0, 0.01) var blind_side_reach_mult: float
@export_range(0.0, 3.0, 0.05) var ground_time: float
## Por debajo de esta velocidad la atrapa.
@export_range(0.0, 60.0, 0.5) var catch_max_speed: float
## Por debajo de esta, la desvía; por arriba, rebota al frente.
@export_range(0.0, 60.0, 0.5) var parry_max_speed: float
## Se usa en la Fase 5.
@export_range(0.0, 1.0, 0.01) var blunder_chance: float
