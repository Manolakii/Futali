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
## Barre si el rival con pelota está más cerca que esto.
@export_range(0.5, 5.0, 0.1) var tackle_range: float
## Probabilidad de barrer cuando puede (por decisión).
@export_range(0.0, 1.0, 0.05) var tackle_chance: float
## Corre en sprint si el objetivo está más lejos que esto.
@export_range(0.0, 20.0, 0.5) var sprint_distance: float
## En el saque, espera esto antes de pasarla.
@export_range(0.0, 2.0, 0.05) var kickoff_delay: float
