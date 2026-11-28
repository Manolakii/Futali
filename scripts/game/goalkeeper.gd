class_name Goalkeeper
extends Node3D
## Arquero IA simple (Fase 3, igual para los dos arcos). Ver ARQUERO_IA.md.
## Se ubica entre la pelota y el centro del arco, ve el tiro cuando sale, espera
## su tiempo de reacción y se tira. Según lo fuerte que viene: la atrapa, la desvía
## o rebota al frente. Si la atrapa, la retiene y se la da al compañero más libre.
## La matemática está en GoalkeeperLogic (código puro).

enum State { POSITIONING, REACTING, DIVING, HOLDING, DOWN }

const MESH_RADIUS := 0.5
const MESH_HEIGHT := 2.0

@export var ball: Ball
## Arco que defiende: -1 izquierda, 1 derecha.
@export var side: float = -1.0
@export var team: int = 0

var field_play: FieldPlay
var stats: GoalkeeperStats
var state: State = State.POSITIONING
var velocity: Vector2 = Vector2.ZERO

var _state_left: float = 0.0
var _smoothed_target: Vector2 = Vector2.ZERO
var _dive_start_z: float = 0.0
var _retouch_left: float = 0.0
var _prev_ball_pos: Vector2 = Vector2.ZERO
var _rng := RandomNumberGenerator.new()

var _visual_root: Node3D
var _label: Label3D


func _ready() -> void:
	# Después de los jugadores y FieldPlay, antes de la pelota.
	process_physics_priority = -3
	_rng.randomize()
	if stats == null:
		stats = Balance.goalkeeper
	_build_visuals()
	reset_position()
	Events.balance_changed.connect(_on_balance_changed)


func ground_position() -> Vector2:
	return Vector2(position.x, position.z)


func goal_x() -> float:
	return side * Balance.field.length * 0.5


## Dónde tiene la pelota cuando la agarra (lo usa Ball).
func hold_point() -> Vector3:
	var p: Vector2 = ground_position() + Vector2(-side, 0.0) * (stats.body_radius + 0.15)
	return Vector3(p.x, 0.8, p.y)


func is_holding() -> bool:
	return state == State.HOLDING


func reset_position() -> void:
	var p := Vector2(goal_x() - side * stats.line_distance, 0.0)
	position = Vector3(p.x, 0.0, p.y)
	_smoothed_target = p
	velocity = Vector2.ZERO
	state = State.POSITIONING
	_retouch_left = 0.0
	if ball != null:
		_prev_ball_pos = ball.state.position


func _physics_process(delta: float) -> void:
	if ball == null:
		return
	var common: GoalkeeperCommon = Balance.goalkeeper_common
	_retouch_left -= delta
	match state:
		State.POSITIONING:
			_update_positioning(delta, common)
			_detect_shot(common)
		State.REACTING:
			# Todavía no "vio" el tiro: no se mueve.
			velocity = Vector2.ZERO
			_state_left -= delta
			if not _shot_still_coming(common):
				state = State.POSITIONING
			elif _state_left <= 0.0:
				state = State.DIVING
				_dive_start_z = position.z
		State.DIVING:
			_update_dive(delta, common)
		State.HOLDING:
			_update_holding(delta, common)
		State.DOWN:
			velocity = Vector2.ZERO
			_state_left -= delta
			if _state_left <= 0.0:
				state = State.POSITIONING

	if ball.super_shot and ball.super_team != team:
		_handle_super_shot()
	elif state != State.HOLDING and state != State.DOWN and _retouch_left <= 0.0:
		_check_contact(common)
	_clamp_to_area(common)
	_prev_ball_pos = ball.state.position
	_update_visuals()


# --- Ubicarse ---

func _update_positioning(delta: float, common: GoalkeeperCommon) -> void:
	var target: Vector2
	var ball_pos: Vector2 = ball.state.position
	if signf(ball_pos.x) != signf(side) and absf(ball_pos.x) > 1.0:
		# La pelota está en la otra mitad: se relaja en el centro del arco.
		target = Vector2(goal_x() - side * stats.line_distance, 0.0)
	else:
		var max_z: float = Balance.field.goal_width * 0.5 + common.post_overstep
		target = GoalkeeperLogic.ideal_position(ball_pos, goal_x(), side, stats.line_distance, max_z, common.near_line_depth)
	var speed: float = stats.lateral_speed
	# Mano a mano: un rival se le viene con la pelota. Sale un poquito a achicar.
	var rush := _rush_target(common)
	if rush != Vector2.INF:
		target = rush
		speed = maxf(stats.lateral_speed, stats.rush_speed)
	# Sigue el punto ideal con un poquito de retraso, sin saltar con cada toque.
	var follow: float = 1.0 - exp(-delta / maxf(0.01, common.follow_delay))
	_smoothed_target = _smoothed_target.lerp(target, follow)
	_move_toward(_smoothed_target, speed, delta)


## Si un rival viene con la pelota de frente y cerca, adónde salir a achicar
## (sobre la línea arco → pelota, sin salir del área chica). Vector2.INF si no.
func _rush_target(common: GoalkeeperCommon) -> Vector2:
	if stats.rush_speed <= 0.0 or field_play == null:
		return Vector2.INF
	var carrier: Player = field_play.controller
	if carrier == null or carrier.team == team:
		return Vector2.INF
	var goal := Vector2(goal_x(), 0.0)
	var to_ball: Vector2 = ball.state.position - goal
	if to_ball.length() > common.rush_trigger_distance or to_ball.x * -side <= 0.5:
		return Vector2.INF
	var out: float = clampf(to_ball.length() - common.rush_keep_distance, stats.line_distance, common.rush_max_out)
	return goal + to_ball.normalized() * out


func _move_toward(target: Vector2, speed: float, delta: float) -> void:
	var to: Vector2 = target - ground_position()
	var step: Vector2 = to.limit_length(speed * delta)
	velocity = step / maxf(delta, 0.0001)
	position += Vector3(step.x, 0.0, step.y)


# --- Ver el tiro ---

## Por dónde va a cruzar: su propia línea si la pelota está adelante, o la línea
## de gol si ya pasó por al lado de él.
func _shot_crossing(common: GoalkeeperCommon) -> GoalkeeperLogic.Crossing:
	var bs := ball.state
	var line_x: float = position.x
	if (bs.position.x - position.x) * -side <= 0.0:
		line_x = goal_x()
	# Ve venir la comba (si no, el colocado era gol seguro).
	var c := GoalkeeperLogic.predict_crossing_curved(bs.position, bs.height, bs.velocity, bs.vertical_speed, bs.spin, line_x, Balance.ball.gravity, common.shot_max_time)
	if not c.valid:
		return c
	var half_goal: float = Balance.field.goal_width * 0.5 + common.goal_margin
	if bs.velocity.length() < common.shot_detect_min_speed or c.time > common.shot_max_time or absf(c.point.y) > half_goal:
		c.valid = false
	return c


func _detect_shot(common: GoalkeeperCommon) -> void:
	if ball.is_held() or ball.is_in_goal() or not _ball_in_field():
		return
	# Una pelota que alguien lleva (conduciendo o barriendo) no es un tiro:
	# si no, se tira antes en el mano a mano.
	if field_play != null and (field_play.controller != null or field_play.tackle_carrier != null):
		return
	var c := _shot_crossing(common)
	if not c.valid:
		return
	var is_cross: bool = GoalkeeperLogic.is_cross_shot(ball.state.position, ground_position(), c.point, common.cross_angle_deg)
	var is_lob: bool = c.height > common.lob_height
	var extra: float = common.one_timer_reaction_extra if ball.one_timer else 0.0
	state = State.REACTING
	_state_left = GoalkeeperLogic.reaction_time(stats.reaction_base, stats.reaction_cross_extra, stats.reaction_lob_extra, is_cross, is_lob, extra)


func _shot_still_coming(common: GoalkeeperCommon) -> bool:
	return _ball_in_field() and _shot_crossing(common).valid


## La pelota todavía no entró al arco (puede estar adelante o al costado del arquero).
func _ball_in_field() -> bool:
	return absf(ball.state.position.x) < Balance.field.length * 0.5


# --- Tirarse ---

func _update_dive(delta: float, common: GoalkeeperCommon) -> void:
	var c := _shot_crossing(common)
	var controlled: bool = field_play != null and field_play.controller != null
	if not c.valid or controlled:
		_finish_dive(common)
		return
	var target := Vector2(position.x, clampf(c.point.y, -common.area_width * 0.5, common.area_width * 0.5))
	# Si la pelota le va a pasar por arriba (una vaselina), retrocede hacia la
	# línea mientras se tira, para llegar cuando la pelota baja.
	if c.height > common.block_max_height:
		var line := GoalkeeperLogic.predict_crossing_curved(ball.state.position, ball.state.height, ball.state.velocity, ball.state.vertical_speed, ball.state.spin, goal_x(), Balance.ball.gravity, common.shot_max_time)
		var back_x: float = goal_x() - side * common.backpedal_line_distance
		target = Vector2(back_x, clampf(line.point.y if line.valid else c.point.y, -common.area_width * 0.5, common.area_width * 0.5))
	_move_toward(target, stats.lateral_speed, delta)


func _finish_dive(common: GoalkeeperCommon) -> void:
	if absf(position.z - _dive_start_z) > common.dive_down_distance:
		state = State.DOWN
		_state_left = stats.ground_time
	else:
		state = State.POSITIONING


## ¿La toca? Con el cuerpo siempre; estirándose solo si se está tirando.
func _check_contact(common: GoalkeeperCommon) -> void:
	if ball.is_held() or ball.is_in_goal():
		return
	var bs := ball.state
	var b: BallSettings = Balance.ball
	if bs.height > stats.height_reach:
		return
	var me: Vector2 = ground_position()
	# Por dónde pasó la pelota en este paso (para no perderse los tiros rápidos).
	var path_dist: float = GoalkeeperLogic.distance_to_segment(me, _prev_ball_pos, bs.position)
	# Con el cuerpo y los brazos abiertos tapa lo que le pasa cerca, aunque no
	# haya llegado a reaccionar (achicando, de cerca, es lo que salva).
	var block_reach: float = common.block_reach if bs.height <= common.block_max_height else 0.0
	var touched: bool = path_dist <= stats.body_radius + block_reach + b.radius
	if not touched and state == State.DIVING:
		# Tirándose llega más lejos, pero menos si la pelota va alta (los ángulos).
		var reach: float = GoalkeeperLogic.reach_at_height(stats.dive_reach, bs.height, common.high_ball_height, common.high_reach_mult)
		touched = path_dist <= reach + b.radius
	if touched and _ball_in_field():
		_save(common)


func _save(common: GoalkeeperCommon) -> void:
	var bs := ball.state
	var speed: float = bs.velocity.length()
	var outcome := GoalkeeperLogic.save_outcome(speed, stats.catch_max_speed, stats.parry_max_speed)
	_retouch_left = common.retouch_delay
	match outcome:
		GoalkeeperLogic.Save.CATCH:
			ball.hold(self)
			state = State.HOLDING
			_state_left = common.hold_time
		GoalkeeperLogic.Save.PARRY:
			# La desvía al costado, hacia una esquina.
			var lateral: float = signf(bs.position.y - position.z)
			if lateral == 0.0:
				lateral = 1.0 if _rng.randf() < 0.5 else -1.0
			var dir := Vector2(-side * 0.5, lateral).normalized()
			ball.kick(dir * speed * common.parry_speed_mult, 2.0, self)
			_finish_dive(common)
		GoalkeeperLogic.Save.REBOUND:
			# Rebote al frente: ¡ojo con el rebote!
			var dir := Vector2(-side, _rng.randf_range(-0.4, 0.4)).normalized()
			ball.kick(dir * _rng.randf_range(common.rebound_speed_min, common.rebound_speed_max), 1.0, self)
			_finish_dive(common)
	Events.keeper_saved.emit(outcome, ball.get_center())


## Súper tiro rival: si ganó el minijuego, se estira y lo tapa (rebote); si no,
## la pelota le rompe las manos.
func _handle_super_shot() -> void:
	if not ball.super_save_ready:
		return
	var bs := ball.state
	var toward_goal: bool = bs.velocity.x * side > 0.0
	var near_line: bool = absf(bs.position.x - position.x) < 1.2
	if not toward_goal or not near_line or not _ball_in_field():
		return
	if absf(bs.position.y) > Balance.field.goal_width * 0.5 + 0.5:
		return # Iba afuera: que siga.
	# ¡Atajadón! Se tira justo donde va la pelota.
	position.z = clampf(bs.position.y, -Balance.goalkeeper_common.area_width * 0.5, Balance.goalkeeper_common.area_width * 0.5)
	_dive_start_z = position.z - 1.0
	var dir := Vector2(-side, _rng.randf_range(-0.6, 0.6)).normalized()
	ball.kick(dir * Balance.super_shot.save_rebound_speed, 2.5, self)
	state = State.DOWN
	_state_left = stats.ground_time
	_retouch_left = Balance.goalkeeper_common.retouch_delay
	Events.keeper_saved.emit(GoalkeeperLogic.Save.REBOUND, ball.get_center())


# --- Con la pelota ---

func _update_holding(delta: float, common: GoalkeeperCommon) -> void:
	velocity = Vector2.ZERO
	_clear_rivals(common)
	_state_left -= delta
	if _state_left <= 0.0:
		_throw(common)


## Mientras la tiene, los rivales no se le pueden acercar.
func _clear_rivals(common: GoalkeeperCommon) -> void:
	if field_play == null:
		return
	var me: Vector2 = ground_position()
	for p: Player in field_play.players:
		if p.team == team:
			continue
		var d: Vector2 = p.ground_position() - me
		if d.length() < common.hold_clear_radius:
			var n: Vector2 = d.normalized() if d.length() > 0.01 else Vector2(-side, 0.0)
			var out: Vector2 = me + n * common.hold_clear_radius
			p.position = Vector3(out.x, 0.0, out.y)


## Saca con un pase fuerte al compañero más libre; si no hay, larga a una esquina.
func _throw(common: GoalkeeperCommon) -> void:
	var origin: Vector2 = ball.state.position
	var target := Vector2(-side * (Balance.field.length * 0.5 - 3.0), (Balance.field.width * 0.5 - 2.0) * (1.0 if _rng.randf() < 0.5 else -1.0))
	if field_play != null:
		var mates: Array[Vector2] = []
		var rivals: Array[Vector2] = []
		for p: Player in field_play.players:
			if p.team == team:
				mates.append(p.ground_position() + p.velocity * Balance.player_base.pass_lead_time)
			else:
				rivals.append(p.ground_position())
		var best: int = GoalkeeperLogic.freest_teammate(mates, rivals, common.marking_radius, goal_x())
		if best >= 0:
			target = mates[best]
	var dir: Vector2 = (target - origin).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2(-side, 0.0)
	ball.release()
	ball.kick(dir * common.throw_speed, common.throw_lift, self)
	Events.ball_kicked.emit(&"keeper", 0.0, ball.get_center())
	_retouch_left = common.retouch_delay
	state = State.POSITIONING


# --- Área y dibujo ---

func _clamp_to_area(common: GoalkeeperCommon) -> void:
	var gx: float = goal_x()
	var x_near: float = gx - side * 0.2
	var x_far: float = gx - side * common.area_length
	position.x = clampf(position.x, minf(x_near, x_far), maxf(x_near, x_far))
	position.z = clampf(position.z, -common.area_width * 0.5, common.area_width * 0.5)


func _update_visuals() -> void:
	_visual_root.scale = Vector3(stats.body_radius / MESH_RADIUS, stats.body_height / MESH_HEIGHT, stats.body_radius / MESH_RADIUS)
	var lean: float = 0.0
	var lean_dir := Vector2(0.0, signf(velocity.y))
	match state:
		State.DIVING:
			lean = deg_to_rad(40.0) if absf(velocity.y) > 0.5 else 0.0
		State.DOWN:
			lean = deg_to_rad(80.0)
			lean_dir = Vector2(0.0, signf(position.z - _dive_start_z))
		State.REACTING:
			lean = deg_to_rad(8.0)
			lean_dir = Vector2(-side, 0.0)
	if lean_dir == Vector2.ZERO:
		lean_dir = Vector2(0.0, 1.0)
	var axis := Vector3(lean_dir.y, 0.0, -lean_dir.x).normalized()
	var scale_basis := Basis.from_scale(_visual_root.scale)
	_visual_root.basis = Basis(axis, lean) * scale_basis if lean != 0.0 else scale_basis
	_label.position.y = stats.body_height + 0.6


func _build_visuals() -> void:
	_visual_root = Node3D.new()
	add_child(_visual_root)
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.2, 0.2, 0.24)
	body_mat.roughness = 0.7
	var capsule := CapsuleMesh.new()
	capsule.radius = MESH_RADIUS
	capsule.height = MESH_HEIGHT
	var body := MeshInstance3D.new()
	body.mesh = capsule
	body.material_override = body_mat
	body.position.y = MESH_HEIGHT * 0.5
	_visual_root.add_child(body)

	# Buzo de arquero: franja del color del equipo, más ancha.
	var shirt_mesh := CylinderMesh.new()
	shirt_mesh.top_radius = MESH_RADIUS * 1.06
	shirt_mesh.bottom_radius = MESH_RADIUS * 1.06
	shirt_mesh.height = MESH_HEIGHT * 0.4
	var shirt_mat := StandardMaterial3D.new()
	shirt_mat.albedo_color = PlayerManager.team_color(team)
	var shirt := MeshInstance3D.new()
	shirt.mesh = shirt_mesh
	shirt.material_override = shirt_mat
	shirt.position.y = MESH_HEIGHT * 0.55
	_visual_root.add_child(shirt)

	# Guantes: dos cubitos blancos a los costados.
	var glove_mat := StandardMaterial3D.new()
	glove_mat.albedo_color = Color(0.95, 0.95, 0.95)
	for s: float in [-1.0, 1.0]:
		var glove_mesh := BoxMesh.new()
		glove_mesh.size = Vector3(0.22, 0.22, 0.22)
		var glove := MeshInstance3D.new()
		glove.mesh = glove_mesh
		glove.material_override = glove_mat
		glove.position = Vector3(0.0, MESH_HEIGHT * 0.6, s * (MESH_RADIUS + 0.12))
		_visual_root.add_child(glove)

	_label = Label3D.new()
	_label.text = stats.display_name
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 48
	_label.outline_size = 10
	_label.modulate = Color(1.0, 1.0, 1.0)
	_label.no_depth_test = true
	add_child(_label)


func _on_balance_changed(_res: Resource) -> void:
	stats = Balance.goalkeeper
