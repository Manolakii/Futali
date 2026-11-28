class_name LobbyLogic
extends RefCounted
## La pantalla de "apretá un botón para unirte": quién se unió, con qué
## dispositivo, en qué equipo, con qué personaje y si está listo. Lógica pura.

const MAX_PLAYERS := 4
## Dispositivo del teclado (los joysticks usan su número, 0 o más).
const KEYBOARD := -1


class Entry:
	## 0 = P1 (azul), 1 = P2 (rojo), 2 = P3 (verde lima), 3 = P4 (amarillo).
	var player_index: int = 0
	## KEYBOARD o el número de joystick.
	var device: int = KEYBOARD
	var team: int = 0
	var character: int = 0
	var ready: bool = false


var entries: Array[Entry] = []
var character_count: int = 4


func find(device: int) -> Entry:
	for e: Entry in entries:
		if e.device == device:
			return e
	return null


## Se une el dispositivo. Toma el primer color libre y el equipo con menos gente.
## Devuelve null si ya estaba o si no hay lugar.
func join(device: int) -> Entry:
	if find(device) != null or entries.size() >= MAX_PLAYERS:
		return null
	var e := Entry.new()
	e.device = device
	e.player_index = _free_index()
	e.team = 0 if team_size(0) <= team_size(1) else 1
	entries.append(e)
	entries.sort_custom(func(a: Entry, b: Entry) -> bool: return a.player_index < b.player_index)
	return e


func leave(device: int) -> bool:
	var e := find(device)
	if e == null:
		return false
	entries.erase(e)
	return true


func set_team(device: int, team: int) -> void:
	var e := find(device)
	if e != null and not e.ready and team_size(team) < MAX_PLAYERS / 2:
		e.team = team


func cycle_character(device: int, step: int) -> void:
	var e := find(device)
	if e != null and not e.ready:
		e.character = posmod(e.character + step, character_count)


func set_ready(device: int, value: bool) -> void:
	var e := find(device)
	if e != null:
		e.ready = value


func team_size(team: int) -> int:
	return entries.filter(func(e: Entry) -> bool: return e.team == team).size()


## Se puede empezar si hay al menos uno, todos están listos y ningún equipo
## tiene más de 2. (Con uno solo es práctica contra el arquero.)
func can_start() -> bool:
	if entries.is_empty():
		return false
	for e: Entry in entries:
		if not e.ready:
			return false
	return team_size(0) <= MAX_PLAYERS / 2 and team_size(1) <= MAX_PLAYERS / 2


func _free_index() -> int:
	for i in MAX_PLAYERS:
		var used: bool = false
		for e: Entry in entries:
			if e.player_index == i:
				used = true
		if not used:
			return i
	return -1
