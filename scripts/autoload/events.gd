extends Node
## Bus de señales global, para lo que cruza escenas.

## Alguien pateó la pelota. `kind`: &"pass", &"shot" o &"lob". `power` va de 0 a 1.
@warning_ignore("unused_signal")
signal ball_kicked(kind: StringName, power: float, position: Vector3)
## La pelota pegó en una pared o un palo.
@warning_ignore("unused_signal")
signal ball_hit_wall(position: Vector3, normal: Vector3, impact_speed: float)
## Una barrida volteó a un jugador.
@warning_ignore("unused_signal")
signal player_tackled(position: Vector3)
## La pelota entró en el arco de ese lado (-1 izquierda, 1 derecha).
@warning_ignore("unused_signal")
signal goal_scored(goal_side: int)
## La pelota volvió al medio.
@warning_ignore("unused_signal")
signal ball_reset
## Se cambió un número desde el panel de debug (null = se recargó todo).
@warning_ignore("unused_signal")
signal balance_changed(resource: Resource)
