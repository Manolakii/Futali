class_name Stewie
extends Node3D
## La pared de Stewie (habilidad de Uwey): aparece corriendo en diagonal hacia
## adelante y, si Uwey se la pasa, la devuelve de primera adonde va Uwey.
## No marca ni choca a nadie: es puro apoyo. Si no le llega, se va saludando.

var owner_player: Player
var data: WallPassAbility
var ball: Ball
var velocity: Vector2 = Vector2.ZERO

var _life_left: float = 0.0
var _leaving_left: float = 0.0
var _label: Label3D


func setup(p: Player, ability: WallPassAbility, b: Ball) -> void:
	owner_player = p
	data = ability
	ball = b
	var start: Vector2 = p.ground_position()
	var dir: Vector2 = AbilityLogic.helper_run_direction(start, p.attack_side(), ability.diagonal)
	var spot: Vector2 = start + dir * ability.spawn_distance
	position = Vector3(spot.x, 0.0, spot.y)
	velocity = dir * ability.run_speed
	_life_left = ability.duration


func is_leaving() -> bool:
	return _leaving_left > 0.0


func ground_position() -> Vector2:
	return Vector2(position.x, position.z)


func _ready() -> void:
	_build_visuals()


## Al irse, la pelota deja de "acordarse" de él (si no, otros leen un nodo borrado).
func _exit_tree() -> void:
	if ball != null and is_instance_valid(ball) and ball.last_kicker == self:
		ball.last_kicker = owner_player if is_instance_valid(owner_player) else null


func _physics_process(delta: float) -> void:
	if _leaving_left > 0.0:
		# Se va saludando (y se achica).
		_leaving_left -= delta
		scale = Vector3.ONE * clampf(_leaving_left / 0.5, 0.05, 1.0)
		if _leaving_left <= 0.0:
			queue_free()
		return
	_life_left -= delta
	var next: Vector2 = ground_position() + velocity * delta
	var c := ArenaGeometry.resolve_circle(next, 0.3, INF, Balance.field)
	position = Vector3(c.position.x, 0.0, c.position.y)
	if _try_return():
		_leave("¡Tomá!")
	elif _life_left <= 0.0:
		_leave("¡Chau!")


## Si le llega el pase de Uwey, la devuelve de primera adonde va a estar Uwey.
func _try_return() -> bool:
	if ball == null or owner_player == null or not is_instance_valid(owner_player):
		return false
	if ball.is_held() or ball.last_kick_player != owner_player or ball.state.height > 1.5:
		return false
	if ball.state.position.distance_to(ground_position()) > data.touch_radius:
		return false
	var target: Vector2 = AbilityLogic.wall_return_target(owner_player.ground_position(), owner_player.velocity, data.return_lead)
	var dir: Vector2 = (target - ball.state.position).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2(owner_player.attack_side(), 0.0)
	ball.kick(dir * data.return_speed, 0.0, self)
	ball.homing_target = owner_player
	ball.homing_left = Balance.player_base.pass_homing_time
	ball.homing_rate = deg_to_rad(Balance.player_base.pass_homing_deg_per_s)
	Events.ball_kicked.emit(PlayerInput.PASS, 0.0, ball.get_center())
	return true


func _leave(text: String) -> void:
	_leaving_left = 0.5
	_label.text = text


func _build_visuals() -> void:
	var color: Color = owner_player._color() if owner_player != null else Color.WHITE
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color.lightened(0.25)
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.25
	capsule.height = 1.1
	var body := MeshInstance3D.new()
	body.mesh = capsule
	body.material_override = mat
	body.position.y = 0.55
	add_child(body)
	_label = Label3D.new()
	_label.text = "Stewie"
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 36
	_label.outline_size = 8
	_label.no_depth_test = true
	_label.position.y = 1.6
	add_child(_label)
