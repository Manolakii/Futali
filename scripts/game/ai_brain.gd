class_name AiBrain
extends RefCounted
## El "cerebro" de un jugador de campo IA. No hace trampa: mueve el stick y
## aprieta botones (virtuales), igual que un humano, así juega con las mismas reglas.
## Las cuentas están en AiLogic (código puro).

var player: Player
## Práctica "rival que presiona": solo defiende, y si se queda con la pelota se la devuelve.
var defender_only: bool = false

var _think_left: float = 0.0
var _rng := RandomNumberGenerator.new()
var _move: Vector2 = Vector2.ZERO
var _sprint: bool = false
## Botones que aprieta este cuadro y cuántos cuadros los mantiene.
var _hold: Dictionary[StringName, float] = {}
var _has_ball_time: float = 0.0
var _kickoff_wait: float = 0.0
## Para los centros: a qué lugar del área está yendo (-1 = ninguno).
var _box_run: int = -1
## Barridas que ya vio venir (para decidir una sola vez si amaga).
var _seen_tackles: Dictionary[int, bool] = {}


func _init(p: Player) -> void:
	player = p
	_rng.randomize()
	_think_left = _rng.randf_range(0.0, 0.2)


## Se llama antes de que el jugador lea sus controles.
func update(delta: float) -> void:
	var inp: PlayerInput = player.input
	# Suelta los botones que ya cumplieron su tiempo.
	for action: StringName in _hold.keys():
		_hold[action] -= delta
		if _hold[action] <= 0.0:
			_hold.erase(action)
	_has_ball_time = _has_ball_time + delta if _has_ball() else 0.0

	# El amague se decide al toque (no espera a "pensar"): es de reflejos.
	_maybe_dodge(inp)

	_think_left -= delta
	if _think_left <= 0.0:
		_think_left = Balance.ai.think_interval
		_decide(delta)

	inp.move = _move
	inp.sprint = _sprint
	for action: StringName in PlayerInput.KEYBOARD_BUTTONS:
		inp.set_virtual(action, _hold.has(action))


## Si le viene una barrida, a veces la amaga (de costado, para salir de la línea).
func _maybe_dodge(inp: PlayerInput) -> void:
	var fp: FieldPlay = player.field_play
	if fp == null or player.state != Player.State.NORMAL:
		return
	var s: AiSettings = Balance.ai
	var me: Vector2 = player.ground_position()
	for r: Player in fp.players:
		if r.team == player.team or not r.is_sliding() or r.tackle_has_hit():
			continue
		var id: int = r.get_instance_id()
		var foot: Vector2 = r.ground_position() + r.slide_direction * Balance.player_base.body_radius
		if _seen_tackles.has(id) or not DuelLogic.tackle_threatens(me, foot, r.slide_direction, s.dodge_trigger_distance, 35.0):
			continue
		_seen_tackles[id] = true
		if _rng.randf() < s.dodge_chance:
			inp.dodge_dir = DuelLogic.dodge_direction(me, foot, r.slide_direction)
			_hold[PlayerInput.DODGE] = 0.02
		return
	# Se olvida de las barridas que ya terminaron.
	for id: int in _seen_tackles.keys():
		var o: Object = instance_from_id(id)
		if o == null or not (o as Player).is_sliding():
			_seen_tackles.erase(id)


## La IA usa la habilidad cuando la situación lo pide (y no siempre: `ability_chance`).
func _maybe_use_ability(me: Vector2, ball_pos: Vector2, rival_pos: Array[Vector2], goal_x: float, fp: FieldPlay, s: AiSettings, f: FieldSettings) -> bool:
	var ab: AbilityRunner = player.ability
	if ab.cooldown_left > 0.0 or ab.is_active() or fp.is_taking_kickoff(player):
		return false
	if _rng.randf() >= s.ability_chance:
		return false
	var goal := Vector2(goal_x, 0.0)
	var to_goal: Vector2 = (goal - me).normalized()
	var nearest: Vector2 = Vector2.INF
	for r: Vector2 in rival_pos:
		if r.distance_to(me) < nearest.distance_to(me):
			nearest = r
	var rival_ahead: float = INF
	if nearest != Vector2.INF and (nearest - me).dot(to_goal) > 0.0:
		rival_ahead = nearest.distance_to(me)
	var data: AbilityData = ab.data
	if data is FuryAbility:
		var carrier: Player = fp.controller
		var rival_carrier: bool = carrier != null and carrier.team != player.team and carrier.ground_position().distance_to(me) < s.ability_fury_range
		var loose_fight: bool = carrier == null and ball_pos.distance_to(me) < s.ability_fury_range and nearest.distance_to(ball_pos) < s.ability_fury_range
		if rival_carrier or loose_fight:
			_press(PlayerInput.ABILITY, Vector2.ZERO)
			return true
	elif not _has_ball():
		return false
	elif data is MercenaryShotAbility:
		if me.distance_to(goal) < s.ability_shot_range and me.x * signf(goal_x) > -2.0:
			var keeper_z: float = 0.0
			for k: Goalkeeper in fp.keepers:
				if k.team != player.team:
					keeper_z = k.position.z
			_press(PlayerInput.ABILITY, AiLogic.shot_target(goal_x, keeper_z, f.goal_width * 0.5, 0.6) - ball_pos)
			return true
	elif data is ShadowStepAbility:
		if rival_ahead < s.ability_dash_range:
			_press(PlayerInput.ABILITY, to_goal)
			return true
	elif data is WallPassAbility:
		if rival_ahead < s.ability_wall_range:
			_press(PlayerInput.ABILITY, to_goal)
			return true
	return false


## La IA usa el objeto cuando sirve: la lata si tiene a un rival en la mira, la
## chatarra si la vienen corriendo de atrás, las esporas si el que lleva la pelota está cerca.
func _maybe_use_item(me: Vector2, rivals: Array[Player]) -> bool:
	var it: ItemSettings = Balance.items
	var rival_pos: Array[Vector2] = []
	for r: Player in rivals:
		rival_pos.append(r.ground_position())
	match player.item:
		ItemLogic.CAN:
			# Apunta al rival más cercano que tenga a tiro (la lata va derecho).
			for r: Vector2 in rival_pos:
				var to: Vector2 = r - me
				if to.length() <= it.ai_can_range and to.length() > 1.0:
					_press(PlayerInput.ITEM, to)
					return true
		ItemLogic.SCRAP:
			for r: Vector2 in rival_pos:
				if r.distance_to(me) < 4.0 and (me - r).dot(player.facing) > 0.0:
					_press(PlayerInput.ITEM, player.facing)
					return true
		ItemLogic.SPORES:
			var carrier: Player = player.field_play.controller
			if carrier != null and carrier.team != player.team and carrier.ground_position().distance_to(me) < it.spores_throw_distance + 1.5:
				_press(PlayerInput.ITEM, carrier.ground_position() - me)
				return true
	return false


func _has_ball() -> bool:
	return player.field_play != null and player.field_play.controller == player


## Aprieta un botón un instante (o lo mantiene `seconds`) apuntando hacia `aim`.
func _press(action: StringName, aim: Vector2, seconds: float = 0.02) -> void:
	_hold[action] = seconds
	if aim != Vector2.ZERO:
		_move = aim.normalized()


func _decide(_delta: float) -> void:
	var fp: FieldPlay = player.field_play
	var ball: Ball = player.ball
	if fp == null or ball == null or player.state != Player.State.NORMAL:
		_move = Vector2.ZERO
		_sprint = false
		return
	if not _hold.is_empty():
		return # Está en medio de una patada (por ejemplo, cargando).

	var s: AiSettings = Balance.ai
	var f: FieldSettings = Balance.field
	var hl: float = f.length * 0.5
	var me: Vector2 = player.ground_position()
	var ball_pos: Vector2 = ball.state.position
	var attack: float = player.attack_side()
	var goal_x: float = attack * hl
	var own_goal := Vector2(-goal_x, 0.0)
	var mates: Array[Player] = []
	var rivals: Array[Player] = []
	for p: Player in fp.players:
		if p.team == player.team:
			mates.append(p)
		else:
			rivals.append(p)
	var rival_pos: Array[Vector2] = []
	for r: Player in rivals:
		rival_pos.append(r.ground_position())

	# --- Objetos ---
	if player.item != &"" and _maybe_use_item(me, rivals):
		return
	# --- Habilidad ---
	if player.ability != null and not defender_only and _maybe_use_ability(me, ball_pos, rival_pos, goal_x, fp, s, f):
		return

	# --- Saque del medio ---
	if fp.is_taking_kickoff(player):
		_kickoff(me, ball_pos, mates, attack, s)
		return
	_kickoff_wait = 0.0

	# --- Con la pelota ---
	if _has_ball():
		if defender_only:
			# Práctica: se la devuelvo al humano más cercano.
			if _has_ball_time > 0.5 and not rival_pos.is_empty():
				var nearest: Vector2 = rival_pos[0]
				for r: Vector2 in rival_pos:
					if r.distance_to(me) < nearest.distance_to(me):
						nearest = r
				_press(PlayerInput.PASS, nearest - ball_pos)
			else:
				_move = Vector2.ZERO
			return
		_with_ball(me, ball_pos, mates, rival_pos, goal_x, attack, s, f)
		return

	# --- Sin la pelota ---
	if ball.is_held():
		var holder_team: int = (ball.holder as Goalkeeper).team if ball.holder is Goalkeeper else -1
		if holder_team == player.team:
			# La tiene nuestro arquero: me abro y me ofrezco para el saque (nunca lo voy a buscar).
			var lane: float = 1.0 if player.player_index % 2 == 0 else -1.0
			_go_to(Vector2(-attack * hl * 0.25, lane * f.width * 0.3), s)
		else:
			# La tiene el arquero rival: vuelvo a defender.
			_go_to(AiLogic.cover_spot(Vector2(0.0, 0.0), own_goal, 0.55), s)
		return
	var carrier: Player = fp.controller
	var mate_pos: Array[Vector2] = []
	for m: Player in mates:
		mate_pos.append(m.ground_position())
	var i_chase: bool = mates[AiLogic.chaser_index(mate_pos, ball_pos)] == player

	# Pelota por el aire cerca y en ataque: ¡a rematarla!
	if ball.state.height > 0.5 and me.distance_to(ball_pos) < 2.6 and (ball_pos.x * attack) > 0.0 and ball.chain_team == player.team:
		_press(PlayerInput.SHOT, Vector2(goal_x, 0.0) - me)
		return

	# Un compañero (o nuestro arquero) la acaba de patear hacia acá: salgo a recibirla.
	var kicker: Player = ball.last_kick_player as Player
	var mate_passed: bool = kicker != null and kicker != player and kicker.team == player.team
	if is_instance_valid(ball.last_kicker) and ball.last_kicker is Goalkeeper and (ball.last_kicker as Goalkeeper).team == player.team:
		mate_passed = i_chase
	if carrier == null and mate_passed and ball.time_since_kick < Balance.player_base.one_touch_max_flight and ball.speed() > 2.0:
		_go_to(AiLogic.intercept_point(ball_pos, ball.state.velocity, me, Balance.player_base.run_speed), s)
		_sprint = true
		return

	# ¿La tiene mi equipo? La lleva un compañero, o está suelta pero pegada a un
	# compañero (cuando conduce, la pelota a veces se le aleja un poquito).
	var mate_carrier: Player = carrier if carrier != null and carrier.team == player.team else null
	if carrier == null:
		for m: Player in mates:
			if m != player and m.ground_position().distance_to(ball_pos) < s.team_ball_radius:
				mate_carrier = m
	if mate_carrier != null and AiLogic.in_cross_zone(mate_carrier.ground_position(), goal_x, attack, s.cross_zone_depth, f.goal_width * 0.5):
		# Va a tirar el centro: ataco el primer palo, el segundo o el punto penal,
		# donde haya menos marca.
		var spots := AiLogic.box_run_spots(mate_carrier.ground_position(), goal_x, attack, s.near_post_depth, s.far_post_depth, s.penalty_spot_depth)
		_box_run = AiLogic.pick_freest(spots, rival_pos, _box_run, s.box_run_hysteresis)
		_go_to(spots[_box_run], s)
		_sprint = me.distance_to(spots[_box_run]) > 1.5 and player.stamina_ratio() > 0.2
		return
	_box_run = -1
	if mate_carrier != null:
		# Me ofrezco en el lugar más libre adelante suyo, lejos de él.
		var gk: GoalkeeperCommon = Balance.goalkeeper_common
		var spot := AiLogic.best_support_spot(mate_carrier.ground_position(), me, attack, rival_pos, s.pass_lane_width, hl, f.width * 0.5, gk.area_length + 0.5, gk.area_width * 0.5)
		_go_to(spot, s)
		# En sprint, para despegarse del que la lleva (corre igual de rápido que él).
		_sprint = me.distance_to(spot) > 1.5 and player.stamina_ratio() > 0.25
		return

	# --- Defender ---
	if carrier != null:
		var c: Vector2 = carrier.ground_position()
		var danger: bool = c.distance_to(own_goal) < s.danger_distance
		var mate_pressing: bool = false
		for m: Player in mates:
			if m != player and m.ground_position().distance_to(c) < s.press_distance + 0.8:
				mate_pressing = true
		if i_chase or (danger and not mate_pressing):
			# Presiono al que la lleva: me paro entre él y nuestro arco, y barro.
			var goal_side: Vector2 = c + (own_goal - c).normalized() * s.press_distance
			var chance: float = s.danger_tackle_chance if danger else s.tackle_chance
			if me.distance_to(c) < s.tackle_range and _rng.randf() < chance:
				_press(PlayerInput.TACKLE, c - me)
				return
			_go_to(goal_side, s)
			_sprint = danger or me.distance_to(goal_side) > s.sprint_distance
			return
		# Mi compañero ya presiona: marco al otro rival para cortar el pase.
		var other: Player = null
		for r: Player in rivals:
			if r != carrier:
				other = r
		if other != null:
			var o: Vector2 = other.ground_position()
			_go_to(o + (own_goal - o).normalized() * s.mark_distance, s)
		else:
			_go_to(AiLogic.cover_spot(c, own_goal, 0.4), s)
		return

	# Pelota suelta: el más cercano va; el otro cubre.
	if i_chase:
		_go_to(AiLogic.intercept_point(ball_pos, ball.state.velocity, me, Balance.player_base.run_speed), s)
	else:
		_go_to(AiLogic.cover_spot(ball_pos, own_goal, 0.6), s)


func _with_ball(me: Vector2, ball_pos: Vector2, mates: Array[Player], rival_pos: Array[Vector2], goal_x: float, attack: float, s: AiSettings, f: FieldSettings) -> void:
	var dist_goal: float = me.distance_to(Vector2(goal_x, 0.0))
	# Si salió Stewie, la pared: se la paso.
	var helper: Stewie = player.field_play.helper_of(player)
	if helper != null and _has_ball_time > 0.15:
		_press(PlayerInput.PASS, helper.ground_position() + helper.velocity * 0.4 - ball_pos)
		return
	# Patear si está cerca del arco.
	if dist_goal < s.shoot_range and me.x * attack > 0.0:
		var keeper_z: float = 0.0
		for k: Goalkeeper in player.field_play.keepers:
			if k.team != player.team:
				keeper_z = k.position.z
		var target := AiLogic.shot_target(goal_x, keeper_z, f.goal_width * 0.5, 0.6)
		var aim: Vector2 = (target - ball_pos).normalized().rotated(deg_to_rad(_rng.randf_range(-s.aim_error_deg, s.aim_error_deg)))
		var roll: float = _rng.randf()
		if roll < s.placed_chance:
			_press(PlayerInput.PLACE_MOD, aim, 0.1)
			_press(PlayerInput.SHOT, aim, 0.03)
		elif roll < s.placed_chance + s.charge_chance:
			_press(PlayerInput.SHOT, aim, s.charge_time)
		else:
			_press(PlayerInput.SHOT, aim, 0.03)
		return
	# Pasarla si un compañero está más adelantado y libre.
	if _has_ball_time > s.pass_hold_time:
		for m: Player in mates:
			if m == player:
				continue
			var advance: float = (m.position.x - me.x) * attack
			if advance >= s.pass_min_advance and AiLogic.lane_open(ball_pos, m.ground_position(), rival_pos, s.pass_lane_width):
				_press(PlayerInput.PASS, m.ground_position() - ball_pos)
				return
	# Si no, encarar: hacia el arco, esquivando un poco al rival más cercano.
	var dir: Vector2 = (Vector2(goal_x, me.y * 0.4) - me).normalized()
	var nearest: Vector2 = Vector2.INF
	for r: Vector2 in rival_pos:
		if r.distance_to(me) < nearest.distance_to(me):
			nearest = r
	if nearest != Vector2.INF and nearest.distance_to(me) < 3.0 and (nearest - me).dot(dir) > 0.0:
		var away: Vector2 = Vector2(-dir.y, dir.x)
		if away.dot(me - nearest) < 0.0:
			away = -away
		dir = (dir + away * 0.8).normalized()
	_move = dir
	_sprint = player.stamina_ratio() > 0.4


func _kickoff(me: Vector2, ball_pos: Vector2, mates: Array[Player], attack: float, s: AiSettings) -> void:
	# El que está más cerca de la pelota saca; el otro espera atrás.
	var mate_pos: Array[Vector2] = []
	for m: Player in mates:
		mate_pos.append(m.ground_position())
	if mates[AiLogic.chaser_index(mate_pos, ball_pos)] != player:
		_go_to(Vector2(-attack * 4.0, -me.y), s)
		return
	if me.distance_to(ball_pos) > Balance.player_base.kick_reach * 0.95:
		# Se acerca de atrás de la pelota (sin ir más cerca de lo necesario).
		_move = (ball_pos - me).normalized() * 0.5
		_sprint = false
		return
	_move = Vector2.ZERO
	_kickoff_wait += Balance.ai.think_interval
	if _kickoff_wait < s.kickoff_delay:
		return
	var target: Vector2 = Vector2(-attack * 5.0, 3.0)
	for m: Player in mates:
		if m != player:
			target = m.ground_position()
	_press(PlayerInput.PASS, target - ball_pos)


func _go_to(target: Vector2, s: AiSettings) -> void:
	var to: Vector2 = target - player.ground_position()
	if to.length() < 0.4:
		_move = Vector2.ZERO
		_sprint = false
		return
	_move = to.normalized() * clampf(to.length() / 1.5, 0.3, 1.0)
	_sprint = to.length() > s.sprint_distance and player.stamina_ratio() > 0.3
