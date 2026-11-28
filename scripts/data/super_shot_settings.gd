class_name SuperShotSettings
extends Resource
## El súper tiro y su minijuego (GDD, sección 16). Valores reales en data/super_shot.tres.

@export_group("Cuándo se puede")
## Solo a menos de esto del arco rival.
@export_range(3.0, 30.0, 0.5) var zone_distance: float
## Después de usarlo, el equipo espera esto para el próximo.
@export_range(0.0, 120.0, 1.0) var team_cooldown: float
@export_group("Minijuego del que patea")
## Lo que tarda el cursor en ir y volver.
@export_range(0.2, 3.0, 0.05) var cursor_period: float
## La zona dorada aparece en algún lugar entre estos dos (0 = izquierda, 1 = derecha).
@export_range(0.0, 1.0, 0.01) var sweet_min: float
@export_range(0.0, 1.0, 0.01) var sweet_max: float
## Medio ancho de la zona perfecta (súper tiro) y de la zona buena (tiro cargado normal).
@export_range(0.01, 0.5, 0.005) var perfect_half_width: float
@export_range(0.01, 0.5, 0.005) var good_half_width: float
## Si no soltás en este tiempo, sale mal.
@export_range(0.5, 6.0, 0.1) var max_aim_time: float
@export_group("El tiro")
@export_range(10.0, 60.0, 0.5) var speed: float
@export_range(0.0, 10.0, 0.1) var lift: float
## Cuántos goles vale si entra.
@export_range(1, 5, 1) var goal_value: int
@export_range(0.0, 45.0, 0.5) var aim_assist_deg: float
@export_group("Minijuego del arquero")
## Cámara lenta mientras va el súper tiro (tiempo real).
@export_range(0.05, 1.0, 0.05) var slowmo_scale: float
@export_range(0.0, 3.0, 0.05) var slowmo_time: float
@export_range(0.2, 3.0, 0.05) var duel_period: float
@export_range(0.01, 0.5, 0.005) var duel_half_width: float
## Si el equipo que defiende no tiene humanos, el arquero lo tapa con esta probabilidad.
@export_range(0.0, 1.0, 0.05) var ai_keeper_save_chance: float
## Velocidad del rebote cuando lo tapa.
@export_range(0.0, 30.0, 0.5) var save_rebound_speed: float
@export_group("IA")
## Probabilidad de que la IA lo clave en lo dorado.
@export_range(0.0, 1.0, 0.05) var ai_perfect_chance: float
## La IA solo lo intenta si no tiene un rival a menos de esto.
@export_range(0.0, 10.0, 0.5) var ai_min_free_distance: float
