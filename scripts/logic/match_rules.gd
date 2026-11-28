class_name MatchRules
extends RefCounted
## Reglas del partido: marcador, reloj, festejo y gol de oro. Lógica pura.

enum Phase { PLAYING, CELEBRATING, FINISHED }

## Lo que puede devolver tick() o skip_celebration() (se pueden combinar).
const EV_GOLDEN_GOAL := 1
const EV_CELEBRATION_OVER := 2
const EV_FINISHED := 4

var score: Array[int] = [0, 0]
var time_left: float = 0.0
var golden_goal: bool = false
var golden_goal_enabled: bool = true
var phase: Phase = Phase.PLAYING
## Quién saca del medio (el que recibió el último gol, o el sorteado al empezar).
var kickoff_team: int = 0
## 0 o 1; -1 si fue empate o todavía no terminó.
var winner: int = -1

var _celebration_left: float = 0.0
var _celebration_elapsed: float = 0.0
var _end_after_celebration: bool = false


func start(duration: float, first_kickoff_team: int, with_golden_goal: bool = true) -> void:
	score = [0, 0]
	time_left = duration
	golden_goal = false
	golden_goal_enabled = with_golden_goal
	phase = Phase.PLAYING
	kickoff_team = first_kickoff_team
	winner = -1
	_end_after_celebration = false


func tick(dt: float) -> int:
	match phase:
		Phase.PLAYING:
			if golden_goal:
				return 0
			time_left = maxf(0.0, time_left - dt)
			if time_left <= 0.0:
				if score[0] == score[1] and golden_goal_enabled:
					golden_goal = true
					return EV_GOLDEN_GOAL
				_finish()
				return EV_FINISHED
		Phase.CELEBRATING:
			# El reloj se frena durante el festejo.
			_celebration_elapsed += dt
			_celebration_left -= dt
			if _celebration_left <= 0.0:
				return _end_celebration()
	return 0


## Anota un gol. Devuelve false si no se podía (festejo o partido terminado).
func register_goal(team: int, celebration_time: float) -> bool:
	if phase != Phase.PLAYING:
		return false
	score[team] += 1
	kickoff_team = 1 - team
	phase = Phase.CELEBRATING
	_celebration_left = celebration_time
	_celebration_elapsed = 0.0
	_end_after_celebration = golden_goal
	return true


## Corta el festejo si ya pasó el mínimo. Devuelve los eventos (0 si no se pudo).
func skip_celebration(min_time: float) -> int:
	if phase != Phase.CELEBRATING or _celebration_elapsed < min_time:
		return 0
	return _end_celebration()


func is_playing() -> bool:
	return phase == Phase.PLAYING


func is_finished() -> bool:
	return phase == Phase.FINISHED


## "2:59", o "0:00" en el gol de oro.
func clock_text() -> String:
	var secs: int = ceili(time_left)
	return "%d:%02d" % [secs / 60, secs % 60]


func _end_celebration() -> int:
	if _end_after_celebration:
		_finish()
		return EV_CELEBRATION_OVER | EV_FINISHED
	phase = Phase.PLAYING
	return EV_CELEBRATION_OVER


func _finish() -> void:
	phase = Phase.FINISHED
	if score[0] > score[1]:
		winner = 0
	elif score[1] > score[0]:
		winner = 1
	else:
		winner = -1
