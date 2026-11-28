extends Node
## Jugadores humanos: quién se unió, con qué dispositivo, en qué equipo y con qué
## personaje (lo arma el lobby), los colores y las opciones del partido.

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
const TEAM_NAMES: Array[String] = ["Equipo Champaka", "Equipo Pipo"]
## Color de los jugadores IA (cápsula y aro).
const AI_COLOR := Color(0.78, 0.78, 0.82)
## Opciones de duración (GDD, sección 4). seconds = 0 cuando se juega a goles.
const MATCH_OPTIONS: Array[Dictionary] = [
	{"label": "2 minutos", "seconds": 120.0, "goals": 0},
	{"label": "3 minutos", "seconds": 180.0, "goals": 0},
	{"label": "5 minutos", "seconds": 300.0, "goals": 0},
	{"label": "El primero a 3 goles", "seconds": 0.0, "goals": 3},
	{"label": "El primero a 5 goles", "seconds": 0.0, "goals": 5},
	{"label": "El primero a 7 goles", "seconds": 0.0, "goals": 7},
	{"label": "Práctica: vos contra el arquero", "seconds": 0.0, "goals": 0, "practice": &"none"},
	{"label": "Práctica: con un rival quieto", "seconds": 0.0, "goals": 0, "practice": &"dummy"},
	{"label": "Práctica: con un rival que presiona", "seconds": 0.0, "goals": 0, "practice": &"press"},
]
## Rivales de la práctica, en el orden en que se cambian.
const PRACTICE_MODES: Array[StringName] = [&"none", &"dummy", &"press"]
const DEFAULT_MATCH_OPTION := 1

var lobby := LobbyLogic.new()
## true cuando el partido se armó desde el lobby. Si es false (escena de prueba),
## los jugadores se arman solos según los joysticks conectados.
var roster_active: bool = false
var match_option: int = DEFAULT_MATCH_OPTION
## Los lugares vacíos (hasta 2 por equipo) los ocupa la IA.
var fill_with_ai: bool = true


func _ready() -> void:
	lobby.character_count = Balance.characters.size()


func color_for(player_index: int) -> Color:
	return PLAYER_COLORS[clampi(player_index, 0, PLAYER_COLORS.size() - 1)]


func team_color(team: int) -> Color:
	return TEAM_COLORS[clampi(team, 0, TEAM_COLORS.size() - 1)]


func character_name(character: int) -> String:
	if character < 0 or character >= Balance.characters.size():
		return "?"
	return Balance.characters[character].display_name


func current_option() -> Dictionary:
	return MATCH_OPTIONS[clampi(match_option, 0, MATCH_OPTIONS.size() - 1)]


## &"none", &"dummy" o &"press" si se eligió una práctica; &"" si es un partido.
func practice_mode() -> StringName:
	if not roster_active:
		return &""
	return current_option().get("practice", &"")


## En la práctica, cambia el rival al siguiente (o al anterior).
func cycle_practice(step: int) -> void:
	var mode: StringName = practice_mode()
	if mode == &"":
		return
	var i: int = PRACTICE_MODES.find(mode)
	var next: StringName = PRACTICE_MODES[posmod(i + step, PRACTICE_MODES.size())]
	for j in MATCH_OPTIONS.size():
		if MATCH_OPTIONS[j].get("practice", &"") == next:
			match_option = j


func cycle_option(step: int) -> void:
	match_option = posmod(match_option + step, MATCH_OPTIONS.size())


## Los que se unieron en el lobby (vacío en la escena de prueba).
func roster() -> Array[LobbyLogic.Entry]:
	var out: Array[LobbyLogic.Entry] = []
	if roster_active:
		out.assign(lobby.entries)
	return out


## Qué jugador usa ese joystick (null si nadie).
func entry_for_joy(device: int) -> LobbyLogic.Entry:
	if not roster_active:
		return null
	for e: LobbyLogic.Entry in lobby.entries:
		if e.device == device:
			return e
	return null
