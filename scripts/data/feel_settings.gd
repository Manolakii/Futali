class_name FeelSettings
extends Resource
## Números del "feel": hitstop, sacudida, estela, partículas y cámara.
## Los valores reales están en data/feel.tres.

@export_group("Hitstop")
@export_range(0.0, 0.3, 0.005) var hitstop_charged_shot: float
## Carga mínima (0 a 1) para que el tiro tenga hitstop.
@export_range(0.0, 1.0, 0.05) var hitstop_min_charge: float
@export_range(0.0, 1.0, 0.01) var hitstop_time_scale: float
@export_range(0.0, 0.3, 0.005) var hitstop_tackle: float
@export_range(0.0, 0.3, 0.005) var hitstop_one_timer: float
@export_range(0.0, 0.3, 0.005) var hitstop_aerial: float
@export_group("Jugada épica (cámara lenta)")
## Velocidad del juego durante la jugada épica.
@export_range(0.05, 1.0, 0.01) var epic_time_scale: float
## Carga mínima (0 a 1) para que un tiro cargado sea "bombazo".
@export_range(0.0, 1.0, 0.05) var epic_min_power: float
## Solo si patea a menos de esto del arco.
@export_range(3.0, 30.0, 0.5) var epic_max_distance: float
## Margen a los costados y arriba del arco (para los que pegan en el palo).
@export_range(0.0, 2.0, 0.05) var epic_post_margin: float
## Como mucho dura esto (segundos reales).
@export_range(0.3, 5.0, 0.1) var epic_max_time: float
## Si es gol, sigue lenta esto más (segundos reales), para verla entrar.
@export_range(0.0, 2.0, 0.05) var epic_goal_tail: float
## Entre una jugada épica y otra, como mínimo esto (segundos reales).
@export_range(0.0, 30.0, 0.5) var epic_cooldown: float
## La cámara se acerca: distancia × esto (1 = no se acerca).
@export_range(0.3, 1.0, 0.05) var epic_camera_zoom: float
## Cuánto se corre la cámara hacia la jugada (0 = nada, 1 = la centra).
@export_range(0.0, 1.0, 0.05) var epic_camera_follow: float
## Dónde mira: entre la pelota (0) y adonde va en el arco (1).
@export_range(0.0, 1.0, 0.05) var epic_camera_lead: float
@export_group("Sacudida de cámara")
@export_range(0.0, 1.0, 0.01) var shake_aerial: float
@export_range(0.0, 1.0, 0.01) var shake_one_timer: float
@export_range(0.0, 1.0, 0.01) var shake_tackle: float
@export_range(0.0, 1.0, 0.01) var shake_charged_shot: float
## Sacudida chiquita en cualquier tiro, aunque no esté cargado.
@export_range(0.0, 1.0, 0.01) var shake_shot: float
@export_range(0.0, 1.0, 0.01) var shake_wall_hit: float
@export_range(0.0, 40.0, 0.5) var wall_shake_min_impact: float
@export_range(0.0, 1.0, 0.01) var shake_goal: float
@export_range(0.1, 10.0, 0.1) var shake_decay: float
@export_range(0.0, 2.0, 0.01) var shake_max_offset: float
@export_group("Estela y partículas")
@export_range(0.0, 40.0, 0.5) var trail_min_speed: float
@export_range(2, 60, 1) var trail_points: int
@export_range(0.05, 1.5, 0.01) var trail_width: float
@export_range(0, 60, 1) var wall_particles: int
## Chispas al salir un tiro cargado.
@export_range(0, 80, 1) var kick_particles: int
## Destello de la pelota al salir un tiro cargado, en segundos.
@export_range(0.0, 0.5, 0.01) var kick_flash_time: float
@export_range(0.0, 30.0, 0.5) var wall_fx_min_impact: float
@export_group("Cámara")
@export_range(20.0, 89.0, 0.5) var camera_pitch_deg: float
@export_range(10.0, 90.0, 0.5) var camera_fov: float
@export_range(-5.0, 10.0, 0.1) var camera_margin: float
@export_group("Amague y pared")
@export_range(0.0, 0.3, 0.005) var hitstop_dodge: float
@export_range(0.0, 1.0, 0.01) var shake_dodge: float
@export_range(0.0, 0.3, 0.005) var hitstop_wall_stun: float
@export_range(0.0, 1.0, 0.01) var shake_wall_stun: float
@export_group("Gol exagerado")
## Cámara lenta después del gol (segundos reales) y a qué velocidad va el juego.
@export_range(0.0, 4.0, 0.05) var goal_slowmo_time: float
@export_range(0.05, 1.0, 0.01) var goal_slowmo_scale: float
## Cuánto se acerca la cámara al arco en el gol (1 = nada, 0,5 = el doble).
@export_range(0.2, 1.0, 0.01) var goal_camera_zoom: float
