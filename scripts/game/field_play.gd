class_name FieldPlay
extends Node3D
## Crea a los jugadores y resuelve lo que pasa entre varios: quién lleva la pelota,
## robos, pelota dividida, barridas, choques de cuerpo y empujones.
## Reglas de PERSONAJES.md, "Choques y robos".

const MAX_PLAYERS := 4

@export var ball: Ball

var players: Array[Player] = []
## Los objetos en la cancha (lo asigna el nodo Items).
var items: Items = null
## Los dos arqueros: [el del arco izquierdo (equipo 0), el del derecho (equipo 1)].
var keepers: Array[Goalkeeper] = []
## En el saque, el equipo que NO saca no puede pasar la mitad de la cancha
## mientras dure esto.
var kickoff_lock_left: float = 0.0
var kickoff_team: int = -1
## El saque todavía no se hizo: el que saca no puede conducir, tiene que pasarla
## (y solo para atrás o al costado).
var kickoff_pending: bool = false
## Hace cuánto se espera el saque (el reloj se frena un rato, no para siempre).
var kickoff_wait: float = 0.0
## Quién lleva la pelota (null = está suelta).
var controller: Player = null
## Con qué se rellenan los lugares sin humano en la escena de prueba.
enum FillMode { AI, DUMMIES, NONE }
var fill_mode: FillMode = FillMode.AI

## El que barrió y se lleva la pelota puesta (null = nadie).
var tackle_carrier: Player = null
## Los Stewies en la cancha (la pared de Uwey).
var helpers: Array[Stewie] = []

## Tiempo que queda para que otro "empate" la pelota que se acaba de ganar suelta.
var _contest_left: float = 0.0
## Hace cuánto la tiene el que la lleva (para saber si la pateó de primera).
var control_time: float = 0.0

## Tiempo que queda de protección después de un robo.
var _protection_left: float = 0.0


func _ready() -> void:
	process_physics_priority = -5
	Events.ball_kicked.connect(_on_ball_kicked)
	Events.ball_reset.connect(_on_ball_reset)
	Events.player_wall_stunned.connect(_on_player_wall_stunned)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	spawn_keepers()
	spawn_players()


## Un arquero en cada arco. El equipo 0 ataca hacia la derecha, así que defiende el izquierdo.
func spawn_keepers() -> void:
	for k: Goalkeeper in keepers:
		remove_child(k)
		k.queue_free()
	keepers.clear()
	for team in 2:
		var k := Goalkeeper.new()
		k.name = "Arquero%d" % (team + 1)
		k.team = team
		k.side = -1.0 if team == 0 else 1.0
		k.ball = ball
		k.field_play = self
		add_child(k)
		keepers.append(k)


## Saque del medio: todos a su lugar, la pelota al centro y el que saca, al lado.
func reset_for_kickoff(team: int) -> void:
	if items != null:
		items.clear_all()
	clear_helpers()
	controller = null
	tackle_carrier = null
	ball.reset_to_center()
	var kicker_placed: bool = false
	for p: Player in players:
		var spawn: Vector2 = spawn_for(p)
		var is_kicker: bool = p.team == team and not kicker_placed
		if is_kicker:
			spawn = Vector2(-p.attack_side() * Balance.match_settings.kickoff_distance, 0.0)
			kicker_placed = true
		p.reset_to(spawn)
		if is_kicker:
			# El que saca mira a su propio arco, para elegir a quién dársela.
			p.facing = Vector2(-p.attack_side(), 0.0)
	for k: Goalkeeper in keepers:
		k.reset_position()
	kickoff_team = team
	kickoff_lock_left = Balance.match_settings.kickoff_lock_time
	kickoff_pending = true
	kickoff_wait = 0.0
	MatchState.rules.clock_held = true


## Práctica: los humanos arrancan en tres cuartos de cancha con la pelota al pie
## del primero; el rival, entre ellos y el arco.
func reset_for_practice() -> void:
	if items != null:
		items.clear_all()
	clear_helpers()
	controller = null
	tackle_carrier = null
	ball.reset_to_center()
	kickoff_pending = false
	kickoff_lock_left = 0.0
	var human_i: int = 0
	for p: Player in players:
		if p.team == 0:
			p.reset_to(Vector2(1.0, -3.0 + human_i * 6.0) if human_i > 0 else Vector2(1.0, 0.0))
			human_i += 1
		else:
			p.reset_to(Vector2(8.5, 0.0))
	for k: Goalkeeper in keepers:
		k.reset_position()
	ball.state.position = Vector2(1.8, 0.0)


## La pared de Stewie: aparece para `p` (si ya había uno suyo, se va).
func spawn_helper(p: Player, data: WallPassAbility) -> bool:
	for h: Stewie in helpers:
		if is_instance_valid(h) and h.owner_player == p:
			h.queue_free()
	var st := Stewie.new()
	st.setup(p, data, ball)
	add_child(st)
	helpers.append(st)
	return true


## El Stewie de `p` que todavía está jugando (null si no hay).
func helper_of(p: Player) -> Stewie:
	for h: Stewie in helpers:
		if is_instance_valid(h) and not h.is_queued_for_deletion() and h.owner_player == p and not h.is_leaving():
			return h
	return null


func clear_helpers() -> void:
	for h: Stewie in helpers:
		if is_instance_valid(h):
			h.queue_free()
	helpers.clear()


## ¿Este jugador está sacando del medio? (sus patadas solo van para atrás)
func is_taking_kickoff(p: Player) -> bool:
	return kickoff_pending and p.team == kickoff_team


func human_count() -> int:
	return players.filter(func(p: Player) -> bool: return not p.is_dummy).size()


## Escena de prueba: rota el relleno entre IA, cápsulas quietas y nada.
func cycle_fill_mode() -> void:
	fill_mode = (fill_mode + 1) % 3 as FillMode
	spawn_players()


func fill_mode_name() -> String:
	return ["IA", "cápsulas quietas", "nada"][fill_mode]


## Arma los jugadores: desde el lobby si se armó ahí; si no (escena de prueba),
## según los joysticks conectados, con cápsulas quietas en los lugares vacíos.
func spawn_players() -> void:
	for p: Player in players:
		remove_child(p)
		p.queue_free()
	players.clear()
	controller = null
	tackle_carrier = null

	var practice: StringName = PlayerManager.practice_mode()
	if practice != &"":
		# Práctica: los humanos atacan juntos; enfrente, nada, un quieto o uno que presiona.
		var used_p: Array[int] = []
		for e: LobbyLogic.Entry in PlayerManager.roster():
			var kb: bool = e.device == LobbyLogic.KEYBOARD
			_add_player(e.player_index, 0, e.character, false, kb, -1 if kb else e.device)
			used_p.append(e.player_index)
		if practice != &"none":
			var idx: int = 0
			while used_p.has(idx):
				idx += 1
			_add_player(idx, 1, 0, practice == &"dummy", false, -1, practice == &"press")
			if practice == &"press":
				players.back().brain.defender_only = true
	elif PlayerManager.roster_active:
		var used: Array[int] = []
		for e: LobbyLogic.Entry in PlayerManager.roster():
			var device_kb: bool = e.device == LobbyLogic.KEYBOARD
			_add_player(e.player_index, e.team, e.character, false, device_kb, -1 if device_kb else e.device)
			used.append(e.player_index)
		if PlayerManager.fill_with_ai:
			# Cada equipo se completa hasta 2 con IA.
			for team in 2:
				while players.filter(func(p: Player) -> bool: return p.team == team).size() < MAX_PLAYERS / 2:
					var index: int = 0
					while used.has(index):
						index += 1
					used.append(index)
					_add_player(index, team, randi() % maxi(1, Balance.characters.size()), false, false, -1, true)
	else:
		var joys: Array[int] = []
		joys.assign(Input.get_connected_joypads())
		var slots := DeviceSlots.build(joys, MAX_PLAYERS)
		for i in MAX_PLAYERS:
			var human: bool = i < slots.size()
			if not human and fill_mode == FillMode.NONE:
				continue
			var kb: bool = human and slots[i].use_keyboard
			var joy: int = slots[i].joy_device if human else -1
			var ai: bool = not human and fill_mode == FillMode.AI
			# Los humanos son Tali; los demás, uno de cada personaje (para ver todas las habilidades).
			var character: int = 0 if human else i % maxi(1, Balance.characters.size())
			_add_player(i, i % 2, character, not human and not ai, kb, joy, ai)

	# Cada uno a su lugar de arranque.
	for p: Player in players:
		p.reset_to(spawn_for(p))


func _add_player(index: int, team: int, character: int, dummy: bool, keyboard: bool, joy: int, ai: bool = false) -> void:
	var p := Player.new()
	p.name = "P%d" % (index + 1)
	p.player_index = index
	p.team = team
	p.character = character
	p.ball = ball
	p.field_play = self
	p.is_dummy = dummy
	p.input.use_keyboard = keyboard
	p.input.joy_device = joy
	if ai:
		p.make_ai()
	add_child(p)
	players.append(p)


## Lugar de arranque: según el equipo y el orden dentro del equipo (espejado para el equipo 1).
func spawn_for(p: Player) -> Vector2:
	var mates: Array[Player] = players.filter(func(o: Player) -> bool: return o.team == p.team)
	var slot: int = mates.find(p)
	var spawns: PackedVector2Array = Balance.field.spawn_points
	var spot: Vector2 = spawns[slot] if slot >= 0 and slot < spawns.size() else Vector2(-3.0 - 2.0 * slot, 0.0)
	return spot if p.team == 0 else -spot


func _physics_process(delta: float) -> void:
	if ball == null:
		return
	var s: PlayerBaseStats = Balance.player_base
	kickoff_lock_left -= delta
	_update_clock_hold(delta)
	_separate_players(s)
	_bodies_vs_keepers(s)
	_apply_kickoff_lock(s)
	_resolve_pushes(s)
	_resolve_tackles(s)
	if ball.is_held():
		# La tiene el arquero: nadie se la puede sacar.
		controller = null
		tackle_carrier = null
		return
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
			if a.is_intangible() or b.is_intangible():
				continue # Paso de sombra: lo atraviesa.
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


## A los arqueros no se los puede mover: el jugador rebota contra ellos.
func _bodies_vs_keepers(s: PlayerBaseStats) -> void:
	for k: Goalkeeper in keepers:
		var kp: Vector2 = k.ground_position()
		for p: Player in players:
			var d: Vector2 = p.ground_position() - kp
			var min_d: float = s.body_radius + k.stats.body_radius
			if d.length() >= min_d:
				continue
			var n: Vector2 = d.normalized() if d.length() > 0.001 else Vector2(-k.side, 0.0)
			var out: Vector2 = kp + n * min_d
			p.position = Vector3(out.x, 0.0, out.y)
			var vn: float = p.velocity.dot(n)
			if vn < 0.0:
				p.velocity -= n * vn


## En el saque, los rivales del que saca se quedan en su mitad y fuera del
## círculo central hasta que se saque.
## El reloj no corre mientras se espera el saque (hasta un máximo).
## Si el que saca hace tiempo, se termina la espera: el reloj corre, el saque
## queda libre y los rivales pueden entrar a la mitad y al círculo a buscarla.
func _update_clock_hold(delta: float) -> void:
	if kickoff_pending:
		kickoff_wait += delta
		if kickoff_wait >= Balance.match_settings.kickoff_clock_hold_max:
			kickoff_pending = false
			kickoff_lock_left = 0.0
			Events.kickoff_expired.emit()
	MatchState.rules.clock_held = kickoff_pending


func _apply_kickoff_lock(s: PlayerBaseStats) -> void:
	if kickoff_lock_left <= 0.0 and not kickoff_pending:
		return
	var radius: float = Balance.field.center_circle_radius + s.body_radius
	for p: Player in players:
		if p.team == kickoff_team:
			continue
		# Su mitad es la contraria a la que ataca.
		var limit: float = -p.attack_side() * s.body_radius
		if p.attack_side() > 0.0:
			p.position.x = minf(p.position.x, limit)
		else:
			p.position.x = maxf(p.position.x, limit)
		var g: Vector2 = p.ground_position()
		if g.length() < radius:
			var out: Vector2 = (g.normalized() if g.length() > 0.01 else Vector2(-p.attack_side(), 0.0)) * radius
			p.position = Vector3(out.x, 0.0, out.y)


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
			best.apply_push(dir * s.push_impulse * p.push_mult())


# --- Barridas ---

func _resolve_tackles(s: PlayerBaseStats) -> void:
	var b: BallSettings = Balance.ball
	for p: Player in players:
		if not p.is_sliding() or p.tackle_has_hit():
			continue
		var foot: Vector2 = p.ground_position() + p.slide_direction * s.body_radius
		var ball_dist: float = foot.distance_to(ball.state.position)
		var ball_hit: bool = not ball.is_held() and ball.state.height <= s.kick_max_height and ball_dist <= s.tackle_foot_radius + b.radius
		if controller != null and controller.is_dodging() and controller.team != p.team:
			ball_hit = false # Amagó con la pelota: la barrida no la toca.
		var victims: Array[Player] = []
		var victim_hit: Array[bool] = []
		var victim_dist: Array[float] = []
		for other: Player in players:
			if other == p or other.team == p.team or other.is_sliding():
				continue
			var d: float = foot.distance_to(other.ground_position())
			if other.is_dodging():
				# ¡Amague! La barrida le pasa de largo (y se avisa una vez).
				if d <= s.tackle_foot_radius + s.body_radius + s.dodge_detect_margin and not p.was_dodged():
					p.mark_dodged()
					Events.tackle_dodged.emit(other, other.global_position + Vector3.UP * 0.5)
				continue
			if other.is_invulnerable():
				continue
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
			ball.mark_touch(p)
			ball.reset_chain()
		elif hit >= 0:
			# Toca primero al jugador: lo voltea y la pelota queda suelta.
			var victim: Player = victims[hit]
			victim.knock_down()
			# La barrida lo empuja: si lo estrella contra la pared, queda aturdido.
			victim.apply_push(p.slide_direction * s.tackle_knockback)
			if items != null:
				items.award(victim) # Al que voltearon, si va perdiendo, le toca un objeto.
			if controller == victim:
				controller = null
			p.register_tackle_hit(true)
			Events.player_tackled.emit(victim.global_position + Vector3.UP * 0.5)


# --- Pelota contra los cuerpos ---

func _ball_vs_bodies(s: PlayerBaseStats) -> void:
	var b: BallSettings = Balance.ball
	var bs := ball.state
	if controller != null and controller.is_intangible():
		return # Paso de sombra: nadie le tapa la pelota.
	for p: Player in players:
		if p.is_down() or bs.height >= s.body_height:
			continue
		if p.just_kicked() and ball.last_kicker == p:
			continue # La pelota que acaba de patear sale atravesando su cuerpo.
		if p.is_aerial():
			continue # Saltando a rematar: el remate decide, no el cuerpo.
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
		if kickoff_pending:
			continue # En el saque: el que saca la tiene que patear; el rival espera.
		if bs.position.distance_to(p.ground_position()) > touch_radius:
			continue
		if (bs.velocity - p.velocity).length() > s.dribble_max_ball_speed:
			continue # Viene muy fuerte: rebota en el cuerpo.
		touchers.append(p)

	if controller == null:
		if not touchers.is_empty():
			_set_controller(_pick_winner(touchers, s), false)
			_contest_left = s.contest_window
			kickoff_pending = false
	else:
		var rivals: Array[Player] = touchers.filter(func(p: Player) -> bool: return p != controller)
		if not rivals.is_empty():
			var fury_grace: bool = false
			for r: Player in rivals:
				if r.is_fury() and control_time < (r.ability.data as FuryAbility).contest_grace:
					fury_grace = true
			if _contest_left > 0.0 or fury_grace:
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
		control_time += delta
		ball.mark_touch(controller)
		_apply_dribble(controller, delta, s)


func _set_controller(p: Player, is_steal: bool) -> void:
	controller = p
	control_time = 0.0
	if p.team != ball.chain_team:
		ball.reset_chain() # La agarró el rival: se cortó la cadena.
	if is_steal:
		_protection_left = Balance.player_base.steal_protection
		_contest_left = 0.0


func _pick_winner(candidates: Array[Player], s: PlayerBaseStats) -> Player:
	# En Furia, Tali gana todas las divididas.
	var in_fury: Array[bool] = []
	var max_weight: float = 0.0
	for p: Player in candidates:
		in_fury.append(p.is_fury())
		max_weight = maxf(max_weight, p.weight())
	var fury: int = AbilityLogic.fury_winner(in_fury)
	if fury >= 0:
		return candidates[fury]
	var scores: Array[float] = []
	for p: Player in candidates:
		var to_ball: Vector2 = ball.state.position - p.ground_position()
		scores.append(DuelLogic.contest_score(to_ball.length(), p.facing, to_ball, p.weight(), max_weight, s.dribble_control_radius, s.contest_proximity_share))
	return candidates[DuelLogic.best_index(scores)]


## Imán suave: la pelota queda un poquito adelante del que la lleva.
func _apply_dribble(p: Player, delta: float, s: PlayerBaseStats) -> void:
	var b: BallSettings = Balance.ball
	var bs := ball.state
	var target: Vector2 = p.ground_position() + p.facing * (s.body_radius + b.radius + s.dribble_offset)
	bs.spin = 0.0
	if p.is_dodge_moving():
		# En el enganche, la pelota va pegada al pie (si no, se queda atrás).
		bs.position = target
		bs.velocity = p.velocity
		return
	var desired: Vector2 = p.velocity + (target - bs.position) * s.dribble_gain
	bs.velocity = bs.velocity.lerp(desired, 1.0 - exp(-s.dribble_blend * delta))


func _on_ball_kicked(_kind: StringName, _power: float, _position: Vector3) -> void:
	controller = null
	kickoff_pending = false


## Lo estrellaron contra la pared: pierde la pelota y, si va perdiendo, gana un objeto.
func _on_player_wall_stunned(who: Node, _pos: Vector3) -> void:
	var p := who as Player
	if p == null or not players.has(p):
		return
	if controller == p:
		controller = null
	if items != null:
		items.award(p)


func _on_ball_reset() -> void:
	controller = null
	tackle_carrier = null


func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	# En la escena de prueba se rearma sola. En un partido armado desde el lobby,
	# lo maneja MatchFlow (pausa y avisa).
	if not PlayerManager.roster_active:
		spawn_players()
