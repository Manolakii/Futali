extends GutTest
## Tests del marcador, el reloj, el festejo y el gol de oro.

var r: MatchRules


func before_each() -> void:
	r = MatchRules.new()
	r.start(180.0, 0)


func test_starts_clean() -> void:
	assert_eq(r.score, [0, 0])
	assert_eq(r.time_left, 180.0)
	assert_true(r.is_playing())
	assert_eq(r.clock_text(), "3:00")


func test_clock_runs() -> void:
	r.tick(1.5)
	assert_almost_eq(r.time_left, 178.5, 0.001)
	assert_eq(r.clock_text(), "2:59")


func test_goal_scores_and_other_team_kicks_off() -> void:
	assert_true(r.register_goal(0, 2.5))
	assert_eq(r.score, [1, 0])
	assert_eq(r.kickoff_team, 1, "saca el que recibió el gol")
	assert_eq(r.phase, MatchRules.Phase.CELEBRATING)


func test_clock_stops_during_celebration() -> void:
	r.register_goal(1, 2.5)
	r.tick(1.0)
	assert_eq(r.time_left, 180.0)
	assert_false(r.register_goal(0, 2.5), "no hay goles en el festejo")


func test_celebration_ends_by_itself() -> void:
	r.register_goal(0, 2.5)
	assert_eq(r.tick(1.0), 0)
	assert_eq(r.tick(1.6), MatchRules.EV_CELEBRATION_OVER)
	assert_true(r.is_playing())


func test_celebration_skip_needs_min_time() -> void:
	r.register_goal(0, 2.5)
	r.tick(0.1)
	assert_eq(r.skip_celebration(0.4), 0, "muy pronto")
	r.tick(0.4)
	assert_eq(r.skip_celebration(0.4), MatchRules.EV_CELEBRATION_OVER)


func test_time_up_with_winner() -> void:
	r.register_goal(1, 0.0)
	r.tick(0.01)
	assert_eq(r.tick(200.0), MatchRules.EV_FINISHED)
	assert_true(r.is_finished())
	assert_eq(r.winner, 1)


func test_time_up_tied_goes_golden_goal() -> void:
	assert_eq(r.tick(200.0), MatchRules.EV_GOLDEN_GOAL)
	assert_true(r.golden_goal)
	assert_true(r.is_playing())
	assert_eq(r.tick(10.0), 0, "en el gol de oro el reloj no corre")


func test_golden_goal_wins_after_celebration() -> void:
	r.tick(200.0)
	r.register_goal(0, 2.5)
	assert_false(r.is_finished(), "primero se festeja")
	var ev: int = r.tick(3.0)
	assert_true((ev & MatchRules.EV_FINISHED) != 0)
	assert_eq(r.winner, 0)


func test_without_golden_goal_tie_ends() -> void:
	r.start(60.0, 0, false)
	assert_eq(r.tick(61.0), MatchRules.EV_FINISHED)
	assert_eq(r.winner, -1, "empate")


func test_goal_target_mode() -> void:
	r.start(0.0, 0, true, 3)
	assert_eq(r.clock_text(), "A 3 goles")
	assert_eq(r.tick(500.0), 0, "sin reloj")
	for i in 2:
		r.register_goal(1, 0.0)
		r.tick(0.01)
	assert_true(r.is_playing())
	r.register_goal(1, 2.5)
	var ev: int = r.tick(3.0)
	assert_true((ev & MatchRules.EV_FINISHED) != 0, "llegó a 3")
	assert_eq(r.winner, 1)


func test_clock_held_stops_time() -> void:
	r.start(60.0, 0)
	r.clock_held = true
	assert_eq(r.tick(30.0), 0)
	assert_eq(r.time_left, 60.0, "frenado")
	r.clock_held = false
	r.tick(10.0)
	assert_eq(r.time_left, 50.0)


func test_clock_held_cannot_end_match() -> void:
	r.start(3.0, 0)
	r.register_goal(0, 0.1)
	r.tick(0.2)
	r.clock_held = true
	assert_eq(r.tick(100.0), 0, "esperando el saque no termina")
	assert_true(r.is_playing())
