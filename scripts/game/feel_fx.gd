class_name FeelFx
extends Node
## Reacciona a los eventos con "feel": hitstop, sacudida de cámara, partículas y
## la jugada épica (cámara lenta desde que patea hasta que se define el tiro).
## Es el único que toca Engine.time_scale.

@export var camera_rig: CameraRig
@export var ball: Ball

var _hitstop_until_usec: int = 0
## Jugada épica en curso: quién pateó, cuándo empezó, y si ya fue gol (cuándo termina).
var _epic_active: bool = false
var _epic_kicker: Node = null
var _epic_start_usec: int = 0
var _epic_end_usec: int = 0
var _epic_ready_usec: int = 0
## Adonde va el tiro (en la línea de gol), para que la cámara mire la jugada entera.
var _epic_goal_point: Vector3 = Vector3.ZERO
## La cámara lenta es la del gol (más lenta, con la cámara encima del arco).
var _goal_slowmo: bool = false


func _ready() -> void:
	Events.ball_kicked.connect(_on_ball_kicked)
	Events.ball_hit_wall.connect(_on_ball_hit_wall)
	Events.goal_scored.connect(_on_goal_scored)
	Events.player_tackled.connect(_on_player_tackled)
	Events.one_touch_kick.connect(_on_one_touch_kick)
	Events.aerial_strike.connect(_on_aerial_strike)
	Events.tackle_dodged.connect(_on_tackle_dodged)
	Events.keeper_saved.connect(_on_keeper_saved)
	Events.ability_used.connect(_on_ability_used)
	Events.player_wall_stunned.connect(_on_player_wall_stunned)


func hitstop(duration: float) -> void:
	if duration <= 0.0:
		return
	_hitstop_until_usec = maxi(_hitstop_until_usec, Time.get_ticks_usec() + int(duration * 1_000_000.0))
	_apply_time_scale()


func shake(amount: float) -> void:
	if camera_rig != null:
		camera_rig.add_shake(amount)


func is_epic() -> bool:
	return _epic_active


## La velocidad del juego sale de acá: hitstop > jugada épica > normal.
func _apply_time_scale() -> void:
	var now: int = Time.get_ticks_usec()
	if _hitstop_until_usec > now:
		Engine.time_scale = Balance.feel.hitstop_time_scale
	elif _epic_active:
		Engine.time_scale = Balance.feel.goal_slowmo_scale if _goal_slowmo else Balance.feel.epic_time_scale
	else:
		Engine.time_scale = 1.0


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	if _hitstop_until_usec > 0 and now >= _hitstop_until_usec:
		_hitstop_until_usec = 0
	if _epic_active and _epic_should_end(now):
		_end_epic()
	elif _epic_active:
		_update_epic_camera()
	_apply_time_scale()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


# --- Jugada épica ---

## Si la patada lo merece (chilena, volea o bombazo al arco o al palo), arranca
## la cámara lenta, que dura hasta que el tiro se define.
func _maybe_start_epic(kind: StringName, power: float) -> void:
	if ball == null or _epic_active or Time.get_ticks_usec() < _epic_ready_usec:
		return
	var feel: FeelSettings = Balance.feel
	var f: FieldSettings = Balance.field
	var bs := ball.state
	if absf(bs.velocity.x) < 1.0:
		return
	var goal_x: float = signf(bs.velocity.x) * f.length * 0.5
	var c := GoalkeeperLogic.predict_crossing_curved(bs.position, bs.height, bs.velocity, bs.vertical_speed, bs.spin, goal_x, Balance.ball.gravity, 2.5)
	var on_target: bool = EpicLogic.heads_to_goal(c, f.goal_width * 0.5, f.goal_height, Balance.ball.radius * 2.0, feel.epic_post_margin)
	var distance: float = bs.position.distance_to(Vector2(goal_x, 0.0))
	if not EpicLogic.is_epic(kind, power, feel.epic_min_power, on_target, distance, feel.epic_max_distance):
		return
	_epic_active = true
	_epic_kicker = ball.last_kicker
	_epic_start_usec = Time.get_ticks_usec()
	_epic_end_usec = 0
	_epic_goal_point = Vector3(goal_x, 0.0, c.point.y)
	if camera_rig != null:
		camera_rig.focus_active = true
		_update_epic_camera()
	Events.epic_moment_started.emit()
	_apply_time_scale()


## Termina cuando se define: la tocó otro (el arquero o un defensor), se va para
## otro lado, se frena, pasó el tiempo máximo, o un ratito después del gol.
func _epic_should_end(now: int) -> bool:
	var feel: FeelSettings = Balance.feel
	if ball == null or not is_instance_valid(ball):
		return true
	if _epic_end_usec > 0:
		return now >= _epic_end_usec
	if float(now - _epic_start_usec) / 1_000_000.0 > feel.epic_max_time:
		return true
	if ball.is_in_goal():
		_epic_end_usec = now + int(feel.epic_goal_tail * 1_000_000.0)
		return false
	if ball.last_kicker != _epic_kicker or ball.is_held():
		return true
	return ball.speed() < 4.0


func _end_epic() -> void:
	_epic_active = false
	_goal_slowmo = false
	_epic_kicker = null
	_epic_ready_usec = Time.get_ticks_usec() + int(Balance.feel.epic_cooldown * 1_000_000.0)
	if camera_rig != null:
		camera_rig.focus_active = false
		camera_rig.focus_zoom = -1.0
	Events.epic_moment_ended.emit()


## La cámara mira entre la pelota y adonde va: se ve el tiro y el arco a la vez,
## y a medida que la pelota llega, el punto se va hacia el arco.
func _update_epic_camera() -> void:
	if camera_rig == null or ball == null:
		return
	var b: Vector3 = ball.get_center()
	camera_rig.focus_point = Vector3(b.x, 0.0, b.z).lerp(_epic_goal_point, Balance.feel.epic_camera_lead)


func _on_ball_kicked(kind: StringName, power: float, kick_position: Vector3) -> void:
	# Tiro cargado: hitstop, sacudida y chispas proporcionales a la carga.
	var feel: FeelSettings = Balance.feel
	if kind != PlayerInput.SHOT:
		return
	_maybe_start_epic(kind, power)
	if power >= feel.hitstop_min_charge:
		hitstop(feel.hitstop_charged_shot * power)
		shake(feel.shake_charged_shot * power)
		_burst(kick_position, Vector3.UP, feel.kick_particles, 8.0 + power * 6.0, Color(1.0, 0.85, 0.4))
	else:
		shake(feel.shake_shot)


func _on_ball_hit_wall(pos: Vector3, normal: Vector3, impact: float) -> void:
	var feel: FeelSettings = Balance.feel
	if impact >= feel.wall_shake_min_impact:
		shake(feel.shake_wall_hit)
	_spawn_wall_particles(pos, normal, impact)


func _on_player_tackled(pos: Vector3) -> void:
	var feel: FeelSettings = Balance.feel
	hitstop(feel.hitstop_tackle)
	shake(feel.shake_tackle)
	_burst(pos, Vector3.UP, feel.kick_particles / 2, 6.0, Color(1.0, 1.0, 1.0))


func _on_one_touch_kick(links: int, pos: Vector3) -> void:
	var feel: FeelSettings = Balance.feel
	hitstop(feel.hitstop_one_timer)
	shake(feel.shake_one_timer * links)
	_burst(pos, Vector3.UP, feel.kick_particles / 2 + links * 4, 6.0 + links * 2.0, Color(0.4, 0.9, 1.0))


func _on_aerial_strike(kind: StringName, pos: Vector3) -> void:
	var feel: FeelSettings = Balance.feel
	hitstop(feel.hitstop_aerial)
	shake(feel.shake_aerial)
	_burst(pos, Vector3.UP, feel.kick_particles, 9.0, Color(1.0, 1.0, 0.6))
	_maybe_start_epic(kind, 1.0)


func _on_ability_used(p: Node, ability: StringName) -> void:
	var feel: FeelSettings = Balance.feel
	var pos: Vector3 = (p as Node3D).global_position + Vector3.UP * 0.8
	match ability:
		&"fury":
			# El rugido de Tali.
			shake(feel.shake_wall_stun)
			hitstop(feel.hitstop_tackle)
			_burst(pos, Vector3.UP, feel.kick_particles * 2, 9.0, Color(1.0, 0.25, 0.1))
		&"shadow_step":
			_burst(pos, Vector3.UP, feel.kick_particles, 4.0, Color(0.55, 0.25, 0.85))
		&"wall_pass":
			_burst(pos, Vector3.UP, feel.kick_particles / 2, 4.0, Color(0.6, 0.85, 1.0))


func _on_keeper_saved(outcome: int, pos: Vector3) -> void:
	if outcome == GoalkeeperLogic.Save.CLEAR:
		# ¡PLOF! El panzazo de Champaka se siente.
		hitstop(Balance.feel.hitstop_tackle)
		shake(Balance.feel.shake_wall_stun)
		_burst(pos, Vector3.UP, Balance.feel.kick_particles, 8.0, Color(0.6, 1.0, 0.5))


func _on_tackle_dodged(_dodger: Node, pos: Vector3) -> void:
	var feel: FeelSettings = Balance.feel
	hitstop(feel.hitstop_dodge)
	shake(feel.shake_dodge)
	_burst(pos, Vector3.UP, feel.kick_particles / 2, 5.0, Color(0.6, 1.0, 1.0))


func _on_player_wall_stunned(_p: Node, pos: Vector3) -> void:
	var feel: FeelSettings = Balance.feel
	hitstop(feel.hitstop_wall_stun)
	shake(feel.shake_wall_stun)
	_burst(pos, Vector3.UP, feel.kick_particles, 7.0, Color(1.0, 0.9, 0.3))


func _on_goal_scored(_side: int) -> void:
	var feel: FeelSettings = Balance.feel
	shake(feel.shake_goal)
	_burst(ball.get_center() if ball != null else Vector3.ZERO, Vector3.UP, feel.kick_particles * 3, 12.0, Color(1.0, 0.85, 0.3))
	_start_goal_slowmo()


## Gol: todo en cámara lenta un ratito, con la cámara encima del arco.
## Si venía una jugada épica, la estira.
func _start_goal_slowmo() -> void:
	var feel: FeelSettings = Balance.feel
	if ball == null or feel.goal_slowmo_time <= 0.0:
		return
	var now: int = Time.get_ticks_usec()
	var was_active: bool = _epic_active
	_epic_active = true
	_goal_slowmo = true
	_epic_kicker = ball.last_kicker
	if not was_active:
		_epic_start_usec = now
	_epic_end_usec = now + int(feel.goal_slowmo_time * 1_000_000.0)
	var b: Vector3 = ball.get_center()
	_epic_goal_point = Vector3(b.x, 0.0, b.z)
	if camera_rig != null:
		camera_rig.focus_active = true
		camera_rig.focus_zoom = feel.goal_camera_zoom
		_update_epic_camera()
	if not was_active:
		Events.epic_moment_started.emit()
	_apply_time_scale()


func _spawn_wall_particles(pos: Vector3, normal: Vector3, impact: float) -> void:
	var amount: int = int(Balance.feel.wall_particles * clampf(impact / 20.0, 0.3, 1.5))
	_burst(pos, (normal + Vector3.UP * 0.6).normalized(), amount, 2.0 + impact * 0.25, Color(1.0, 0.95, 0.75))


func _burst(pos: Vector3, direction: Vector3, amount: int, speed: float, color: Color) -> void:
	if amount <= 0:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = maxi(2, amount)
	p.lifetime = 0.35
	p.direction = direction
	p.spread = 55.0 if direction != Vector3.UP else 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0.0, -12.0, 0.0)
	p.scale_amount_min = 0.05
	p.scale_amount_max = 0.1
	var dot := SphereMesh.new()
	dot.radius = 1.0
	dot.height = 2.0
	dot.radial_segments = 6
	dot.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	dot.material = mat
	p.mesh = dot
	p.position = pos
	get_parent().add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
