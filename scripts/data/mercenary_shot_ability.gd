class_name MercenaryShotAbility
extends AbilityData
## Tiro de mercenario de Croco: cambia según la distancia al arco.

@export_group("Distancias")
## Más cerca que esto: picada. Más lejos que `far`: cañonazo. En el medio: comba.
@export_range(1.0, 20.0, 0.5) var near_distance: float
@export_range(5.0, 30.0, 0.5) var far_distance: float
@export_group("Cañonazo")
@export_range(10.0, 50.0, 0.5) var cannon_speed: float
@export_group("Comba")
@export_range(5.0, 40.0, 0.5) var curve_speed: float
@export_range(0.0, 10.0, 0.25) var curve_lift: float
## Cuánto sale abierto (grados); se cierra al palo.
@export_range(0.0, 45.0, 1.0) var curve_deg: float
@export_group("Picada")
@export_range(1.0, 25.0, 0.5) var chip_speed: float
@export_range(1.0, 15.0, 0.25) var chip_lift: float
