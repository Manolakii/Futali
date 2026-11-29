class_name CommentaryLogic
extends RefCounted
## El relator y el grito de gol: qué tan bueno fue el gol, cuántas O lleva el
## grito y qué frase toca. Funciones puras.

## Qué tan bueno fue el gol, de 0 (normalito) a 3 (golazo de otro planeta).
## Suma por el tipo de remate, la distancia, los toques de primera y si fue jugada épica.
static func goal_hype(kind: StringName, distance: float, links: int, epic: bool, long_range: float) -> int:
	var level: int = 0
	match kind:
		&"chilena":
			level = 3
		&"volley", &"header":
			level = 2
		&"placed":
			level = 1
	if distance >= long_range:
		level += 1
	if links >= 2:
		level += 1
	if epic:
		level += 1
	return clampi(level, 0, 3)


## El grito: más largo cuanto mejor el gol.
static func goal_word(level: int) -> String:
	match clampi(level, 0, 3):
		0:
			return "¡GOL!"
		1:
			return "¡GOOOL!"
		2:
			return "¡GOOOOOOOL!"
	return "¡¡GOLAAAAAZO!!"


## Elige una frase al azar sin repetir la anterior (-1 si no hay frases).
static func pick_index(count: int, last: int, roll: float) -> int:
	if count <= 0:
		return -1
	if count == 1:
		return 0
	# Se elige entre las otras (count - 1), salteando la última.
	var i: int = mini(int(roll * float(count - 1)), count - 2)
	if last >= 0 and i >= last:
		i += 1
	return i


## ¿Puede hablar ahora? Lo importante (prioridad 2 o más) pisa a lo que sea igual
## o menos importante; el comentario común (1) espera el cooldown.
static func can_speak(priority: int, current_priority: int, since_last: float, cooldown: float) -> bool:
	if priority > current_priority or (priority >= 2 and priority >= current_priority):
		return true
	return since_last >= cooldown


## Reemplaza {name}, {team}, etc.
static func fill(template: String, vars: Dictionary) -> String:
	return template.format(vars)
