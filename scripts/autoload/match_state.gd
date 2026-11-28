extends Node
## Estado del partido: marcador, reloj y gol de oro.
## Las reglas están en MatchRules (lógica pura); acá se avanza el reloj y se
## avisan los cambios por Events.

var rules := MatchRules.new()
var running: bool = false


## Empieza un partido nuevo con los números de data/match.tres.
func start(first_kickoff_team: int) -> void:
	var m: MatchSettings = Balance.match_settings
	var seconds: float = m.duration_seconds
	var goals: int = 0
	if PlayerManager.roster_active:
		var option: Dictionary = PlayerManager.current_option()
		seconds = option["seconds"]
		goals = option["goals"]
	rules = MatchRules.new()
	rules.start(seconds, first_kickoff_team, m.golden_goal, goals)
	rules.practice = PlayerManager.practice_mode() != &""
	running = true
	Events.match_started.emit()
	Events.score_changed.emit(rules.score)


func stop() -> void:
	running = false


func is_playing() -> bool:
	return running and rules.is_playing()


func is_celebrating() -> bool:
	return running and rules.phase == MatchRules.Phase.CELEBRATING


## Anota el gol del equipo `team`. `scorer` es el último jugador que la tocó.
func register_goal(team: int, scorer: Node) -> bool:
	if not running:
		return false
	if not rules.register_goal(team, Balance.match_settings.celebration_time):
		return false
	Events.score_changed.emit(rules.score)
	Events.goal_celebration_started.emit(team, scorer)
	return true


func skip_celebration() -> void:
	if running:
		_handle(rules.skip_celebration(Balance.match_settings.celebration_min_time))


func _physics_process(delta: float) -> void:
	if running:
		_handle(rules.tick(delta))


func _handle(events: int) -> void:
	if events & MatchRules.EV_GOLDEN_GOAL:
		Events.golden_goal_started.emit()
	if events & MatchRules.EV_CELEBRATION_OVER and not events & MatchRules.EV_FINISHED:
		Events.goal_celebration_finished.emit(rules.kickoff_team)
	if events & MatchRules.EV_FINISHED:
		running = false
		Events.match_finished.emit(rules.winner)
