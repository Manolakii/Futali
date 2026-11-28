class_name FieldPlay
extends Node3D
## Crea a los jugadores y resuelve lo que pasa entre varios: quién lleva la pelota,
## robos, pelota dividida, barridas, choques de cuerpo y empujones.
## Reglas de PERSONAJES.md, "Choques y robos".

const MAX_PLAYERS := 4

@export var ball: Ball

var players: Array[Player] = []
## Quién lleva la pelota (null = está suelta).
var controller: Player = null
## Las cápsulas quietas rellenan los lugares sin humano.
var dummies_enabled: bool = true

## El que barrió y se lleva la pelota puesta (null = nadie).
var tackle_carrier: Player = null

## Tiempo que queda para que otro "empate" la pelota que se acaba de ganar suelta.
var _contest_left: float = 0.0
## Tiempo que queda de protección después de un robo.
var _protection_left: float = 0.0


func _ready() -> void:
	process_physics_priority = -5
	Events.ball_kicked.connect(_on_ball_kicked)
	Events.ball_reset.connect(_on_ball_reset)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	spawn_players()


func human_count() -> int:
	return players.filter(func(p: Player) -> bool: return not p.is_dummy).size()


func toggle_dummies() -> void:
	dummies_enabled = not dummies_enabled
	spawn_players()


## Arma los jugadores según los joysticks conectados (y el teclado si hay lugar).
func spawn_players() -> void:
	for p: Player in players:
		remove_child(p)
		p.queue_free()
	players.clear()
	controller = null
	tackle_carrier = null

	var joys: Array[int] = []
	joys.assign(Input.get_connected_joypads())
	var slots := DeviceSlots.build(joys, MAX_PLAYERS)
	var spawns: PackedVector2Array = Balance.field.spawn_points
	for i in MAX_PLAYERS:
		var human: bool = i < slots.size()
		if not human and not dummies_enabled:
			continue
		var p := Player.new()
		p.name = "P%d" % (i + 1)
		p.player_index = i
		p.team = i % 2
		p.ball = ball
		p.field_play = self
		p.is_dummy = not human
		if human:
			p.input.use_keyboard = slots[i].use_keyboard
			p.input.joy_device = slots[i].joy_device
		var spawn: Vector2 = spawns[i] if i < spawns.size() else Vector2(-3.0 + i * 2.0, 0.0)
		p.position = Vector3(spawn.x, 0.0, spawn.y)
		add_child(p)
		players.append(p)


func _physics_process(delta: float) -> void:
	if ball == null:
		return
	var s: PlayerBaseStats = Balance.player_base
	_separate_players(s)
	_resolve_pushes(s)
	_resolve_tackles(s)
	_ball_vs_bodies(s)
	_carry_tackled_ball(s)
	_update_control(delta, s)


# --- Choques entre jugadores ---

func _separate_players(s: PlayerBaseStats) -> void:
	for i in players.size():
		for j in range(i + 1, players.size()):
			var a: Player = players[i]
			var b: Player = players[j]
			if a.is_down() or b.is_down() or a.is_sliding() or b.is_sliding():
				continue
			var d: Vector2 = b.ground_position() - a.ground_position()
			var min_d: float = s.body_radius * 2.0
			var dist: float = d.length()
			if dist >= min_d:
				continue
			var n: Vector2 = d / dist if dist > 0.001 else Vector2.RIGHT
			var overlap: float = min_d - dist
			a.position -= Vector3(n.x, 0.0, n.y) * overlap * 0.5
			b.position += Vector3(n.x, 0.0, n.y) * overlap * 0.5

			# Si se chocan fuerte, el que lleva la pelota se tambalea (pero no la pierde).
			var closing: float = (a.velocity - b.velocity).dot(n)
			if closing > s.stagger_min_impact:
				if controller == a:
					a.stagger()
				elif controller == b:
					b.stagger()
			if closing > 0.0:
				a.velocity -= n * closing * 0.5
				b.velocity += n * closing * 0.5


func _resolve_pushes(s: PlayerBaseStats) -> void:
	for p: Player in players:
		if not p.push_requested:
			continue
		p.push_requested = false
		p.start_push_cooldown()
		var best: Player = null
		var best_dist: float = INF
		for other: Player in players:
			if other == p or other.team == p.team or other.is_down():
				continue
			var to_other: Vector2 = other.ground_position() - p.ground_position()
			var dist: float = to_other.length()
			if dist > s.push_range + s.body_radius or dist < 0.001:
				continue
			if rad_to_deg(absf(p.facing.angle_to(to_other))) > s.push_angle_deg * 0.5:
				continue
			if dist < best_dist:
				best = other
				best_dist = dist
		if best != null:
			var dir: Vector2 = (best.ground_position() - p.ground_position()).normalized()
			best.apply_push(dir * s.push_impulse)


# --- Barridas ---

func _resolve_tackles(s: PlayerBaseStats) -> void:
	var b: BallSettings = Balance.ball
	for p: Player in players:
		if not p.is_sliding() or p.tackle_has_hit():
			continue
		var foot: Vector2 = p.ground_position() + p.slide_direction * s.body_radius
		var ball_dist: float = foot.distance_to(ball.state.position)
		var ball_hit: bool = ball.state.height <= s.kick_max_height and ball_dist <= s.tackle_foot_radius + b.radius
		var victims: Array[Player] = []
		var victim_hit: Array[bool] = []
		var victim_dist: Array[float] = []
		for other: Player in players:
			if other == p or other.team == p.team or other.is_invulnerable() or other.is_sliding():
				continue
			var d: float = foot.distance_to(other.ground_position())
			victims.append(other)
			victim_dist.append(d)
			victim_hit.append(d <= s.tackle_foot_radius + s.body_radius)

		var hit := DuelLogic.first_tackle_contact(ball_hit, ball_dist, victim_hit, victim_dist)
		if hit == DuelLogic.TACKLE_BALL:
			# Toca primero la pelota: nadie se cae, y se la lleva puesta
			# hasta el final de la barrida. Ahí queda en disputa.
			p.register_tackle_hit(false)
			controller = null
			tackle_carrier = p
		elif hit >= 0:
			# Toca primero al jugador: lo voltea y la pelota queda suelta.
			var victim: Player = victims[hit]
			victim.knock_down()
			if controller == victim:
				controller = null
			p.register_tackle_hit(true)
			Events.player_tackled.emit(victim.global_position + Vector3.UP * 0.5)


# --- Pelota contra los cuerpos ---

func _ball_vs_bodies(s: PlayerBaseStats) -> void:
	var b: BallSettings = Balance.ball
	var bs := ball.state
	for p: Player in players:
		if p.is_down() or bs.height >= s.body_height:
			continue
		var to_ball: Vector2 = bs.position - p.ground_position()
		var dist: float = to_ball.length()
		var min_d: float = s.body_radius + b.radius
		if dist >= min_d:
			continue
		# La pelota no atraviesa el cuerpo: rebota (o queda, si viene despacio).
		var n: Vector2 = to_ball / dist if dist > 0.001 else p.facing
		bs.position = p.ground_position() + n * min_d
		var rel_n: float = (bs.velocity - p.velocity).dot(n)
		if rel_n < 0.0:
			bs.velocity -= n * rel_n * (1.0 + s.body_restitution)


## Mientras dura la barrida, la pelota va pegada al pie. Al terminar, sale rodando.
func _carry_tackled_ball(s: PlayerBaseStats) -> void:
	if tackle_carrier == null:
		return
	var b: BallSettings = Balance.ball
	var p: Player = tackle_carrier
	if is_instance_valid(p) and p.is_sliding():
		ball.state.position = p.ground_position() + p.slide_direction * (s.body_radius + b.radius + 0.05)
		ball.state.velocity = p.velocity
		ball.state.height = 0.0
		ball.state.vertical_speed = 0.0
	else:
		if is_instance_valid(p):
			ball.state.velocity = p.slide_direction * s.tackle_ball_release_speed
		tackle_carrier = null


# --- Quién la lleva ---

func _update_control(delta: float, s: PlayerBaseStats) -> void:
	var b: BallSettings = Balance.ball
	var bs := ball.state
	_contest_left -= delta
	_protection_left -= delta
	if tackle_carrier != null:
		controller = null
		return

	# ¿El que la lleva la sigue teniendo?
	if controller != null:
		var dist: float = bs.position.distance_to(controller.ground_position())
		if not controller.can_control_ball() or dist > s.dribble_control_radius or bs.height > s.dribble_max_height:
			controller = null

	# Quiénes la están tocando ahora (y podrían quedársela).
	var touch_radius: float = s.body_radius + b.radius + s.touch_margin
	var touchers: Array[Player] = []
	for p: Player in players:
		if not p.can_control_ball() or bs.height > s.dribble_max_height:
			continue
		if bs.position.distance_to(p.ground_position()) > touch_radius:
			continue
		if (bs.velocity - p.velocity).length() > s.dribble_max_ball_speed:
			continue # Viene muy fuerte: rebota en el cuerpo.
		touchers.append(p)

	if controller == null:
		if not touchers.is_empty():
			_set_controller(_pick_winner(touchers, s), false)
			_contest_left = s.contest_window
	else:
		var rivals: Array[Player] = touchers.filter(func(p: Player) -> bool: return p != controller)
		if not rivals.is_empty():
			if _contest_left > 0.0:
				# Pelota dividida: llegaron casi juntos. Desempata el puntaje 70/30.
				var all: Array[Player] = rivals.duplicate()
				all.append(controller)
				var winner: Player = _pick_winner(all, s)
				if winner != controller:
					_set_controller(winner, false)
				_contest_left = 0.0
			elif s.touch_steals_carried_ball and _protection_left <= 0.0:
				# Un rival se metió y la tocó: es suya.
				_set_controller(_pick_winner(rivals, s), true)

	if controller != null:
		_apply_dribble(controller, delta, s)


func _set_controller(p: Player, is_steal: bool) -> void:
	controller = p
	if is_steal:
		_protection_left = Balance.player_base.steal_protection
		_contest_left = 0.0


func _pick_winner(candidates: Array[Player], s: PlayerBaseStats) -> Player:
	var max_weight: float = s.weight
	var scores: Array[float] = []
	for p: Player in candidates:
		var to_ball: Vector2 = ball.state.position - p.ground_position()
		scores.append(DuelLogic.contest_score(to_ball.length(), p.facing, to_ball, s.weight, max_weight, s.dribble_control_radius, s.contest_proximity_share))
	return candidates[DuelLogic.best_index(scores)]


## Imán suave: la pelota queda un poquito adelante del que la lleva.
func _apply_dribble(p: Player, delta: float, s: PlayerBaseStats) -> void:
	var b: BallSettings = Balance.ball
	var bs := ball.state
	var target: Vector2 = p.ground_position() + p.facing * (s.body_radius + b.radius + s.dribble_offset)
	var desired: Vector2 = p.velocity + (target - bs.position) * s.dribble_gain
	bs.velocity = bs.velocity.lerp(desired, 1.0 - exp(-s.dribble_blend * delta))


func _on_ball_kicked(_kind: StringName, _power: float, _position: Vector3) -> void:
	controller = null


func _on_ball_reset() -> void:
	controller = null
	tackle_carrier = null


func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	spawn_players()
