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
## m/s al salir (0 si no sale).
@export_range(0.0, 15.0, 0.1) var rush_speed: float
@export_group("Salir")
## Sale a achicar si un rival con pelota está a menos de esto del centro del arco...
@export_range(0.0, 15.0, 0.25) var rush_trigger_distance: float
## ...una fracción de la distancia a la pelota (sale de a poco)...
@export_range(0.0, 1.0, 0.05) var rush_fraction: float
## ...sin alejarse más que esto de la línea.
@export_range(0.5, 8.0, 0.1) var rush_max_out: float
## Si el delantero está a menos de esto, se tira a los pies a sacarle la pelota.
@export_range(0.0, 5.0, 0.1) var smother_distance: float
## Sale a buscar una pelota suelta que esté a menos de esto de él (0 = nunca).
@export_range(0.0, 10.0, 0.25) var loose_ball_distance: float
## Cuánto puede salir más allá del área (Pipo sale a cortar; Champaka, nada).
@export_range(0.0, 6.0, 0.1) var area_extra_out: float
@export_group("Atajar")
## Hasta dónde llega de costado al tirarse, desde el centro del cuerpo.
@export_range(0.2, 4.0, 0.05) var dive_reach: float
## Hasta qué altura llega.
@export_range(0.5, 4.0, 0.05) var height_reach: float
@export_range(0.0, 1.0, 0.01) var reaction_base: float
@export_range(0.0, 1.0, 0.01) var reaction_cross_extra: float
@export_range(0.0, 1.0, 0.01) var reaction_lob_extra: float
@export_group("Punto ciego")
## 1 = tuerto del ojo izquierdo (no ve a su izquierda), -1 = del derecho, 0 = ve bien.
@export_range(-1.0, 1.0, 1.0) var blind_sign: float
## Los tiros hacia ese lado: tarda esto de más y llega menos (multiplica el alcance).
@export_range(0.0, 1.0, 0.01) var blind_side_extra: float
@export_range(0.1, 1.0, 0.01) var blind_side_reach_mult: float
@export_group("Después de tocarla")
@export_range(0.0, 3.0, 0.05) var ground_time: float
## Por debajo de esta velocidad la atrapa.
@export_range(0.0, 60.0, 0.5) var catch_max_speed: float
## Por debajo de esta, la desvía; por arriba, rebota al frente.
@export_range(0.0, 60.0, 0.5) var parry_max_speed: float
@export_group("Panzazo")
## Rasante y más fuerte que esto: la despeja de panza (0 = no tiene panzazo).
@export_range(0.0, 60.0, 0.5) var belly_min_speed: float
@export_range(0.0, 2.0, 0.05) var belly_max_height: float
@export_range(0.0, 40.0, 0.5) var belly_clear_speed: float
@export_group("Errores cómicos")
## Probabilidad base de mandarse un moco en una pelota que debería atajar.
@export_range(0.0, 1.0, 0.01) var blunder_chance: float
## Cuál: &"legs" = se le escapa entre las piernas (solo rasantes); &"trip" = la ataja y se tropieza.
@export var blunder_kind: StringName
@export_group("Personalidad")
@export var body_color: Color = Color(0.2, 0.2, 0.24)
## Lo que dice (en un globito, menos de 1 s).
@export var save_lines: PackedStringArray
@export var streak_lines: PackedStringArray
@export var goal_lines: PackedStringArray
@export var blunder_lines: PackedStringArray
