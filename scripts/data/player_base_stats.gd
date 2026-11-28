class_name PlayerBaseStats
extends Resource
## Valores base de los jugadores de campo (ver PERSONAJES.md).
## Cada personaje los multiplica. Los valores reales están en data/player_base.tres.

@export_group("Movimiento")
@export_range(1.0, 20.0, 0.1) var run_speed: float
@export_range(1.0, 25.0, 0.1) var sprint_speed: float
@export_range(1.0, 150.0, 1.0) var acceleration: float
@export_range(1.0, 200.0, 1.0) var deceleration: float
@export_range(90.0, 2000.0, 10.0) var turn_rate_deg: float
@export_range(0.0, 0.6, 0.01) var stick_deadzone: float
@export_group("Stamina")
@export_range(10.0, 300.0, 1.0) var stamina_max: float
@export_range(0.0, 100.0, 1.0) var sprint_drain: float
@export_range(0.0, 100.0, 1.0) var stamina_regen: float
@export_range(0.0, 3.0, 0.05) var stamina_regen_delay: float
@export_group("Cuerpo")
@export_range(0.1, 1.0, 0.01) var body_radius: float
@export_range(0.5, 3.0, 0.05) var body_height: float
@export_range(0.0, 1.0, 0.01) var body_restitution: float
@export_group("Patadas")
## Distancia máxima (centro a centro) para poder patear.
@export_range(0.3, 3.0, 0.05) var kick_reach: float
@export_range(0.0, 3.0, 0.05) var kick_max_height: float
## Si apretás antes de llegar a la pelota, la acción se guarda este tiempo.
@export_range(0.0, 0.5, 0.01) var input_buffer_time: float
## Después de patear, la conducción no agarra la pelota durante este tiempo.
@export_range(0.0, 1.0, 0.01) var retouch_delay: float
@export_range(1.0, 40.0, 0.5) var pass_speed: float
@export_range(1.0, 50.0, 0.5) var shot_speed: float
@export_range(1.0, 60.0, 0.5) var charged_shot_max_speed: float
## Hasta este tiempo apretado, cuenta como tiro sin cargar.
@export_range(0.0, 0.5, 0.01) var charge_tap_time: float
@export_range(0.1, 3.0, 0.05) var charge_full_time: float
## Pasado este tiempo, el tiro sale alto y torcido.
@export_range(0.1, 5.0, 0.05) var overcharge_time: float
@export_range(0.0, 20.0, 0.5) var overcharge_lift: float
@export_range(0.0, 45.0, 1.0) var overcharge_deviation_deg: float
@export_range(1.0, 40.0, 0.5) var lob_speed: float
@export_range(0.0, 30.0, 0.5) var lob_lift: float
## Tiro colocado (R1 + X): más suave y levantado.
@export_range(1.0, 40.0, 0.5) var placed_speed: float
@export_range(0.0, 20.0, 0.1) var placed_lift: float
## Cuánta más ayuda al apuntar tiene el colocado.
@export_range(1.0, 4.0, 0.1) var placed_aim_assist_mult: float
@export_group("Apuntar")
@export_range(0.0, 45.0, 0.5) var aim_assist_joy_deg: float
@export_range(0.0, 45.0, 0.5) var aim_assist_kb_deg: float
## La ayuda solo actúa si apuntás a menos de (ayuda × esto) grados del objetivo.
@export_range(1.0, 6.0, 0.1) var aim_assist_window_mult: float
@export_group("Conducción")
## Espacio entre el cuerpo y la pelota cuando la llevás.
@export_range(0.0, 1.5, 0.01) var dribble_offset: float
@export_range(0.3, 4.0, 0.05) var dribble_control_radius: float
## Fuerza del imán hacia el punto de conducción.
@export_range(0.0, 40.0, 0.5) var dribble_gain: float
## Qué tan rápido la pelota obedece al imán.
@export_range(0.0, 60.0, 0.5) var dribble_blend: float
## Si la pelota viene más rápido que esto, rebota en vez de quedar.
@export_range(0.0, 40.0, 0.5) var dribble_max_ball_speed: float
@export_range(0.0, 2.0, 0.05) var dribble_max_height: float
