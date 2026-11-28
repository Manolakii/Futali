class_name Player
extends Node3D
## Jugador de campo. Por ahora es una cápsula del color del jugador.
## Corre, conduce la pelota con un imán suave y patea (pase, tiro, tiro cargado y globo).

@export var ball: Ball
## 0 = P1, 1 = P2, etc. Define el color.
@export var player_index: int = 0

var input := PlayerInput.new()
var velocity: Vector2 = Vector2.ZERO
var facing: Vector2 = Vector2.RIGHT
var stamina: float = 0.0

var _time_since_sprint: float = 0.0
## Tiro colocado (R1 + X).
const PLACED := &"placed"

var _charging: bool = false
var _placing: bool = false
var _charge_time: float = 0.0
var _buffered_action: StringName = &""
var _buffered_charge: float = 0.0
var _buffer_left: float = 0.0
var _retouch_left: float = 0.0
var _rng := RandomNumberGenerator.new()

var _body: MeshInstance3D
var _body_material: StandardMaterial3D
var _nose: MeshInstance3D
var _ring: MeshInstance3D


func _ready() -> void:
	# Que el jugador se mueva antes que la pelota en cada paso de física.
	process_physics_priority = -10
	# Fase 1: un solo jugador, con teclado y el primer joystick a la vez.
	input.use_keyboard = true
	input.joy_device = 0
	stamina = Balance.player_base.stamina_max
	_rng.randomize()
	_build_visuals()
	Events.balance_changed.connect(_on_balance_changed)


func ground_position() -> Vector2:
	return Vector2(position.x, position.z)


func is_charging() -> bool:
	return _charging


func charge_ratio() -> float:
	return KickLogic.charge_ratio(_charge_time, Balance.player_base) if _charging else 0.0


func is_overcharged() -> bool:
	return _charging and KickLogic.is_overcharged(_charge_time, Balance.player_base)


func stamina_ratio() -> float:
	return stamina / maxf(1.0, Balance.player_base.stamina_max)


func _physics_process(delta: float) -> void:
	var s: PlayerBaseStats = Balance.player_base
	input.poll(s.stick_deadzone)
	_update_movement(delta, s)
	_update_actions(delta, s)
	_update_ball_contact(delta, s)
	_update_visuals(s)


func _update_movement(delta: float, s: PlayerBaseStats) -> void:
	var move: Vector2 = input.move
	var sprinting: bool = input.sprint and move.length() > 0.1 and stamina > 0.0
	_time_since_sprint = 0.0 if sprinting else _time_since_sprint + delta
	stamina = MovementLogic.step_stamina(stamina, sprinting, _time_since_sprint, s, delta)

	var top_speed: float = s.sprint_speed if sprinting else s.run_speed
	velocity = MovementLogic.approach_velocity(velocity, move * top_speed, s.acceleration, s.deceleration, delta)
	if move.length() > 0.1:
		facing = MovementLogic.rotate_toward(facing, move.normalized(), s.turn_rate_deg, delta)

	var c := ArenaGeometry.resolve_circle(ground_position() + velocity * delta, s.body_radius, INF, Balance.field)
	for n: Vector2 in c.normals:
		var vn: float = velocity.dot(n)
		if vn < 0.0:
			velocity -= n * vn
	position = Vector3(c.position.x, 0.0, c.position.y)


func _update_actions(delta: float, s: PlayerBaseStats) -> void:
	if input.is_pressed(PlayerInput.PASS):
		_buffer_action(PlayerInput.PASS, 0.0, s)
	if input.is_pressed(PlayerInput.LOB):
		_buffer_action(PlayerInput.LOB, 0.0, s)
	_update_shot_button(delta, s)

	_retouch_left -= delta
	_buffer_left -= delta
	if _buffered_action != &"" and _buffer_left <= 0.0:
		_buffered_action = &""
	if _buffered_action != &"" and _can_kick(s):
		_do_kick(_buffered_action, _buffered_charge, s)
		_buffered_action = &""


## Tiro: R1 + X es colocado; X solo carga, pero únicamente con la pelota cerca.
## Si apretás sin pelota no carga nada; si llegás a la pelota con el botón
## apretado, empieza a cargar desde cero.
func _update_shot_button(delta: float, s: PlayerBaseStats) -> void:
	if input.is_pressed(PlayerInput.SHOT):
		_placing = input.is_held(PlayerInput.PLACE_MOD)
		if _placing:
			_buffer_action(PLACED, 0.0, s)

	if input.is_held(PlayerInput.SHOT) and not _placing:
		if _ball_close(s):
			_charging = true
			_charge_time += delta
		else:
			_charging = false
			_charge_time = 0.0

	if input.is_released(PlayerInput.SHOT):
		if not _placing:
			_buffer_action(PlayerInput.SHOT, _charge_time, s)
		_charging = false
		_charge_time = 0.0
		_placing = false


func _ball_close(s: PlayerBaseStats) -> bool:
	if ball == null:
		return false
	return ball.state.position.distance_to(ground_position()) <= s.dribble_control_radius \
		and ball.state.height <= s.kick_max_height


func _buffer_action(action: StringName, charge: float, s: PlayerBaseStats) -> void:
	_buffered_action = action
	_buffered_charge = charge
	_buffer_left = s.input_buffer_time


func _can_kick(s: PlayerBaseStats) -> bool:
	if ball == null:
		return false
	var dist: float = ball.state.position.distance_to(ground_position())
	return dist <= s.kick_reach and ball.state.height <= s.kick_max_height


func _do_kick(action: StringName, charge_time: float, s: PlayerBaseStats) -> void:
	var aim: Vector2 = input.move.normalized() if input.move.length() > 0.1 else facing
	var assist_deg: float = s.aim_assist_kb_deg if input.last_used_keyboard else s.aim_assist_joy_deg
	var window_deg: float = assist_deg * s.aim_assist_window_mult
	var speed: float = 0.0
	var lift: float = 0.0
	var power: float = 0.0

	match action:
		PlayerInput.PASS:
			# Todavía no hay compañeros: el pase va hacia donde apuntás.
			aim = AimAssist.assist(aim, ball.state.position, _teammate_targets(), assist_deg, window_deg)
			speed = s.pass_speed
		PlayerInput.LOB:
			aim = AimAssist.assist(aim, ball.state.position, _goal_targets(), assist_deg, window_deg)
			speed = s.lob_speed
			lift = s.lob_lift
		PLACED:
			# Más suave, a media altura y con más ayuda: para ponerla en un rincón.
			var placed_deg: float = assist_deg * s.placed_aim_assist_mult
			aim = AimAssist.assist(aim, ball.state.position, _goal_targets(), placed_deg, placed_deg * s.aim_assist_window_mult)
			speed = s.placed_speed
			lift = s.placed_lift
		PlayerInput.SHOT:
			var shot := KickLogic.shot_from_charge(charge_time, s, _rng)
			aim = AimAssist.assist(aim, ball.state.position, _goal_targets(), assist_deg, window_deg)
			aim = aim.rotated(deg_to_rad(shot.deviation_deg))
			speed = shot.speed
			lift = shot.lift
			power = KickLogic.charge_ratio(charge_time, s)

	ball.kick(aim.normalized() * speed, lift, self)
	_retouch_left = s.retouch_delay
	Events.ball_kicked.emit(action, power, ball.get_center())


## Bocas de los dos arcos, un poco adentro de los palos.
func _goal_targets() -> Array[Vector2]:
	var f: FieldSettings = Balance.field
	var hl: float = f.length * 0.5
	var inner: float = maxf(0.0, f.goal_width * 0.5 - Balance.ball.radius * 2.0)
	var targets: Array[Vector2] = []
	for side: float in [-1.0, 1.0]:
		targets.append(Vector2(side * hl, -inner))
		targets.append(Vector2(side * hl, inner))
	return targets


## Compañeros (llegan en la Fase 2).
func _teammate_targets() -> Array[Vector2]:
	var targets: Array[Vector2] = []
	return targets


func _update_ball_contact(delta: float, s: PlayerBaseStats) -> void:
	if ball == null:
		return
	var bs := ball.state
	var b: BallSettings = Balance.ball
	var me: Vector2 = ground_position()
	var to_ball: Vector2 = bs.position - me
	var dist: float = to_ball.length()

	# 1. El cuerpo: la pelota no lo atraviesa, rebota.
	var min_d: float = s.body_radius + b.radius
	if bs.height < s.body_height and dist < min_d:
		var n: Vector2 = to_ball / dist if dist > 0.001 else facing
		bs.position = me + n * min_d
		var rel_n: float = (bs.velocity - velocity).dot(n)
		if rel_n < 0.0:
			bs.velocity -= n * rel_n * (1.0 + s.body_restitution)
		dist = min_d

	# 2. Conducción: si está cerca y no viene muy fuerte, un imán suave
	#    la deja un poquito adelante.
	if _retouch_left > 0.0 or bs.height > s.dribble_max_height or dist > s.dribble_control_radius:
		return
	if (bs.velocity - velocity).length() > s.dribble_max_ball_speed:
		return
	var target: Vector2 = me + facing * (s.body_radius + b.radius + s.dribble_offset)
	var desired: Vector2 = velocity + (target - bs.position) * s.dribble_gain
	bs.velocity = bs.velocity.lerp(desired, 1.0 - exp(-s.dribble_blend * delta))


func _update_visuals(s: PlayerBaseStats) -> void:
	_body.scale = Vector3(s.body_radius / 0.4, s.body_height / 1.8, s.body_radius / 0.4)
	_body.position.y = s.body_height * 0.5
	_nose.position = Vector3(facing.x, 0.0, facing.y) * s.body_radius + Vector3.UP * s.body_height * 0.7
	_ring.scale = Vector3.ONE * (s.body_radius / 0.4)

	# Mientras carga, se "infla" un poco; si se pasa, se pone blanco titilando.
	var base_color: Color = PlayerManager.color_for(player_index)
	var squash: float = 1.0 + charge_ratio() * 0.12
	_body.scale.x *= squash
	_body.scale.z *= squash
	if is_overcharged():
		var blink: bool = int(Time.get_ticks_msec() / 70) % 2 == 0
		_body_material.albedo_color = Color.WHITE if blink else base_color
	else:
		_body_material.albedo_color = base_color.lerp(Color.WHITE, charge_ratio() * 0.35)


func _build_visuals() -> void:
	var color: Color = PlayerManager.color_for(player_index)
	_body_material = StandardMaterial3D.new()
	_body_material.albedo_color = color
	_body_material.roughness = 0.7
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	_body = MeshInstance3D.new()
	_body.mesh = capsule
	_body.material_override = _body_material
	add_child(_body)

	# "Nariz" para ver para dónde mira.
	var nose_mesh := BoxMesh.new()
	nose_mesh.size = Vector3(0.18, 0.12, 0.18)
	var nose_mat := StandardMaterial3D.new()
	nose_mat.albedo_color = Color(0.95, 0.95, 0.95)
	_nose = MeshInstance3D.new()
	_nose.mesh = nose_mesh
	_nose.material_override = nose_mat
	add_child(_nose)

	# Aro del color del jugador bajo los pies.
	var torus := TorusMesh.new()
	torus.inner_radius = 0.55
	torus.outer_radius = 0.68
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.albedo_color = color
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.material_override = ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.position.y = 0.03
	add_child(_ring)


func _on_balance_changed(_res: Resource) -> void:
	stamina = minf(stamina, Balance.player_base.stamina_max)
