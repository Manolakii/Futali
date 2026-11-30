class_name AbilityData
extends Resource
## La habilidad de un personaje (PERSONAJES.md). Cada una tiene sus números propios
## en una clase hija; acá van los comunes. Valores reales en data/abilities/.

@export var id: StringName
@export var display_name: String
@export_range(0.0, 60.0, 0.5) var cooldown: float
## Cuánto dura activa (0 = es instantánea).
@export_range(0.0, 20.0, 0.05) var duration: float
## Solo se puede usar con la pelota al pie (si no, no hace nada ni gasta el cooldown).
@export var needs_ball: bool
