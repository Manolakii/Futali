class_name GoalkeeperCommon
extends Resource
## Números que comparten los dos arqueros. Valores reales en data/goalkeeper_common.tres.

@export_group("Área")
@export_range(2.0, 12.0, 0.1) var area_width: float
@export_range(1.0, 8.0, 0.1) var area_length: float
@export_group("Ubicarse")
## Retraso con el que sigue el punto ideal (para no saltar con cada toque).
@export_range(0.0, 1.0, 0.01) var follow_delay: float
@export_group("Salir a achicar")
## Saliendo, abre más los brazos: tapa hasta esto del cuerpo.
@export_range(0.0, 1.5, 0.05) var rush_block_reach: float
## Brazos abiertos: tapa lo que le pasa a menos de esto del cuerpo, sin tirarse...
@export_range(0.0, 1.5, 0.05) var block_reach: float
## ...si la pelota va más baja que esto.
@export_range(0.0, 2.5, 0.05) var block_max_height: float
## Con una vaselina, retrocede hasta quedar a esto de la línea de gol.
@export_range(0.0, 2.0, 0.05) var backpedal_line_distance: float
@export_group("Ver el tiro")
## Una pelota hacia el arco más rápida que esto cuenta como tiro.
@export_range(1.0, 30.0, 0.5) var shot_detect_min_speed: float
## Si va a tardar más que esto en llegar, todavía no es tiro.
@export_range(0.2, 5.0, 0.05) var shot_max_time: float
## Si el tiro cambia de lado más que este ángulo, es cruzado.
@export_range(5.0, 90.0, 1.0) var cross_angle_deg: float
## Si va a pasar más alto que esto, es globo.
@export_range(0.3, 4.0, 0.05) var lob_height: float
## Margen a cada lado del arco en el que también reacciona (por si pega en el palo).
@export_range(0.0, 2.0, 0.05) var goal_margin: float
## Si se tira más lejos que esto, después queda en el piso.
@export_range(0.0, 3.0, 0.05) var dive_down_distance: float
## Si la pelota pasa más alta que esto, llega menos de costado (los ángulos).
@export_range(0.3, 3.0, 0.05) var high_ball_height: float
@export_range(0.2, 1.0, 0.05) var high_reach_mult: float
## Con la pelota a menos de esto de la línea de fondo, se va pegando a la línea.
@export_range(0.0, 10.0, 0.25) var near_line_depth: float
## Cuánto puede pasarse del palo al ubicarse.
@export_range(-1.0, 2.0, 0.05) var post_overstep: float
## Un tiro de primera le suma esto a la reacción.
@export_range(0.0, 0.5, 0.01) var one_timer_reaction_extra: float
@export_group("Después de atajar")
@export_range(0.0, 1.0, 0.05) var parry_speed_mult: float
@export_range(0.0, 20.0, 0.5) var rebound_speed_min: float
@export_range(0.0, 20.0, 0.5) var rebound_speed_max: float
## Después de tocarla, no la vuelve a tocar por este tiempo.
@export_range(0.0, 1.0, 0.05) var retouch_delay: float
@export_group("Con la pelota")
@export_range(0.0, 3.0, 0.05) var hold_time: float
@export_range(1.0, 40.0, 0.5) var throw_speed: float
@export_range(0.0, 10.0, 0.5) var throw_lift: float
## Mientras la tiene, los rivales no se le acercan a menos de esto.
@export_range(0.0, 5.0, 0.1) var hold_clear_radius: float
## Para elegir al compañero "más libre": rivales a menos de esto lo marcan.
@export_range(1.0, 10.0, 0.5) var marking_radius: float
@export_group("Cansancio")
## Cada tiro que le llega suma esto (hasta el tope); baja esto por segundo.
@export_range(0.0, 100.0, 1.0) var fatigue_per_shot: float
@export_range(1.0, 200.0, 1.0) var fatigue_max: float
@export_range(0.0, 50.0, 0.5) var fatigue_recover_per_second: float
## Cada escalón de cansancio suma esto a la reacción (con tope).
@export_range(1.0, 100.0, 1.0) var fatigue_step: float
@export_range(0.0, 0.2, 0.005) var fatigue_reaction_per_step: float
@export_range(0.0, 0.5, 0.01) var fatigue_reaction_max: float
## Con más cansancio que esto, se le nota (jadea).
@export_range(0.0, 100.0, 1.0) var fatigue_visible: float
@export_group("Errores cómicos")
## Cada escalón de cansancio suma esto a la probabilidad de error.
@export_range(0.0, 0.1, 0.005) var blunder_per_step: float
## Como mucho un error cada tantos segundos, por arquero.
@export_range(0.0, 300.0, 5.0) var blunder_cooldown: float
@export_group("Reacciones")
## Cuánto dura el festejo o el enojo (menos de 1 s, nunca frena el juego).
@export_range(0.2, 1.0, 0.05) var reaction_time: float
## Atajadas seguidas para el festejo grande.
@export_range(2, 10, 1) var streak_saves: int
