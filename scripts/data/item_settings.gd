class_name ItemSettings
extends Resource
## Objetos que se ganan al recibir un golpe (GDD, sección 16). Valores en data/items.tres.

@export_group("Cuándo se ganan")
## Si es true, también se gana yendo empatados (si no, solo yendo abajo).
@export var award_when_tied: bool
@export_group("Esporas de Champaka")
@export_range(0.5, 6.0, 0.1) var spores_radius: float
@export_range(0.5, 10.0, 0.1) var spores_duration: float
## A qué distancia adelante tuyo cae la nube.
@export_range(0.0, 12.0, 0.5) var spores_throw_distance: float
## El mareo: cuánto dura, cuánto frena y cuánto tuerce el stick (grados).
@export_range(0.1, 5.0, 0.1) var dizzy_time: float
@export_range(0.1, 1.0, 0.05) var dizzy_speed_mult: float
@export_range(0.0, 180.0, 5.0) var dizzy_wobble_deg: float
@export_group("Chatarra de Pipo")
@export_range(1.0, 30.0, 0.5) var scrap_duration: float
@export_range(0.2, 2.0, 0.05) var scrap_radius: float
@export_group("Lata")
@export_range(5.0, 40.0, 0.5) var can_speed: float
@export_range(0.1, 1.0, 0.05) var can_radius: float
@export_range(0.5, 6.0, 0.1) var can_max_time: float
@export_range(0, 10, 1) var can_max_bounces: int
@export_group("Tropezón")
## El que pisa la chatarra o recibe la lata queda en el piso esto.
@export_range(0.1, 3.0, 0.05) var trip_time: float
@export_group("IA")
## La IA tira la lata si hay un rival adelante a menos de esto y de este ángulo.
@export_range(2.0, 25.0, 0.5) var ai_can_range: float
@export_range(2.0, 45.0, 1.0) var ai_can_angle_deg: float
