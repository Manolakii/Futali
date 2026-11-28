extends GutTest
## Tests de la geometría de la cancha (paredes, esquinas, arcos y palos).

var f: FieldSettings


func before_each() -> void:
	f = FieldSettings.new()
	f.length = 30.0
	f.width = 18.0
	f.corner_radius = 3.0
	f.goal_width = 5.0
	f.goal_height = 2.0
	f.goal_depth = 1.5
	f.post_radius = 0.08
	f.ceiling_height = 6.0


func test_inside_untouched() -> void:
	var c := ArenaGeometry.resolve_circle(Vector2(3.0, 2.0), 0.2, 0.4, f)
	assert_eq(c.position, Vector2(3.0, 2.0))
	assert_eq(c.normals.size(), 0)


func test_side_wall_pushes_back() -> void:
	var c := ArenaGeometry.resolve_circle(Vector2(0.0, 9.5), 0.2, 0.4, f)
	assert_almost_eq(c.position.y, 8.8, 0.001)
	assert_eq(c.normals.size(), 1)
	assert_almost_eq(c.normals[0].y, -1.0, 0.001)


func test_rounded_corner() -> void:
	# Justo en la esquina "cuadrada" no se puede estar: la esquina es redonda.
	var c := ArenaGeometry.resolve_circle(Vector2(14.9, 8.9), 0.2, 0.4, f)
	var corner_center := Vector2(12.0, 6.0)
	assert_almost_eq(c.position.distance_to(corner_center), 2.8, 0.001)


func test_end_wall_blocks_outside_goal_mouth() -> void:
	var c := ArenaGeometry.resolve_circle(Vector2(15.3, 4.0), 0.2, 0.4, f)
	assert_almost_eq(c.position.x, 14.8, 0.001)


func test_low_ball_enters_goal() -> void:
	var c := ArenaGeometry.resolve_circle(Vector2(15.3, 0.0), 0.2, 0.4, f)
	assert_almost_eq(c.position.x, 15.3, 0.001)


func test_high_ball_hits_wall_above_goal() -> void:
	var c := ArenaGeometry.resolve_circle(Vector2(14.95, 0.0), 0.2, 2.5, f)
	assert_almost_eq(c.position.x, 14.8, 0.001)


func test_player_never_enters_goal() -> void:
	var c := ArenaGeometry.resolve_circle(Vector2(15.2, 0.0), 0.4, INF, f)
	assert_almost_eq(c.position.x, 14.6, 0.001)


func test_goal_back_net() -> void:
	var c := ArenaGeometry.resolve_circle(Vector2(-17.0, 0.0), 0.2, 0.4, f)
	assert_almost_eq(c.position.x, -16.3, 0.001)
	assert_true(c.soft[0], "la red es blanda")


func test_post_pushes_ball_out() -> void:
	var c := ArenaGeometry.resolve_circle(Vector2(14.95, 2.5), 0.2, 0.4, f)
	assert_almost_eq(c.position.distance_to(Vector2(15.0, 2.5)), 0.28, 0.001)


func test_goal_side() -> void:
	assert_eq(ArenaGeometry.goal_side(Vector2(15.5, 0.0), 0.2, f), 1)
	assert_eq(ArenaGeometry.goal_side(Vector2(-15.5, 1.0), 0.2, f), -1)
	assert_eq(ArenaGeometry.goal_side(Vector2(15.1, 0.0), 0.2, f), 0, "todavía no pasó entera")
