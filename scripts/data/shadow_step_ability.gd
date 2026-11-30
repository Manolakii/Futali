class_name ShadowStepAbility
extends AbilityData
## Paso de sombra de Agucci: un dash en el que es intangible (lo atraviesa todo).

@export_range(0.5, 10.0, 0.1) var dash_distance: float
@export_range(0.05, 0.6, 0.01) var dash_duration: float
## Al salir, este tiempo sin poder barrer.
@export_range(0.0, 1.0, 0.05) var exit_recovery: float
