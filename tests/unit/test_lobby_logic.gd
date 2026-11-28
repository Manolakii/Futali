extends GutTest
## Tests de la pantalla para unirse.

var lobby: LobbyLogic


func before_each() -> void:
	lobby = LobbyLogic.new()


func test_join_takes_colors_in_order_and_balances_teams() -> void:
	var a := lobby.join(0)
	var b := lobby.join(LobbyLogic.KEYBOARD)
	var c := lobby.join(1)
	assert_eq([a.player_index, b.player_index, c.player_index], [0, 1, 2])
	assert_eq(a.team, 0)
	assert_eq(b.team, 1, "va al equipo con menos gente")
	assert_eq(c.team, 0)


func test_cannot_join_twice_or_more_than_four() -> void:
	lobby.join(0)
	assert_null(lobby.join(0))
	lobby.join(1)
	lobby.join(2)
	lobby.join(3)
	assert_null(lobby.join(4), "máximo 4")


func test_leaving_frees_the_color() -> void:
	lobby.join(0)
	lobby.join(1)
	lobby.leave(0)
	var e := lobby.join(5)
	assert_eq(e.player_index, 0, "toma el color libre")


func test_team_max_two() -> void:
	lobby.join(0)
	lobby.join(1)
	lobby.join(2)
	lobby.set_team(1, 0)
	lobby.set_team(2, 0)
	assert_eq(lobby.team_size(0), 2)


func test_character_cycles_and_repeats_allowed() -> void:
	lobby.join(0)
	lobby.join(1)
	lobby.cycle_character(0, -1)
	assert_eq(lobby.find(0).character, 3, "da la vuelta")
	lobby.cycle_character(1, 3)
	assert_eq(lobby.find(1).character, 3, "se pueden repetir")


func test_can_start_needs_everyone_ready() -> void:
	assert_false(lobby.can_start(), "sin nadie no")
	lobby.join(0)
	lobby.join(1)
	lobby.set_ready(0, true)
	assert_false(lobby.can_start())
	lobby.set_ready(1, true)
	assert_true(lobby.can_start())


func test_ready_locks_choices() -> void:
	lobby.join(0)
	lobby.set_ready(0, true)
	lobby.set_team(0, 1)
	lobby.cycle_character(0, 1)
	assert_eq(lobby.find(0).team, 0)
	assert_eq(lobby.find(0).character, 0)
