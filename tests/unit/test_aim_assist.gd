extends GutTest
## Tests de la ayuda al apuntar.

var goal: Array[Vector2] = [Vector2(15.0, -2.0), Vector2(15.0, 2.0)]


func test_already_on_target_unchanged() -> void:
	var dir := Vector2(1.0, 0.05).normalized()
	var out := AimAssist.assist(dir, Vector2.ZERO, goal, 8.0, 24.0)
	assert_almost_eq(out.angle(), dir.angle(), 0.0001)


func test_close_miss_is_corrected() -> void:
	# Apunta unos grados afuera del palo: la ayuda lo mete.
	var origin := Vector2.ZERO
	var post_angle: float = (goal[1] - origin).angle()
	var dir := Vector2.from_angle(post_angle + deg_to_rad(5.0))
	var out := AimAssist.assist(dir, origin, goal, 8.0, 24.0)
	assert_almost_eq(out.angle(), post_angle, 0.0001)


func test_correction_limited_to_max() -> void:
	var post_angle: float = goal[1].angle()
	var dir := Vector2.from_angle(post_angle + deg_to_rad(15.0))
	var out := AimAssist.assist(dir, Vector2.ZERO, goal, 8.0, 24.0)
	assert_almost_eq(rad_to_deg(dir.angle() - out.angle()), 8.0, 0.001)


func test_outside_window_unchanged() -> void:
	var dir := Vector2(0.0, 1.0)
	var out := AimAssist.assist(dir, Vector2.ZERO, goal, 8.0, 24.0)
	assert_eq(out, dir)


func test_no_targets_unchanged() -> void:
	var empty: Array[Vector2] = []
	var dir := Vector2(1.0, 1.0).normalized()
	assert_eq(AimAssist.assist(dir, Vector2.ZERO, empty, 8.0, 24.0), dir)
