class_name WallPassAbility
extends AbilityData
## La pared de Stewie: aparece corriendo adelante y devuelve la pelota de primera.
## `duration` es cuánto se queda Stewie en la cancha.

## A qué distancia de Uwey aparece.
@export_range(1.0, 10.0, 0.25) var spawn_distance: float
@export_range(0.0, 15.0, 0.25) var run_speed: float
## Qué tan en diagonal corre (0 = derecho para adelante).
@export_range(0.0, 2.0, 0.05) var diagonal: float
## La devuelve a esta velocidad, adonde va a estar Uwey en este tiempo.
@export_range(5.0, 40.0, 0.5) var return_speed: float
@export_range(0.0, 2.0, 0.05) var return_lead: float
## La pelota tiene que pasarle a menos de esto para que la toque.
@export_range(0.2, 3.0, 0.05) var touch_radius: float
