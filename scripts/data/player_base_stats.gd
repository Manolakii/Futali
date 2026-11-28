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
## Comba del colocado: cuántos grados sale abierto antes de cerrarse.
@export_range(0.0, 40.0, 0.5) var placed_curve_deg: float
## Cuánta más ayuda al apuntar tiene el colocado.
@export_range(1.0, 4.0, 0.1) var placed_aim_assist_mult: float
@export_group("Apuntar")
@export_range(0.0, 45.0, 0.5) var aim_assist_joy_deg: float
@export_range(0.0, 45.0, 0.5) var aim_assist_kb_deg: float
## La ayuda solo actúa si apuntás a menos de (ayuda × esto) grados del objetivo.
@export_range(1.0, 6.0, 0.1) var aim_assist_window_mult: float
@export_group("Choques y robos")
## Peso (solo desempata pelotas divididas, y pesa poco).
@export_range(0.5, 2.0, 0.01) var weight: float
## Distancia extra al cuerpo para contar que "tocó" la pelota.
@export_range(0.0, 0.5, 0.01) var touch_margin: float
## Si dos tocan la pelota suelta con menos de este tiempo de diferencia, es pelota dividida.
@export_range(0.0, 0.5, 0.01) var contest_window: float
## Parte del desempate que es cercanía y orientación (el resto es el peso).
@export_range(0.0, 1.0, 0.05) var contest_proximity_share: float
## Si está apagado, al que lleva la pelota no se la sacan tocándola: solo barriendo.
@export var touch_steals_carried_ball: bool
## Después de robarla, durante este tiempo no te la pueden sacar tocándola (sí barriendo).
@export_range(0.0, 1.0, 0.01) var steal_protection: float
@export_range(0.5, 8.0, 0.1) var tackle_distance: float
@export_range(0.1, 1.0, 0.01) var tackle_duration: float
## Radio del "pie" de la barrida.
@export_range(0.1, 1.0, 0.01) var tackle_foot_radius: float
## Si la barrida tocó algo, tarda esto en levantarse.
@export_range(0.0, 2.0, 0.01) var tackle_recovery: float
## Si erró, queda clavado esto.
@export_range(0.0, 2.0, 0.01) var tackle_miss_stuck: float
## Al terminar la barrida, la pelota que se llevó puesta sale rodando a esta velocidad.
@export_range(0.0, 15.0, 0.5) var tackle_ball_release_speed: float
@export_range(0.0, 3.0, 0.05) var knockdown_time: float
@export_range(0.0, 2.0, 0.05) var getup_invulnerable: float
@export_range(0.0, 1.0, 0.01) var stagger_time: float
@export_range(0.0, 1.0, 0.05) var stagger_speed_mult: float
## Velocidad de choque mínima para que el que lleva la pelota se tambalee.
@export_range(0.0, 15.0, 0.5) var stagger_min_impact: float
@export_range(0.3, 4.0, 0.05) var push_range: float
@export_range(10.0, 180.0, 5.0) var push_angle_deg: float
@export_range(0.0, 20.0, 0.5) var push_impulse: float
## Qué tan rápido se frena el desplazamiento del empujón (por segundo).
@export_range(1.0, 40.0, 0.5) var push_decay: float
@export_range(0.0, 3.0, 0.05) var push_cooldown: float
## El pase apunta adonde va a estar el compañero dentro de este tiempo.
@export_range(0.0, 1.0, 0.01) var pass_lead_time: float
@export_group("Pase")
## El pase se corrige hasta esto hacia el compañero...
@export_range(0.0, 180.0, 1.0) var pass_assist_deg: float
## ...si apuntás a menos de esto de él.
@export_range(0.0, 180.0, 1.0) var pass_assist_window_deg: float
## En el aire, el pase dobla hacia el compañero como mucho esto (grados por segundo)...
@export_range(0.0, 180.0, 1.0) var pass_homing_deg_per_s: float
## ...durante este tiempo.
@export_range(0.0, 3.0, 0.05) var pass_homing_time: float
@export_group("Juego aéreo")
## Pase por arriba (R1 + A): velocidad hacia arriba, y a qué altura llega al compañero.
@export_range(2.0, 20.0, 0.25) var lofted_lift: float
@export_range(0.0, 2.5, 0.05) var lofted_target_height: float
@export_range(1.0, 15.0, 0.5) var lofted_min_speed: float
@export_range(5.0, 30.0, 0.5) var lofted_max_speed: float
## X con la pelota en el aire: desde esta altura cuenta como remate aéreo...
@export_range(0.1, 1.5, 0.05) var aerial_min_height: float
## ...si la pelota está a menos de esto (si no, el botón se guarda un ratito).
@export_range(0.5, 6.0, 0.1) var aerial_trigger_range: float
@export_range(0.0, 1.0, 0.01) var aerial_buffer_time: float
## El salto: velocidad hacia la pelota, duración y altura.
@export_range(0.0, 20.0, 0.5) var aerial_lunge_speed: float
@export_range(0.1, 1.0, 0.01) var aerial_time: float
@export_range(0.0, 2.0, 0.05) var aerial_jump_height: float
## La toca si la pelota pasa a menos de esto (de costado) y por debajo de aerial_max_height.
@export_range(0.3, 2.0, 0.05) var aerial_contact_radius: float
@export_range(1.0, 4.0, 0.05) var aerial_max_height: float
## Desde esta altura es cabezazo; más abajo, volea o chilena.
@export_range(0.5, 2.5, 0.05) var header_height: float
@export_range(1.0, 40.0, 0.5) var header_speed: float
## El cabezazo pica hacia abajo con esta velocidad.
@export_range(0.0, 15.0, 0.5) var header_down: float
@export_range(1.0, 40.0, 0.5) var volley_speed: float
@export_range(1.0, 40.0, 0.5) var chilena_speed: float
## De espaldas al arco más que este ángulo, es chilena.
@export_range(45.0, 180.0, 5.0) var chilena_angle_deg: float
## Después de rematar, tarda esto en volver a estar parado; si erró, esto otro.
@export_range(0.0, 1.5, 0.05) var aerial_recovery: float
@export_range(0.0, 2.0, 0.05) var aerial_miss_time: float
@export_group("De primera")
## Si la controlaste menos que esto antes de patearla, cuenta como de primera.
@export_range(0.0, 1.0, 0.01) var one_touch_window: float
## El pase del compañero vale para un "de primera" hasta este tiempo después.
@export_range(0.5, 5.0, 0.1) var one_touch_max_flight: float
## Potencia extra por cada toque de primera encadenado (0,12 = +12 %).
@export_range(0.0, 0.5, 0.01) var one_touch_power_per_link: float
@export_range(1, 6, 1) var one_touch_max_links: int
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
@export_group("Amague")
## El enganche: cuánto se corre y en cuánto tiempo.
@export_range(0.3, 4.0, 0.05) var dodge_distance: float
@export_range(0.05, 0.6, 0.01) var dodge_duration: float
## Si una barrida te llega dentro de este tiempo desde que amagaste, pasa de largo.
@export_range(0.05, 1.0, 0.01) var dodge_window: float
@export_range(0.0, 3.0, 0.05) var dodge_cooldown: float
## Cuánto hay que mover el stick derecho para que cuente como amague (0 a 1).
@export_range(0.2, 1.0, 0.05) var dodge_stick_threshold: float
## Para el cartel "¡AMAGUE!": la barrida tiene que pasar a menos de esto (además del alcance normal).
@export_range(0.0, 3.0, 0.05) var dodge_detect_margin: float
@export_group("Contra la pared")
## La barrida empuja al que voltea, en la dirección en que venía.
@export_range(0.0, 20.0, 0.5) var tackle_knockback: float
## Si un empujón te estrella contra la pared a más de esto (m/s), quedás aturdido.
@export_range(0.0, 15.0, 0.25) var wall_stun_min_speed: float
@export_range(0.1, 4.0, 0.05) var wall_stun_time: float
