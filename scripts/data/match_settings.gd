class_name MatchSettings
extends Resource
## Reglas del partido. Los valores reales están en data/match.tres.

@export_group("Partido")
@export_range(10.0, 600.0, 5.0) var duration_seconds: float
@export var golden_goal: bool
@export_group("Gol y saque")
## Duración del festejo de gol (se puede saltear).
@export_range(0.5, 6.0, 0.1) var celebration_time: float
## Lo mínimo que dura el festejo antes de poder saltearlo (para no saltearlo sin querer).
@export_range(0.0, 2.0, 0.05) var celebration_min_time: float
## En el saque, los rivales no pueden pasar la mitad de la cancha durante este tiempo.
@export_range(0.0, 3.0, 0.1) var kickoff_lock_time: float
## El reloj se frena mientras se espera el saque, como mucho este tiempo
## (después sigue corriendo, para que nadie haga tiempo sin sacar).
@export_range(0.0, 15.0, 0.5) var kickoff_clock_hold_max: float
## A qué distancia del centro se para el que saca.
@export_range(0.3, 3.0, 0.05) var kickoff_distance: float
@export_group("Pantallas")
@export_range(0.5, 6.0, 0.1) var golden_goal_banner_time: float
## Tiempo antes de poder apretar "revancha" (para no saltearla sin querer).
@export_range(0.0, 3.0, 0.1) var result_input_delay: float
