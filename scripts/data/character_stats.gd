class_name CharacterStats
extends Resource
## Un personaje de campo (PERSONAJES.md). Multiplica los valores base de
## data/player_base.tres (ninguno se aleja más de ±15 % de 1) y tiene una habilidad.

@export var id: StringName
@export var display_name: String
@export_group("Multiplicadores")
@export_range(0.8, 1.2, 0.01) var speed_mult: float = 1.0
@export_range(0.8, 1.2, 0.01) var sprint_mult: float = 1.0
@export_range(0.8, 1.2, 0.01) var accel_mult: float = 1.0
@export_range(0.8, 1.2, 0.01) var turn_mult: float = 1.0
@export_range(0.8, 1.2, 0.01) var shot_power_mult: float = 1.0
@export_range(0.8, 1.2, 0.01) var pass_power_mult: float = 1.0
## Ayuda al apuntar los pases (Uwey: ×1,25).
@export_range(0.8, 1.5, 0.01) var aim_assist_mult: float = 1.0
@export_range(0.8, 1.2, 0.01) var weight_mult: float = 1.0
@export_group("Habilidad")
@export var ability: AbilityData
