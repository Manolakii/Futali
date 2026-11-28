class_name Ball
extends Node3D
## La pelota. La física está en BallPhysics (código puro); acá solo se dibuja
## y se avisan los eventos (rebotes, goles).

var state := BallPhysics.BallState.new()
## El último que la pateó o la tocó (jugador o arquero).
var last_kicker: Node = null
## El último jugador de campo que la tocó (para saber de quién fue el gol).
var last_player: Node = null
## Quién la tiene en las manos (el arquero), o null.
var holder: Node = null
## Toques de primera encadenados por el equipo `chain_team` (0 = ninguno).
var pass_chain: int = 0
var chain_team: int = -1
## El tiro que va volando es de primera (el arquero reacciona peor).
var one_timer: bool = false
## Segundos desde la última patada.
var time_since_kick: float = 0.0
## El último jugador que la PATEÓ (no cuenta conducirla). Para el "de primera".
var last_kick_player: Node = null
## Súper tiro en vuelo: de qué equipo, y si el arquero lo va a tapar (minijuego).
var super_shot: bool = false
var super_team: int = -1
var super_save_ready: bool = false
## Pase "medio teledirigido": dobla un poco hacia este compañero mientras dure.
var homing_target: Node3D = null
var homing_left: float = 0.0
var homing_rate: float = 0.0

## Ya entró: no vuelve a avisar el gol hasta que vuelva al medio.
var _goal_pending: bool = false
var _mesh: MeshInstance3D
var _shadow: MeshInstance3D
var _shadow_material: StandardMaterial3D
var _trail_mesh := ImmediateMesh.new()
var _trail_material: StandardMaterial3D
var _trail: Array[Vector3] = []
var _ball_material: StandardMaterial3D
var _flash_until_usec: int = 0


func _ready() -> void:
	_build_visuals()
	Events.balance_changed.connect(_on_balance_changed)
	Events.ball_kicked.connect(_on_ball_kicked)
	reset_to_center()


func kick(velocity: Vector2, lift: float, kicker: Node) -> void:
	holder = null
	state.spin = 0.0
	time_since_kick = 0.0
	one_timer = false
	homing_target = null
	clear_super()
	last_kick_player = kicker if kicker is Player else null
	state.velocity = velocity
	if lift > 0.0:
		state.vertical_speed = lift
	mark_touch(kicker)


## Anota quién la tocó último. Si la toca el arquero, se corta la cadena de primera.
func mark_touch(toucher: Node) -> void:
	if toucher != last_kick_player:
		homing_target = null # La tocó otro: se terminó el pase.
		clear_super()
	last_kicker = toucher
	if toucher is Player:
		last_player = toucher
	else:
		reset_chain()


func clear_super() -> void:
	super_shot = false
	super_team = -1
	super_save_ready = false


func reset_chain() -> void:
	pass_chain = 0
	chain_team = -1
	one_timer = false


## El arquero la agarra: queda quieta en sus manos hasta que la suelte.
func hold(by: Node) -> void:
	holder = by
	state.velocity = Vector2.ZERO
	state.vertical_speed = 0.0
	_trail.clear()
	mark_touch(by)


func release() -> void:
	holder = null


func is_held() -> bool:
	return holder != null and is_instance_valid(holder)


func is_in_goal() -> bool:
	return _goal_pending


func reset_to_center() -> void:
	state = BallPhysics.BallState.new()
	_goal_pending = false
	_trail.clear()
	last_kicker = null
	last_player = null
	holder = null
	time_since_kick = 0.0
	last_kick_player = null
	clear_super()
	reset_chain()
	_update_visuals(0.0)
	Events.ball_reset.emit()


func speed() -> float:
	return state.velocity.length()


func get_center() -> Vector3:
	return Vector3(state.position.x, state.height + Balance.ball.radius, state.position.y)


func _physics_process(delta: float) -> void:
	var b: BallSettings = Balance.ball
	var before := state.position
	time_since_kick += delta
	if is_held():
		var hold_point: Vector3 = holder.call("hold_point")
		state.position = Vector2(hold_point.x, hold_point.z)
		state.height = hold_point.y
		_update_visuals(state.position.distance_to(before))
		return
	_apply_homing(delta)
	var r := BallPhysics.step(state, delta, b, Balance.field)

	if r.wall_impact > Balance.feel.wall_fx_min_impact:
		var point := Vector3(r.wall_point.x, state.height + b.radius, r.wall_point.y)
		Events.ball_hit_wall.emit(point, Vector3(r.wall_normal.x, 0.0, r.wall_normal.y), r.wall_impact)

	if r.goal_side != 0 and not _goal_pending:
		_goal_pending = true
		Events.goal_scored.emit(r.goal_side)

	_update_visuals(state.position.distance_to(before))


## Dobla un poquito hacia el compañero al que va el pase (no es un misil).
func _apply_homing(delta: float) -> void:
	if homing_target == null or not is_instance_valid(homing_target):
		homing_target = null
		return
	homing_left -= delta
	var target := Vector2(homing_target.global_position.x, homing_target.global_position.z)
	var to_target: Vector2 = target - state.position
	if homing_left <= 0.0 or to_target.length() < 1.2:
		homing_target = null
		return
	state.velocity = KickLogic.home_velocity(state.velocity, to_target, homing_rate * delta)


func _update_visuals(distance_moved: float) -> void:
	var b: BallSettings = Balance.ball
	position = Vector3.ZERO
	_mesh.position = get_center()
	_mesh.scale = Vector3.ONE * b.radius

	# Que ruede: gira sobre el eje perpendicular al movimiento.
	if distance_moved > 0.0001 and state.velocity.length_squared() > 0.0001:
		var dir := Vector3(state.velocity.x, 0.0, state.velocity.y).normalized()
		var axis := Vector3.UP.cross(dir).normalized()
		_mesh.basis = Basis(axis, distance_moved / b.radius) * _mesh.basis
		_mesh.basis = _mesh.basis.orthonormalized().scaled(Vector3.ONE * b.radius)

	# Sombra: más chica y clara cuanto más alta está la pelota (para leer la altura).
	var shadow_scale: float = 1.0 / (1.0 + state.height * 0.35)
	_shadow.position = Vector3(state.position.x, 0.02, state.position.y)
	_shadow.scale = Vector3.ONE * b.radius * 1.3 * shadow_scale
	_shadow_material.albedo_color.a = 0.55 * shadow_scale

	_update_trail()


func _update_trail() -> void:
	var feel: FeelSettings = Balance.feel
	if speed() > feel.trail_min_speed and not _goal_pending:
		_trail.push_back(get_center())
		while _trail.size() > feel.trail_points:
			_trail.pop_front()
	elif not _trail.is_empty():
		_trail.pop_front()

	_trail_mesh.clear_surfaces()
	if _trail.size() < 2:
		return
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _trail_material)
	var count: int = _trail.size()
	for i in count:
		var p: Vector3 = _trail[i]
		var dir: Vector3 = (_trail[mini(i + 1, count - 1)] - _trail[maxi(i - 1, 0)])
		dir.y = 0.0
		var side: Vector3 = Vector3.UP.cross(dir.normalized()) if dir.length_squared() > 1e-6 else Vector3.RIGHT
		var t: float = float(i) / float(count - 1)
		var half_width: float = feel.trail_width * 0.5 * t * clampf(speed() / 22.0, 0.6, 1.8) * (2.2 if super_shot else 1.0)
		var color := Color(0.4, 0.9, 1.0, 0.75 * t) if one_timer else Color(1.0, 0.95, 0.7, 0.6 * t)
		if super_shot:
			color = PlayerManager.team_color(super_team).lightened(0.4)
			color.a = 0.95 * t
		_trail_mesh.surface_set_color(color)
		_trail_mesh.surface_add_vertex(p - side * half_width)
		_trail_mesh.surface_set_color(color)
		_trail_mesh.surface_add_vertex(p + side * half_width)
	_trail_mesh.surface_end()


func _build_visuals() -> void:
	# Pelota con gajos, para que se vea girar.
	var img := Image.create(64, 32, false, Image.FORMAT_RGB8)
	for x in 64:
		for y in 32:
			var dark: bool = ((x / 8) + (y / 8)) % 2 == 0
			img.set_pixel(x, y, Color(0.12, 0.12, 0.14) if dark else Color(0.97, 0.97, 0.97))
	var ball_mat := StandardMaterial3D.new()
	_ball_material = ball_mat
	ball_mat.emission_enabled = true
	ball_mat.emission = Color(1.0, 0.85, 0.5)
	ball_mat.emission_energy_multiplier = 0.0
	ball_mat.albedo_texture = ImageTexture.create_from_image(img)
	ball_mat.roughness = 0.6
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	_mesh = MeshInstance3D.new()
	_mesh.mesh = sphere
	_mesh.material_override = ball_mat
	add_child(_mesh)

	_shadow_material = StandardMaterial3D.new()
	_shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow_material.albedo_color = Color(0.0, 0.0, 0.0, 0.55)
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.01
	_shadow = MeshInstance3D.new()
	_shadow.mesh = disc
	_shadow.material_override = _shadow_material
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow)

	_trail_material = StandardMaterial3D.new()
	_trail_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_trail_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_trail_material.vertex_color_use_as_albedo = true
	_trail_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var trail_instance := MeshInstance3D.new()
	trail_instance.mesh = _trail_mesh
	trail_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trail_instance)


func _process(_delta: float) -> void:
	# Destello en tiempo real (se ve aunque el juego esté en hitstop).
	var left: float = float(_flash_until_usec - Time.get_ticks_usec()) / 1_000_000.0
	var flash_time: float = maxf(0.001, Balance.feel.kick_flash_time)
	_ball_material.emission_energy_multiplier = clampf(left / flash_time, 0.0, 1.0) * 4.0
	if super_shot:
		# El súper tiro brilla con el color del equipo.
		_ball_material.emission = PlayerManager.team_color(super_team).lightened(0.3)
		_ball_material.emission_energy_multiplier = 3.0 + sin(Time.get_ticks_msec() * 0.03) * 1.5
	else:
		_ball_material.emission = Color(1.0, 0.85, 0.5)


func _on_ball_kicked(kind: StringName, power: float, _position: Vector3) -> void:
	if kind == PlayerInput.SHOT and power >= Balance.feel.hitstop_min_charge:
		_flash_until_usec = Time.get_ticks_usec() + int(Balance.feel.kick_flash_time * 1_000_000.0)


func _on_balance_changed(_res: Resource) -> void:
	_update_visuals(0.0)
