extends GutTest
## Simulación (no es un test): 90 segundos de partido solo con IA. Cuenta patadas,
## pases, tiros y goles, para ver que la IA juega. Se corre en modo rápido:
##   godot --headless --fixed-fps 60 -s res://addons/gut/gut_cmdln.gd -gdir=res://tests/sim -gprefix=sim_ -gselect=sim_ai_match -gexit

const SCENE := preload("res://scenes/match.tscn")


func test_ai_only_match() -> void:
	Balance.reload_all()
	var scene: Node3D = SCENE.instantiate()
	add_child_autofree(scene)
	var field: FieldPlay = scene.get_node("FieldPlay")
	await wait_physics_frames(2)
	field.fill_mode = FieldPlay.FillMode.AI
	field.spawn_players()
	field.players[0].make_ai()
	var counts := {}
	Events.ball_kicked.connect(func(kind: StringName, _p: float, _pos: Vector3) -> void:
		counts[kind] = counts.get(kind, 0) + 1)
	var saves := [0]
	Events.keeper_saved.connect(func(_o: int, _pos: Vector3) -> void: saves[0] += 1)
	MatchState.rules.time_left = 999.0
	for i in 90:
		await wait_seconds(1.0)
		if MatchState.is_celebrating():
			MatchState.rules._celebration_elapsed = 99.0
			MatchState.skip_celebration()
	gut.p("90 s solo IA → goles %s, atajadas %d, patadas %s" % [str(MatchState.rules.score), saves[0], str(counts)])
	pass_test("sim")
