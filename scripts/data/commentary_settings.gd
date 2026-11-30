class_name CommentarySettings
extends Resource
## El relator: sus frases y cada cuánto habla. Los valores están en data/commentary.tres.
## En las frases, {name} es el jugador, {keeper} el arquero y {team} el equipo.

@export_group("Cuándo habla")
## Segundos mínimos entre frases comunes (las importantes, como un gol, pisan siempre).
@export_range(0.0, 10.0, 0.1) var cooldown: float
## Cuánto queda la frase en pantalla.
@export_range(0.5, 8.0, 0.1) var line_time: float
## Probabilidad de comentar una jugada común (barrida, amague, objeto).
@export_range(0.0, 1.0, 0.05) var chatter_chance: float
## Gol desde más lejos que esto (m): suma al grito.
@export_range(5.0, 30.0, 0.5) var long_range_distance: float
## Avisa cuando quedan estos segundos.
@export_range(0.0, 60.0, 1.0) var last_seconds: float

@export_group("Frases")
@export var kickoff: PackedStringArray
@export var goal: PackedStringArray
@export var great_goal: PackedStringArray
@export var own_goal: PackedStringArray
@export var save: PackedStringArray
@export var belly: PackedStringArray
@export var blunder: PackedStringArray
@export var tackle: PackedStringArray
@export var dodge: PackedStringArray
@export var wall: PackedStringArray
@export var item: PackedStringArray
@export var fury: PackedStringArray
@export var mercenary_shot: PackedStringArray
@export var shadow_step: PackedStringArray
@export var wall_pass: PackedStringArray
@export var epic: PackedStringArray
@export var golden_goal: PackedStringArray
@export var last_seconds_lines: PackedStringArray
@export var win: PackedStringArray
@export var draw: PackedStringArray
