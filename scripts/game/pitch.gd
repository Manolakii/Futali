class_name Pitch
extends Node3D
## Dibuja la cancha a partir de data/field.tres: piso, líneas, paredes con
## esquinas redondeadas y arcos. Solo es visual; los choques están en ArenaGeometry.

const WALL_THICKNESS := 0.3
const CORNER_SEGMENTS := 8


func _ready() -> void:
	Events.balance_changed.connect(_on_balance_changed)
	rebuild()


func rebuild() -> void:
	for child in get_children():
		child.queue_free()
	var f: FieldSettings = Balance.field
	var hl: float = f.length * 0.5
	var hw: float = f.width * 0.5
	var ghw: float = f.goal_width * 0.5
	var cr: float = clampf(f.corner_radius, 0.0, minf(hl, hw))
	var wall_h: float = f.wall_visual_height

	var floor_mat := _material(Color(0.42, 0.44, 0.46))
	var line_mat := _material(Color(0.92, 0.92, 0.92), true)
	var wall_mat := _material(Color(0.72, 0.74, 0.78))
	var post_mat := _material(Color(1.0, 1.0, 1.0))
	var net_mat := _material(Color(1.0, 1.0, 1.0, 0.18), true)

	# Piso (un poco más grande que la cancha, para que entre el fondo de los arcos).
	_box(Vector3(f.length + f.goal_depth * 2.0 + 2.0, 0.1, f.width + 2.0), Vector3(0.0, -0.05, 0.0), floor_mat)

	# Líneas: mitad de cancha, círculo central y líneas de gol.
	_box(Vector3(0.1, 0.01, f.width), Vector3(0.0, 0.005, 0.0), line_mat)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.1, 0.01, f.goal_width), Vector3(side * hl, 0.005, 0.0), line_mat)
		# Área chica del arquero (de donde no sale).
		var area: GoalkeeperCommon = Balance.goalkeeper_common
		var front_x: float = side * (hl - area.area_length)
		_box(Vector3(0.08, 0.01, area.area_width), Vector3(front_x, 0.005, 0.0), line_mat)
		for zs: float in [-1.0, 1.0]:
			_box(Vector3(area.area_length, 0.01, 0.08), Vector3(side * (hl - area.area_length * 0.5), 0.005, zs * area.area_width * 0.5), line_mat)
	var circle := TorusMesh.new()
	circle.inner_radius = f.center_circle_radius - 0.05
	circle.outer_radius = f.center_circle_radius + 0.05
	circle.rings = 48
	var circle_node := _mesh(circle, Vector3(0.0, 0.0, 0.0), line_mat)
	circle_node.scale = Vector3(1.0, 0.05, 1.0)

	# Paredes laterales (largo) y de fondo (a los costados de cada arco).
	var straight_x: float = hl - cr
	var straight_z: float = hw - cr
	for side: float in [-1.0, 1.0]:
		_box(Vector3(straight_x * 2.0, wall_h, WALL_THICKNESS),
			Vector3(0.0, wall_h * 0.5, side * (hw + WALL_THICKNESS * 0.5)), wall_mat)
		var end_len: float = straight_z - ghw
		if end_len > 0.0:
			for zs: float in [-1.0, 1.0]:
				_box(Vector3(WALL_THICKNESS, wall_h, end_len),
					Vector3(side * (hl + WALL_THICKNESS * 0.5), wall_h * 0.5, zs * (ghw + end_len * 0.5)), wall_mat)

	# Esquinas redondeadas, hechas de pedacitos.
	if cr > 0.01:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var center := Vector3(sx * straight_x, 0.0, sz * straight_z)
				var seg_len: float = (PI * 0.5 * (cr + WALL_THICKNESS * 0.5)) / CORNER_SEGMENTS + 0.05
				for i in CORNER_SEGMENTS:
					var ang: float = (float(i) + 0.5) / CORNER_SEGMENTS * PI * 0.5
					var dir := Vector3(sx * cos(ang), 0.0, sz * sin(ang))
					var node := _box(Vector3(WALL_THICKNESS, wall_h, seg_len),
						center + dir * (cr + WALL_THICKNESS * 0.5) + Vector3.UP * wall_h * 0.5, wall_mat)
					node.rotation.y = atan2(-dir.z, dir.x)

	# Arcos: palos, travesaño y red.
	for side: float in [-1.0, 1.0]:
		var x: float = side * hl
		for zs: float in [-1.0, 1.0]:
			_cylinder(f.post_radius, f.goal_height, Vector3(x, f.goal_height * 0.5, zs * ghw), Vector3.ZERO, post_mat)
		_cylinder(f.post_radius, f.goal_width + f.post_radius * 2.0, Vector3(x, f.goal_height, 0.0), Vector3(PI * 0.5, 0.0, 0.0), post_mat)
		var back_x: float = side * (hl + f.goal_depth)
		_box(Vector3(0.04, f.goal_height, f.goal_width), Vector3(back_x, f.goal_height * 0.5, 0.0), net_mat)
		_box(Vector3(f.goal_depth, 0.04, f.goal_width), Vector3(side * (hl + f.goal_depth * 0.5), f.goal_height, 0.0), net_mat)
		for zs: float in [-1.0, 1.0]:
			_box(Vector3(f.goal_depth, f.goal_height, 0.04), Vector3(side * (hl + f.goal_depth * 0.5), f.goal_height * 0.5, zs * ghw), net_mat)
		# Paredes de atrás del arco, para que no quede un hueco.
		for zs: float in [-1.0, 1.0]:
			_box(Vector3(f.goal_depth, wall_h, WALL_THICKNESS),
				Vector3(side * (hl + f.goal_depth * 0.5), wall_h * 0.5, zs * (ghw + WALL_THICKNESS * 0.5)), wall_mat)


func _material(color: Color, unshaded: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _mesh(mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	add_child(node)
	return node


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return _mesh(box, pos, mat)


func _cylinder(radius: float, height: float, pos: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	var node := _mesh(cyl, pos, mat)
	node.rotation = rot
	return node


func _on_balance_changed(res: Resource) -> void:
	if res == null or res == Balance.field or res == Balance.goalkeeper_common:
		rebuild()
