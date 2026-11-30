class_name AiSettings
extends Resource
## Cómo juega el jugador de campo IA. Valores reales en data/ai.tres.

@export_group("Pensar")
## Cada cuánto decide qué hacer (más alto = más lento, más humano).
@export_range(0.02, 1.0, 0.01) var think_interval: float
## Error al apuntar, en grados (para que no sea perfecta).
@export_range(0.0, 30.0, 0.5) var aim_error_deg: float
@export_group("Con la pelota")
## Patea si está más cerca que esto del arco rival.
@export_range(3.0, 25.0, 0.5) var shoot_range: float
## Probabilidad de que el tiro sea colocado en vez de rasante.
@export_range(0.0, 1.0, 0.05) var placed_chance: float
## Probabilidad de cargar el tiro (y cuánto lo carga, en segundos).
@export_range(0.0, 1.0, 0.05) var charge_chance: float
@export_range(0.1, 1.0, 0.05) var charge_time: float
## Ancho del "pasillo" que tiene que estar libre de rivales para pasar.
@export_range(0.3, 4.0, 0.1) var pass_lane_width: float
## Después de recibir, espera esto antes de pasar (para no hacer ping-pong).
@export_range(0.0, 3.0, 0.05) var pass_hold_time: float
## Le pasa si el compañero está al menos esto más adelantado.
@export_range(-10.0, 10.0, 0.5) var pass_min_advance: float
@export_group("Sin la pelota")
## Dónde se ofrece el compañero: metros adelante y al costado del que la lleva.
@export_range(0.0, 12.0, 0.5) var support_ahead: float
@export_range(0.0, 8.0, 0.5) var support_side: float
## Si un compañero está a menos de esto de la pelota suelta, cuenta como que la tenemos.
@export_range(0.5, 4.0, 0.1) var team_ball_radius: float
## Un rival con pelota a menos de esto de nuestro arco es peligro: lo presiona aunque no sea el más cercano.
@export_range(3.0, 25.0, 0.5) var danger_distance: float
## Al presionar, se para a esto del rival, del lado de nuestro arco.
@export_range(0.3, 4.0, 0.1) var press_distance: float
## Al marcar al rival sin pelota, se para a esto de él, del lado de nuestro arco.
@export_range(0.3, 5.0, 0.1) var mark_distance: float
## Probabilidad de barrer cuando el rival está cerca de nuestro arco.
@export_range(0.0, 1.0, 0.05) var danger_tackle_chance: float
## Si el compañero está a menos de esto de la línea de fondo y abierto, va a buscar el centro.
@export_range(2.0, 15.0, 0.5) var cross_zone_depth: float
## A qué distancia de la línea de fondo van el primer palo, el segundo y el punto penal.
@export_range(0.5, 6.0, 0.1) var near_post_depth: float
@export_range(0.5, 6.0, 0.1) var far_post_depth: float
@export_range(2.0, 10.0, 0.1) var penalty_spot_depth: float
## Para cambiar de lugar, el otro tiene que estar al menos esto más libre (en metros).
@export_range(0.0, 5.0, 0.1) var box_run_hysteresis: float
## Barre si el rival con pelota está más cerca que esto.
@export_range(0.5, 5.0, 0.1) var tackle_range: float
## Probabilidad de barrer cuando puede (por decisión).
@export_range(0.0, 1.0, 0.05) var tackle_chance: float
## Corre en sprint si el objetivo está más lejos que esto.
@export_range(0.0, 20.0, 0.5) var sprint_distance: float
## En el saque, espera esto antes de pasarla.
@export_range(0.0, 2.0, 0.05) var kickoff_delay: float
@export_group("Amague")
## Probabilidad de amagar cuando le viene una barrida.
@export_range(0.0, 1.0, 0.05) var dodge_chance: float
## Amaga cuando la barrida está a menos de esto.
@export_range(0.5, 5.0, 0.1) var dodge_trigger_distance: float
@export_group("Habilidades")
## Probabilidad de usar la habilidad cada vez que "piensa" y se da la situación.
@export_range(0.0, 1.0, 0.05) var ability_chance: float
## Furia: si el rival con pelota (o una dividida) está a menos de esto.
@export_range(0.5, 10.0, 0.25) var ability_fury_range: float
## Tiro de mercenario: lo usa a menos de esto del arco.
@export_range(2.0, 30.0, 0.5) var ability_shot_range: float
## Paso de sombra y pared: si tiene un rival adelante a menos de esto.
@export_range(0.5, 8.0, 0.25) var ability_dash_range: float
@export_range(0.5, 10.0, 0.25) var ability_wall_range: float
