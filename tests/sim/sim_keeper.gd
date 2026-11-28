extends GutTest
## Simulación (no es un test): patea 400 tiros variados al arquero y mide cuántos ataja.
## Se corre aparte, en modo rápido:
##   godot --headless --fixed-fps 60 -s res://addons/gut/gut_cmdln.gd -gdir=res://tests/sim -gprefix=sim_ -gexit

const SCENE := preload("res://scenes/match.tscn")


func _run_shots(count: int, label: String, tweak: Callable) -> void:
	var scene: Node3D = SCENE.instantiate()
	add_child_autofree(scene)
	var field: FieldPlay = scene.get_node("FieldPlay")
	var ball: Ball = scene.get_node("Ball")
	await wait_physics_frames(2)
	field.fill_mode = FieldPlay.FillMode.DUMMIES
	field.spawn_players()
	tweak.call()
	for p: Player in field.players:
		p.set_physics_process(false)
		p.position = Vector3(-14.0, 0.0, 8.0)
	field.players.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var keeper: Goalkeeper = field.keepers[1]
	var results := {"gol": 0, "atajada": 0, "afuera": 0}
	var by_kind := {}
	for i in count:
		var kind: String = ["rasante", "cargado", "colocado", "globo", "de primera"][i % 5]
		var dist: float = rng.randf_range(3.0, 16.0)
		var ang: float = deg_to_rad(rng.randf_range(-75.0, 75.0))
		var from := Vector2(15.0, 0.0) - Vector2.from_angle(ang) * dist
		var aim_z: float = rng.randf_range(-1.0, 1.0) * (Balance.field.goal_width * 0.5 - 0.3)
		var dir: Vector2 = (Vector2(15.0, aim_z) - from).normalized()
		var speed: float = 22.0
		var lift: float = 0.0
		match kind:
			"cargado": speed = rng.randf_range(27.0, 32.0)
			"colocado": speed = 17.0; lift = 6.5
			"globo": speed = 12.0; lift = 9.0
			"de primera": speed = 22.0 * 1.12
		ball.reset_to_center()
		keeper.reset_position()
		# Conduce hacia el arco medio segundo antes de patear (el arquero se va acomodando).
		var run_dir: Vector2 = (Vector2(15.0, 0.0) - from).normalized()
		ball.state.position = from - run_dir * 3.5
		ball.state.position.x = clampf(ball.state.position.x, -14.0, 14.5)
		ball.state.position.y = clampf(ball.state.position.y, -8.5, 8.5)
		for f in 30:
			ball.state.velocity = run_dir * 7.0
			await wait_physics_frames(1)
		from = ball.state.position
		dir = (Vector2(15.0, aim_z) - from).normalized()
		var before: int = MatchState.rules.score[0]
		if kind == "colocado":
			var target := Vector2(15.0, aim_z)
			var curve := KickLogic.curve_shot(from, target, Vector2(15.0, 0.0), speed, Balance.player_base.placed_curve_deg)
			ball.kick(curve.launch * speed, lift, null)
			ball.state.spin = curve.spin
		else:
			ball.kick(dir * speed, lift, null)
		ball.one_timer = kind == "de primera"
		var outcome := "afuera"
		for f in 120:
			await wait_physics_frames(1)
			if MatchState.rules.score[0] > before:
				outcome = "gol"
				break
			if ball.last_kicker == keeper:
				outcome = "atajada"
				break
		results[outcome] += 1
		if not by_kind.has(kind):
			by_kind[kind] = {"gol": 0, "atajada": 0, "afuera": 0}
		by_kind[kind][outcome] += 1
		if MatchState.is_celebrating():
			MatchState.rules._celebration_elapsed = 99.0
			MatchState.skip_celebration()
		MatchState.rules.time_left = 999.0
	var on_target: int = results["gol"] + results["atajada"]
	gut.p("%s → ataja %d%% de los que van al arco (%s)" % [label, roundi(100.0 * results["atajada"] / maxf(1, on_target)), str(results)])
	for k: String in by_kind:
		var r: Dictionary = by_kind[k]
		gut.p("    %s: ataja %d%% %s" % [k, roundi(100.0 * r["atajada"] / maxf(1, r["gol"] + r["atajada"])), str(r)])
	pass_test("sim")


func test_current() -> void:
	Balance.reload_all()
	await _run_shots(500, "ACTUAL", func() -> void: pass)



## Un rival conduce de verdad hacia el arco (el arquero sale a achicar) y patea.
func _run_carried_shots(count: int, label: String, tweak: Callable, min_dist: float = 5.0, max_dist: float = 11.0) -> void:
	var scene: Node3D = SCENE.instantiate()
	add_child_autofree(scene)
	var field: FieldPlay = scene.get_node("FieldPlay")
	var ball: Ball = scene.get_node("Ball")
	await wait_physics_frames(2)
	field.fill_mode = FieldPlay.FillMode.DUMMIES
	field.spawn_players()
	field.kickoff_pending = false
	field.kickoff_lock_left = 0.0
	tweak.call()
	var shooter: Player = field.players[0]
	for p: Player in field.players:
		p.set_physics_process(false)
		p.position = Vector3(-14.0, 0.0, 8.0 - p.player_index)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var keeper: Goalkeeper = field.keepers[1]
	var by_kind := {}
	for i in count:
		var kind: String = ["rasante", "cargado", "colocado"][i % 3]
		var dist: float = rng.randf_range(min_dist, max_dist)
		var ang: float = deg_to_rad(rng.randf_range(-35.0, 35.0))
		var shot_from := Vector2(15.0, 0.0) - Vector2.from_angle(ang) * dist
		var run_dir: Vector2 = (Vector2(15.0, 0.0) - shot_from).normalized()
		var start: Vector2 = shot_from - run_dir * 5.0
		ball.reset_to_center()
		keeper.reset_position()
		# Conduce 5 m hacia el arco (0,7 s): el arquero lo ve venir y sale.
		var smothered: bool = false
		for f in 42:
			if ball.is_held() or ball.last_kicker == keeper:
				smothered = true # Se tiró a los pies y se la sacó.
				break
			var t: float = float(f) / 42.0
			var me: Vector2 = start.lerp(shot_from, t)
			shooter.position = Vector3(me.x, 0.0, me.y)
			shooter.velocity = run_dir * 7.0
			shooter.facing = run_dir
			ball.state.position = me + run_dir * 0.87
			ball.state.velocity = run_dir * 7.0
			field.controller = shooter
			await wait_physics_frames(1)
		if smothered:
			if not by_kind.has(kind):
				by_kind[kind] = {"gol": 0, "atajada": 0, "afuera": 0}
			by_kind[kind]["atajada"] += 1
			for g in 70:
				await wait_physics_frames(1)
			continue
		var from: Vector2 = ball.state.position
		var aim_z: float = rng.randf_range(-1.0, 1.0) * (Balance.field.goal_width * 0.5 - 0.3)
		var dir: Vector2 = (Vector2(15.0, aim_z) - from).normalized()
		var before: int = MatchState.rules.score[0]
		field.controller = null
		match kind:
			"rasante": ball.kick(dir * 22.0, 0.0, shooter)
			"cargado": ball.kick(dir * 30.0, 0.0, shooter)
			"colocado":
				var curve := KickLogic.curve_shot(from, Vector2(15.0, aim_z), Vector2(15.0, 0.0), 17.0, Balance.player_base.placed_curve_deg)
				ball.kick(curve.launch * 17.0, Balance.player_base.placed_lift, shooter)
				ball.state.spin = curve.spin
		Events.ball_kicked.emit(&"shot", 0.0, ball.get_center())
		var outcome := "afuera"
		for f in 120:
			await wait_physics_frames(1)
			if MatchState.rules.score[0] > before:
				outcome = "gol"
				break
			if ball.last_kicker == keeper:
				outcome = "atajada"
				break
		if not by_kind.has(kind):
			by_kind[kind] = {"gol": 0, "atajada": 0, "afuera": 0}
		by_kind[kind][outcome] += 1
		if MatchState.is_celebrating():
			MatchState.rules._celebration_elapsed = 99.0
			MatchState.skip_celebration()
		MatchState.rules.time_left = 999.0
	gut.p("%s (conduciendo, patea de %.0f a %.0f m)" % [label, min_dist, max_dist])
	for k: String in by_kind:
		var r: Dictionary = by_kind[k]
		gut.p("    %s: ataja %d%% %s" % [k, roundi(100.0 * r["atajada"] / maxf(1, r["gol"] + r["atajada"])), str(r)])
	pass_test("sim")


func test_carried() -> void:
	Balance.reload_all()
	await _run_carried_shots(180, "ACTUAL", func() -> void: pass)



func test_carried_close() -> void:
	Balance.reload_all()
	await _run_carried_shots(120, "ACTUAL", func() -> void: pass, 2.5, 5.0)
