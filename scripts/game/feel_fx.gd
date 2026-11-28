class_name FeelFx
extends Node
## Reacciona a los eventos con "feel": hitstop, sacudida de cámara y partículas.

@export var camera_rig: CameraRig

var _hitstop_until_usec: int = 0


func _ready() -> void:
	Events.ball_kicked.connect(_on_ball_kicked)
	Events.ball_hit_wall.connect(_on_ball_hit_wall)
	Events.goal_scored.connect(_on_goal_scored)
	Events.player_tackled.connect(_on_player_tackled)
	Events.one_touch_kick.connect(_on_one_touch_kick)


func hitstop(duration: float) -> void:
	if duration <= 0.0:
		return
	Engine.time_scale = Balance.feel.hitstop_time_scale
	_hitstop_until_usec = maxi(_hitstop_until_usec, Time.get_ticks_usec() + int(duration * 1_000_000.0))


func shake(amount: float) -> void:
	if camera_rig != null:
		camera_rig.add_shake(amount)


func _process(_delta: float) -> void:
	if _hitstop_until_usec > 0 and Time.get_ticks_usec() >= _hitstop_until_usec:
		_hitstop_until_usec = 0
		Engine.time_scale = 1.0


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _on_ball_kicked(kind: StringName, power: float, kick_position: Vector3) -> void:
	# Tiro cargado: hitstop, sacudida y chispas proporcionales a la carga.
	var feel: FeelSettings = Balance.feel
	if kind != PlayerInput.SHOT:
		return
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


func _on_goal_scored(_side: int) -> void:
	shake(Balance.feel.shake_goal)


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
