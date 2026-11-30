class_name FuryAbility
extends AbilityData
## Furia de Tali: más rápido y potente, gana las divididas, barre más lejos y empuja
## el doble. Pero el pase sale más fuerte: una bestia no toca fino.

@export_group("Mientras dura (reemplazan los de Tali normal)")
@export_range(0.5, 2.0, 0.01) var speed_mult: float
@export_range(0.5, 2.0, 0.01) var accel_mult: float
@export_range(0.5, 2.0, 0.01) var shot_power_mult: float
@export_range(0.5, 3.0, 0.05) var pass_power_mult: float
@export_range(0.5, 3.0, 0.05) var tackle_distance_mult: float
@export_range(0.5, 4.0, 0.1) var push_mult: float
## Le gana la pelota al que la acaba de agarrar si llega hasta este tiempo después.
@export_range(0.0, 1.0, 0.01) var contest_grace: float
## Se agranda un poco (solo se ve).
@export_range(1.0, 1.6, 0.01) var visual_scale: float
