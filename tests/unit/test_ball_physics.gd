extends GutTest
## Tests de la física de la pelota.

const DT := 1.0 / 60.0

var b: BallSettings
var f: FieldSettings


func before_each() -> void:
	b = BallSettings.new()
	b.radius = 0.2
	b.max_speed = 36.0
	b.gravity = 15.0
	b.air_drag = 0.0
	b.ceiling_restitution = 0.4
	b.ground_friction = 3.0
	b.ground_drag = 0.15
	b.ground_restitution = 0.5
	b.ground_bounce_min_speed = 1.5
	b.ground_bounce_keep = 1.0
	b.wall_restitution = 0.75
	b.wall_tangent_keep = 1.0
	b.net_restitution = 0.1
	b.air_spin_decay = 0.0
	b.ground_spin_decay = 4.0
	f = FieldSettings.new()
	f.length = 30.0
	f.width = 18.0
	f.corner_radius = 3.0
	f.goal_width = 5.0
	f.goal_height = 2.0
	f.goal_depth = 1.5
	f.post_radius = 0.08
	f.ceiling_height = 6.0


func _run(s: BallPhysics.BallState, seconds: float) -> void:
	for i in int(seconds / DT):
		BallPhysics.step(s, DT, b, f)


func test_rolling_ball_stops() -> void:
	var s := BallPhysics.BallState.new()
	s.velocity = Vector2(5.0, 0.0)
	_run(s, 5.0)
	assert_eq(s.velocity, Vector2.ZERO)
	assert_gt(s.position.x, 0.0)


func test_speed_is_capped() -> void:
	var s := BallPhysics.BallState.new()
	s.velocity = Vector2(100.0, 0.0)
	BallPhysics.step(s, DT, b, f)
	assert_lte(s.velocity.length(), 36.0)


func test_ball_bounces_on_ground_and_settles() -> void:
	var s := BallPhysics.BallState.new()
	s.height = 3.0
	var bounced := false
	for i in 300:
		var r := BallPhysics.step(s, DT, b, f)
		if r.ground_impact > 0.0:
			bounced = true
	assert_true(bounced, "picó al menos una vez")
	assert_true(s.is_grounded(), "terminó quieta en el piso")


func test_wall_bounce_loses_energy() -> void:
	var s := BallPhysics.BallState.new()
	s.position = Vector2(0.0, 8.0)
	s.velocity = Vector2(0.0, 20.0)
	var hit := false
	for i in 10:
		var r := BallPhysics.step(s, DT, b, f)
		if r.wall_impact > 0.0:
			hit = true
			break
	assert_true(hit)
	assert_lt(s.velocity.y, 0.0, "ahora va para el otro lado")
	assert_lt(absf(s.velocity.y), 20.0 * 0.76, "perdió energía")


func test_ceiling() -> void:
	var s := BallPhysics.BallState.new()
	s.vertical_speed = 30.0
	for i in 60:
		BallPhysics.step(s, DT, b, f)
		assert_lte(s.height + b.radius * 2.0, f.ceiling_height + 0.0001)


func test_fast_shot_does_not_go_through_post() -> void:
	# Tiro rapidísimo directo al palo: tiene que rebotar, no atravesarlo.
	var s := BallPhysics.BallState.new()
	s.position = Vector2(10.0, 2.5)
	s.velocity = Vector2(36.0, 0.0)
	for i in 30:
		BallPhysics.step(s, DT, b, f)
	assert_lt(s.position.x, 15.0)


func test_goal_detected() -> void:
	var s := BallPhysics.BallState.new()
	s.position = Vector2(12.0, 0.0)
	s.velocity = Vector2(20.0, 0.0)
	var side := 0
	for i in 30:
		var r := BallPhysics.step(s, DT, b, f)
		if r.goal_side != 0:
			side = r.goal_side
			break
	assert_eq(side, 1)


func test_high_shot_is_not_goal() -> void:
	var s := BallPhysics.BallState.new()
	s.position = Vector2(13.0, 0.0)
	s.height = 3.0
	s.velocity = Vector2(20.0, 0.0)
	var r := BallPhysics.step(s, DT, b, f)
	for i in 10:
		r = BallPhysics.step(s, DT, b, f)
		assert_eq(r.goal_side, 0)


func test_spin_curves_the_ball() -> void:
	b.air_spin_decay = 0.0
	b.ground_spin_decay = 4.0
	var s := BallPhysics.BallState.new()
	s.height = 1.0
	s.vertical_speed = 5.0
	s.velocity = Vector2(15.0, 0.0)
	s.spin = 1.0
	for i in 20:
		BallPhysics.step(s, DT, b, f)
	assert_gt(s.velocity.y, 0.5, "dobló")


func test_wall_kills_spin() -> void:
	var s := BallPhysics.BallState.new()
	s.position = Vector2(0.0, 8.0)
	s.velocity = Vector2(0.0, 20.0)
	s.spin = 2.0
	for i in 10:
		BallPhysics.step(s, DT, b, f)
	assert_eq(s.spin, 0.0)
