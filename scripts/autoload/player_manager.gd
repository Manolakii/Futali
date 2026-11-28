extends Node
## Jugadores humanos: qué dispositivo usa cada uno y su color.
## La parte de dispositivos se adapta del PlayerManager de TalinortIA en la Fase 4.

## Colores de jugador (aro bajo los pies): P1 azul, P2 rojo, P3 verde lima, P4 amarillo.
const PLAYER_COLORS: Array[Color] = [
	Color(0.15, 0.45, 1.0),
	Color(1.0, 0.2, 0.2),
	Color(0.55, 1.0, 0.15),
	Color(1.0, 0.85, 0.1),
]

## Camisetas de los equipos (GDD, sección 3): 0 = Equipo Champaka (verde hongo),
## 1 = Equipo Pipo (naranja chatarra).
const TEAM_COLORS: Array[Color] = [
	Color(0.36, 0.62, 0.27),
	Color(0.92, 0.47, 0.12),
]


func team_color(team: int) -> Color:
	return TEAM_COLORS[clampi(team, 0, TEAM_COLORS.size() - 1)]


func color_for(player_index: int) -> Color:
	return PLAYER_COLORS[clampi(player_index, 0, PLAYER_COLORS.size() - 1)]
