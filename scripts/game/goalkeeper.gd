class_name Goalkeeper
extends Node3D
## Arquero IA con personalidad (ARQUERO_IA.md): Champaka en el arco izquierdo y
## Pipo en el derecho, cada uno con sus números (data/goalkeepers/).
## Se ubica entre la pelota y el centro del arco, ve el tiro cuando sale, espera
## su tiempo de reacción (más si es cruzado, globo, de su lado ciego o si está
## cansado) y se tira. Según lo fuerte que viene: la atrapa, la desvía, rebota al
## frente o (Champaka) la despeja de panza. De vez en cuando se manda un moco.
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

## Cansancio (0 a 100): sube con cada tiro y baja cuando no le patean.
var fatigue: float = 0.0
## Para el contador de debug: atajadas y goles en contra.
var saves: int = 0
var goals_against: int = 0
## Atajadas seguidas (para el festejo grande).
var _streak: int = 0
## El tiro que viene es de su lado ciego (llega menos).
var _blind_shot: bool = false
## Tiempo de juego, y cuándo fue su último error (-1 = nunca).
var _time: float = 0.0
var _last_blunder: float = -1.0
## Festejo o enojo en curso: &"happy", &"big", &"angry", &"shame", &"huh" o &"".
var _anim: StringName = &""
var _anim_left: float = 0.0
var _bubble_left: float = 0.0

var _visual_root: Node3D
var _body_mat: StandardMaterial3D
var _label: Label3D
var _bubble: Label3D


func _ready() -> void:
	# Después de los jugadores y FieldPlay, antes de la pelota.
	process_physics_priority = -3
	_rng.randomize()
	if stats == null:
		stats = Balance.goalkeepers[clampi(team, 0, 1)]
	_build_visuals()
	reset_position()
	Events.balance_changed.connect(_on_balance_changed)
	Events.goal_scored.connect(_on_goal_scored)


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
	_time += delta
	if state == State.POSITIONING or state == State.HOLDING:
		fatigue = GoalkeeperLogic.fatigue_recover(fatigue, common.fatigue_recover_per_second, delta)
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

	if state != State.HOLDING and state != State.DOWN and _retouch_left <= 0.0:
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
	if rush == Vector2.INF:
		rush = _loose_ball_target()
	if rush != Vector2.INF:
		target = rush
		speed = maxf(stats.lateral_speed, stats.rush_speed)
	# Sigue el punto ideal con un poquito de retraso, sin saltar con cada toque.
	var follow: float = 1.0 - exp(-delta / maxf(0.01, common.follow_delay))
	_smoothed_target = _smoothed_target.lerp(target, follow)
	_move_toward(_smoothed_target, speed, delta)


## Si un rival viene con la pelota de frente y cerca, adónde salir a achicar
## (sobre la línea arco → pelota, sin salir del área chica). Vector2.INF si no.
func _rush_target(_common: GoalkeeperCommon) -> Vector2:
	if stats.rush_speed <= 0.0 or field_play == null:
		return Vector2.INF
	var carrier: Player = field_play.controller
	if carrier == null or carrier.team == team:
		return Vector2.INF
	var goal := Vector2(goal_x(), 0.0)
	var to_ball: Vector2 = ball.state.position - goal
	if to_ball.length() > stats.rush_trigger_distance or to_ball.x * -side <= 0.5:
		return Vector2.INF
	# Último recurso: el delantero se le viene encima. Se tira a los pies.
	if ball.state.position.distance_to(ground_position()) < stats.smother_distance:
		return ball.state.position
	# Sale de a poco a medida que se acerca, siempre sobre la línea pelota → arco,
	# para cerrar el ángulo (como un arquero de verdad).
	var out: float = GoalkeeperLogic.rush_out_distance(to_ball.length(), stats.rush_fraction, stats.line_distance, stats.rush_max_out)
	return goal + to_ball.normalized() * out


## Pelota suelta y cerca (nadie la lleva y no es un tiro): sale a buscarla.
func _loose_ball_target() -> Vector2:
	if stats.loose_ball_distance <= 0.0 or field_play == null or ball.is_held():
		return Vector2.INF
	if field_play.controller != null or field_play.tackle_carrier != null:
		return Vector2.INF
	var bp: Vector2 = ball.state.position
	if ball.state.height > 1.0 or (bp.x - goal_x()) * side > 0.0:
		return Vector2.INF
	if bp.distance_to(ground_position()) > stats.loose_ball_distance:
		return Vector2.INF
	return bp


## Está saliendo a achicar (para abrir más los brazos).
func is_rushing() -> bool:
	return state == State.POSITIONING and _rush_target(Balance.goalkeeper_common) != Vector2.INF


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
	# Del lado del parche, tarda más (y después llega menos).
	_blind_shot = GoalkeeperLogic.is_blind_side(c.point.y, position.z, side, stats.blind_sign)
	if _blind_shot:
		extra += stats.blind_side_extra
		_react(&"huh", "¿Eh?")
	# Cansado, tarda más.
	extra += GoalkeeperLogic.fatigue_reaction_extra(fatigue, common.fatigue_step, common.fatigue_reaction_per_step, common.fatigue_reaction_max)
	fatigue = GoalkeeperLogic.fatigue_after_shot(fatigue, common.fatigue_per_shot, common.fatigue_max)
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
	var arms: float = common.rush_block_reach if is_rushing() else common.block_reach
	var block_reach: float = arms if bs.height <= common.block_max_height else 0.0
	var touched: bool = path_dist <= stats.body_radius + block_reach + b.radius
	if not touched and state == State.DIVING:
		# Tirándose llega más lejos, pero menos si la pelota va alta (los ángulos).
		var reach: float = GoalkeeperLogic.reach_at_height(stats.dive_reach, bs.height, common.high_ball_height, common.high_reach_mult)
		if _blind_shot:
			reach *= stats.blind_side_reach_mult
		touched = path_dist <= reach + b.radius
	if touched and _ball_in_field():
		_save(common)


func _save(common: GoalkeeperCommon) -> void:
	var bs := ball.state
	var speed: float = bs.velocity.length()
	if _try_blunder(common):
		return
	var outcome := GoalkeeperLogic.save_outcome(speed, stats.catch_max_speed, stats.parry_max_speed)
	if outcome != GoalkeeperLogic.Save.CATCH and GoalkeeperLogic.is_belly_clear(speed, bs.height, stats.belly_min_speed, stats.belly_max_height):
		outcome = GoalkeeperLogic.Save.CLEAR
	_retouch_left = common.retouch_delay
	saves += 1
	_streak += 1
	if _streak >= common.streak_saves and _streak % common.streak_saves == 0:
		_react(&"big", _pick(stats.streak_lines))
	else:
		_react(&"happy", _pick(stats.save_lines))
	match outcome:
		GoalkeeperLogic.Save.CLEAR:
			# ¡Panzazo! La despeja de panza, lejos y para adelante.
			var dir := Vector2(-side, _rng.randf_range(-0.5, 0.5)).normalized()
			ball.kick(dir * stats.belly_clear_speed, 3.0, self)
			_finish_dive(common)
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


# --- Errores cómicos ---

## A veces, en una que debería atajar, se manda un moco (como mucho uno por minuto).
## Champaka: se le escapa entre las piernas (solo rasantes). Pipo: la ataja y se tropieza.
func _try_blunder(common: GoalkeeperCommon) -> bool:
	# Solo en un tiro al que se tiró (no cuando le saca la pelota a uno que conduce).
	if not GameSettings.keeper_blunders or state != State.DIVING:
		return false
	if not GoalkeeperLogic.blunder_allowed(_time, _last_blunder, common.blunder_cooldown):
		return false
	if stats.blunder_kind == &"legs" and ball.state.height > 0.5:
		return false
	var chance: float = GoalkeeperLogic.blunder_chance(stats.blunder_chance, fatigue, common.fatigue_step, common.blunder_per_step)
	if _rng.randf() >= chance:
		return false
	_last_blunder = _time
	_streak = 0
	if stats.blunder_kind == &"trip":
		# La agarra... y se tropieza: le queda servida adelante.
		var dir := Vector2(-side, _rng.randf_range(-0.6, 0.6)).normalized()
		ball.kick(dir * 3.5, 0.5, self)
		state = State.DOWN
		_state_left = stats.ground_time + 0.4
	# Entre las piernas: la pelota sigue de largo (no la vuelve a tocar).
	_retouch_left = 0.8
	_react(&"shame", _pick(stats.blunder_lines))
	Events.keeper_blunder.emit(self, ball.get_center())
	return true


# --- Festejos y enojos (menos de 1 s, nunca frenan el juego) ---

func _pick(lines: PackedStringArray) -> String:
	return lines[_rng.randi() % lines.size()] if not lines.is_empty() else ""


func _react(kind: StringName, line: String) -> void:
	_anim = kind
	_anim_left = Balance.goalkeeper_common.reaction_time
	if line != "":
		_bubble.text = line
		_bubble.visible = true
		_bubble_left = maxf(1.6, _anim_left)


func _on_goal_scored(goal_side: int) -> void:
	if float(goal_side) != side:
		return
	goals_against += 1
	_streak = 0
	_react(&"angry", _pick(stats.goal_lines))


## Porcentaje de atajadas (para el contador de debug). -1 si todavía no hubo tiros.
func save_percent() -> float:
	var total: int = saves + goals_against
	return -1.0 if total == 0 else 100.0 * float(saves) / float(total)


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
	var x_far: float = gx - side * (common.area_length + stats.area_extra_out)
	position.x = clampf(position.x, minf(x_near, x_far), maxf(x_near, x_far))
	var half_w: float = common.area_width * 0.5 + stats.area_extra_out
	position.z = clampf(position.z, -half_w, half_w)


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
	_visual_root.position = Vector3.ZERO
	_apply_reaction_visuals()
	_label.position.y = stats.body_height + 0.6
	_bubble.position.y = stats.body_height + 1.15


## Festejos, enojos, el abrazo de oso y el cansancio (todo cortito y visible).
func _apply_reaction_visuals() -> void:
	var dt: float = get_physics_process_delta_time()
	var t: float = Time.get_ticks_msec() * 0.001
	var common: GoalkeeperCommon = Balance.goalkeeper_common
	if _bubble_left > 0.0:
		_bubble_left -= dt
		_bubble.visible = _bubble_left > 0.0
	var base: Color = stats.body_color
	if fatigue >= common.fatigue_visible:
		# Cansado: jadea (sube y baja) y se pone colorado.
		_visual_root.position.y = -0.04 + 0.04 * sin(t * 9.0)
		base = base.lerp(Color(0.85, 0.35, 0.3), 0.35 * fatigue / maxf(1.0, common.fatigue_max))
	_body_mat.albedo_color = base
	if state == State.HOLDING and stats.belly_min_speed > 0.0:
		# Abrazo de oso: la aprieta como a un peluche.
		_visual_root.scale *= Vector3(1.12, 0.93, 1.12)
		_visual_root.basis = Basis.from_scale(_visual_root.scale)
	if _anim_left <= 0.0:
		return
	_anim_left -= dt
	var k: float = clampf(_anim_left / maxf(0.01, common.reaction_time), 0.0, 1.0)
	match _anim:
		&"happy":
			_visual_root.position.y += absf(sin(k * PI * 2.0)) * 0.35
		&"big":
			_visual_root.position.y += absf(sin(k * PI * 3.0)) * 0.6
		&"angry":
			_visual_root.position.x += sin(t * 60.0) * 0.08 * k
			_body_mat.albedo_color = base.lerp(Color(1.0, 0.2, 0.15), 0.6 * k)
		&"shame":
			_visual_root.basis = Basis(Vector3(0.0, 0.0, 1.0) * side, deg_to_rad(25.0) * k) * Basis.from_scale(_visual_root.scale)
		&"huh":
			_visual_root.basis = Basis(Vector3.UP, sin(t * 30.0) * 0.4 * k) * Basis.from_scale(_visual_root.scale)


func _build_visuals() -> void:
	_visual_root = Node3D.new()
	add_child(_visual_root)
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = stats.body_color
	body_mat.roughness = 0.7
	_body_mat = body_mat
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

	if stats.belly_min_speed > 0.0:
		# Champaka: sombrero de hongo, rojo con lunares.
		var cap_mesh := SphereMesh.new()
		cap_mesh.radius = MESH_RADIUS * 1.35
		cap_mesh.height = MESH_RADIUS * 1.3
		cap_mesh.is_hemisphere = true
		var cap_mat := StandardMaterial3D.new()
		cap_mat.albedo_color = Color(0.8, 0.15, 0.12)
		var cap := MeshInstance3D.new()
		cap.mesh = cap_mesh
		cap.material_override = cap_mat
		cap.position.y = MESH_HEIGHT * 0.92
		_visual_root.add_child(cap)
		var dot_mat := StandardMaterial3D.new()
		dot_mat.albedo_color = Color(0.97, 0.95, 0.9)
		for a: float in [0.0, 2.1, 4.2]:
			var dot_mesh := SphereMesh.new()
			dot_mesh.radius = 0.09
			dot_mesh.height = 0.18
			var dot := MeshInstance3D.new()
			dot.mesh = dot_mesh
			dot.material_override = dot_mat
			dot.position = Vector3(cos(a) * MESH_RADIUS * 0.8, MESH_HEIGHT * 0.92 + MESH_RADIUS * 0.4, sin(a) * MESH_RADIUS * 0.8)
			cap.add_child(dot)
			dot.position.y -= MESH_HEIGHT * 0.92
	if stats.blind_sign != 0.0:
		# Pipo: parche negro del lado ciego (mira hacia la cancha, hacia -side en x).
		var patch_mesh := BoxMesh.new()
		patch_mesh.size = Vector3(0.12, 0.22, 0.26)
		var patch_mat := StandardMaterial3D.new()
		patch_mat.albedo_color = Color(0.03, 0.03, 0.03)
		var patch := MeshInstance3D.new()
		patch.mesh = patch_mesh
		patch.material_override = patch_mat
		patch.position = Vector3(-side * MESH_RADIUS * 0.9, MESH_HEIGHT * 0.86, side * stats.blind_sign * MESH_RADIUS * 0.45)
		_visual_root.add_child(patch)

	_bubble = Label3D.new()
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.font_size = 40
	_bubble.outline_size = 10
	_bubble.modulate = Color(1.0, 0.95, 0.6)
	_bubble.no_depth_test = true
	_bubble.visible = false
	add_child(_bubble)

	_label = Label3D.new()
	_label.text = stats.display_name
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 48
	_label.outline_size = 10
	_label.modulate = Color(1.0, 1.0, 1.0)
	_label.no_depth_test = true
	add_child(_label)


func _on_balance_changed(_res: Resource) -> void:
	stats = Balance.goalkeepers[clampi(team, 0, 1)]
