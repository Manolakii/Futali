extends GutTest
## Simulación (no es un test): 90 segundos de partido solo con IA. Cuenta patadas,
## pases, tiros y goles, para ver que la IA juega. Se corre en modo rápido:
##   godot --headless --fixed-fps 60 -s res://addons/gut/gut_cmdln.gd -gdir=res://tests/sim -gprefix=sim_ -gselect=sim_ai_match -gexit

const SCENE := preload("res://scenes/match.tscn")


func test_ai_only_match() -> void:
	Balance.reload_all()
	await _match("ACTUAL", func() -> void: pass)


func _match(label: String, tweak: Callable) -> void:
	tweak.call()
	var scene: Node3D = SCENE.instantiate()
	# Sin cámara lenta ni hitstop: van en tiempo real y la simulación corre más rápido.
	scene.get_node("FeelFx").free()
	add_child_autofree(scene)
	var field: FieldPlay = scene.get_node("FieldPlay")
	await wait_physics_frames(2)
	field.fill_mode = FieldPlay.FillMode.AI
	field.spawn_players()
	field.players[0].make_ai()
	var counts := {}
	var on_count := func(kind: StringName, _p: float, _pos: Vector3) -> void:
		counts[kind] = counts.get(kind, 0) + 1
	Events.ball_kicked.connect(on_count)
	var last_kick := {"kind": &"", "pos": Vector3.ZERO, "keeper_state": -1, "keeper_x": 0.0}
	var goal_log: Array[String] = []
	var on_kick := func(kind: StringName, _p: float, pos: Vector3) -> void:
		if kind == &"keeper":
			return
		var side: float = 1.0 if pos.x > 0.0 else -1.0
		var k: Goalkeeper = field.keepers[1] if side > 0.0 else field.keepers[0]
		last_kick["kind"] = kind
		last_kick["pos"] = pos
		last_kick["keeper_state"] = k.state
		last_kick["keeper_x"] = absf(k.position.x - side * 15.0)
	Events.ball_kicked.connect(on_kick)
	var on_goal := func(goal_side: int) -> void:
		var pos: Vector3 = last_kick["pos"]
		var dist: float = Vector2(pos.x, pos.z).distance_to(Vector2(goal_side * 15.0, 0.0))
		goal_log.append("%s a %.1f m (arquero: estado %d, a %.1f m de la línea)" % [last_kick["kind"], dist, last_kick["keeper_state"], last_kick["keeper_x"]])
	Events.goal_scored.connect(on_goal)
	var item_log := {"ganados": 0, "usados": {}}
	var on_award := func(_pl: Node, _it: StringName) -> void: item_log["ganados"] += 1
	var on_use := func(_pl: Node, it: StringName) -> void: item_log["usados"][it] = item_log["usados"].get(it, 0) + 1
	Events.item_awarded.connect(on_award)
	Events.item_used.connect(on_use)
	var saves := [0]
	var on_save := func(_o: int, _pos: Vector3) -> void: saves[0] += 1
	Events.keeper_saved.connect(on_save)
	var duels := {"amagues": 0, "pared": 0, "volteados": 0}
	var abilities := {}
	var on_ability := func(_p: Node, ab: StringName) -> void: abilities[ab] = abilities.get(ab, 0) + 1
	Events.ability_used.connect(on_ability)
	var on_dodge := func(_p: Node, _pos: Vector3) -> void: duels["amagues"] += 1
	var on_wall := func(_p: Node, _pos: Vector3) -> void: duels["pared"] += 1
	var on_tackled := func(_pos: Vector3) -> void: duels["volteados"] += 1
	Events.tackle_dodged.connect(on_dodge)
	Events.player_wall_stunned.connect(on_wall)
	Events.player_tackled.connect(on_tackled)
	MatchState.rules.time_left = 999.0
	for i in 180:
		await wait_seconds(1.0)
		if MatchState.is_celebrating():
			MatchState.rules._celebration_elapsed = 99.0
			MatchState.skip_celebration()
	gut.p(label + " · 180 s solo IA → goles %s, atajadas %d, patadas %s" % [str(MatchState.rules.score), saves[0], str(counts)])
	for g: String in goal_log:
		gut.p("    gol: " + g)
	gut.p("    objetos: ganados %d, usados %s" % [item_log["ganados"], str(item_log["usados"])])
	gut.p("    choques: %s" % str(duels))
	gut.p("    habilidades: %s" % str(abilities))
	Events.ability_used.disconnect(on_ability)
	for k: Goalkeeper in field.keepers:
		gut.p("    %s: %d atajadas, %d goles en contra (%d %%), cansancio final %d" % [k.stats.display_name, k.saves, k.goals_against, roundi(k.save_percent()), roundi(k.fatigue)])
	Events.tackle_dodged.disconnect(on_dodge)
	Events.player_wall_stunned.disconnect(on_wall)
	Events.player_tackled.disconnect(on_tackled)
	Events.item_awarded.disconnect(on_award)
	Events.item_used.disconnect(on_use)
	Events.ball_kicked.disconnect(on_count)
	Events.ball_kicked.disconnect(on_kick)
	Events.goal_scored.disconnect(on_goal)
	Events.keeper_saved.disconnect(on_save)
	pass_test("sim")
