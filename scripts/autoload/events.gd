extends Node
## Bus de señales global, para lo que cruza escenas.

## Alguien pateó la pelota. `kind`: &"pass", &"shot" o &"lob". `power` va de 0 a 1.
@warning_ignore("unused_signal")
signal ball_kicked(kind: StringName, power: float, position: Vector3)
## Alguien la pateó de primera. `links` = toques de primera encadenados (1, 2, 3...).
@warning_ignore("unused_signal")
signal one_touch_kick(links: int, position: Vector3)
## Remate aéreo: `kind` es &"header", &"volley" o &"chilena".
@warning_ignore("unused_signal")
signal aerial_strike(kind: StringName, position: Vector3)
## Arrancó / terminó una jugada épica (cámara lenta desde que patea hasta que se define).
@warning_ignore("unused_signal")
signal epic_moment_started
@warning_ignore("unused_signal")
signal epic_moment_ended
## A `player` le tocó un objeto / usó un objeto (ver ItemLogic).
@warning_ignore("unused_signal")
signal item_awarded(player: Node, item: StringName)
@warning_ignore("unused_signal")
signal item_used(player: Node, item: StringName)
## La pelota pegó en una pared o un palo.
@warning_ignore("unused_signal")
signal ball_hit_wall(position: Vector3, normal: Vector3, impact_speed: float)
## Una barrida volteó a un jugador.
@warning_ignore("unused_signal")
signal player_tackled(position: Vector3)
## La pelota entró en el arco de ese lado (-1 izquierda, 1 derecha).
@warning_ignore("unused_signal")
signal goal_scored(goal_side: int)
## El arquero la tocó. `outcome` es un GoalkeeperLogic.Save.
@warning_ignore("unused_signal")
signal keeper_saved(outcome: int, position: Vector3)
## Empezó el partido (o la revancha).
@warning_ignore("unused_signal")
signal match_started
## Cambió el marcador: [goles equipo 0, goles equipo 1].
@warning_ignore("unused_signal")
signal score_changed(score: Array[int])
## Se terminó el tiempo empatados: el próximo gol gana.
@warning_ignore("unused_signal")
signal golden_goal_started
## Gol válido: empieza el festejo. `scorer` es el último jugador que la tocó (puede ser null).
@warning_ignore("unused_signal")
signal goal_celebration_started(scoring_team: int, scorer: Node)
## Terminó el festejo (o se salteó). Saca del medio `kickoff_team`.
@warning_ignore("unused_signal")
signal goal_celebration_finished(kickoff_team: int)
## Terminó el partido. `winner`: 0, 1 o -1 (empate).
@warning_ignore("unused_signal")
signal match_finished(winner: int)
## La pelota volvió al medio.
@warning_ignore("unused_signal")
signal tackle_dodged(dodger: Node, position: Vector3)
@warning_ignore("unused_signal")
signal player_wall_stunned(player: Node, position: Vector3)
@warning_ignore("unused_signal")
signal keeper_blunder(keeper: Node, position: Vector3)
@warning_ignore("unused_signal")
signal ability_used(player: Node, ability: StringName)
@warning_ignore("unused_signal")
signal ability_ended(player: Node, ability: StringName)
@warning_ignore("unused_signal")
signal kickoff_expired
@warning_ignore("unused_signal")
signal ball_reset
## Se cambió un número desde el panel de debug (null = se recargó todo).
@warning_ignore("unused_signal")
signal balance_changed(resource: Resource)
