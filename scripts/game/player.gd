class_name Player
extends Node3D
## Jugador de campo. Por ahora es una cápsula del color del jugador, con una
## franja del color del equipo (la camiseta).
## Se encarga de lo suyo: leer los controles, moverse, patear, arrancar la barrida
## y pedir el empujón. Lo que pasa entre varios (robos, choques, quién tiene la
## pelota) lo resuelve FieldPlay.

enum State { NORMAL, SLIDING, STUCK, DOWN, AERIAL }

## Pase por arriba / centro (B con la pelota cerca).
const LOFTED := &"lofted"

## Tiro colocado (R1 + X).
const PLACED := &"placed"
## Medidas de las mallas base (se escalan con los datos).
const MESH_RADIUS := 0.4
const MESH_HEIGHT := 1.8

@export var ball: Ball
## 0 = P1, 1 = P2, etc. Define el color.
@export var player_index: int = 0
## 0 ataca hacia la derecha (+x), 1 hacia la izquierda.
@export var team: int = 0
## Cápsula quieta de prueba (sin controles).
@export var is_dummy: bool = false
## Índice del personaje en Balance.characters (sus multiplicadores y su habilidad).
@export var character: int = 0
## Lo maneja la IA (null = un humano o una cápsula quieta).
var brain: AiBrain = null
## La habilidad del personaje (LB / E). null si no tiene.
var ability: AbilityRunner = null
## Paso de sombra: intangible (lo atraviesan) y un ratito sin poder barrer al salir.
var _intangible_left: float = 0.0
var _tackle_block_left: float = 0.0
## Velocidad del enganche en curso (amague o paso de sombra).
var _dash_speed: float = 0.0
## El objeto que tiene (&"" = ninguno). Ver ItemLogic.
var item: StringName = &""
var _dizzy_left: float = 0.0
## Amague: cuánto queda del enganche, de la ventana para esquivar y para volver a amagar.
var _dodge_left: float = 0.0
var _dodge_window_left: float = 0.0
var _dodge_cooldown_left: float = 0.0
var _dodge_dir: Vector2 = Vector2.ZERO
## En teclado sin moverse, amaga una vez para cada lado.
var _dodge_side: float = 1.0
## Aturdido contra la pared (es estar en el piso, con cartelito).
var _stunned_left: float = 0.0
## Esta barrida ya fue amagada (para avisar una sola vez).
var _was_dodged: bool = false


func is_ai() -> bool:
	return brain != null


## Lo maneja la IA: lee botones virtuales en vez de un dispositivo.
func make_ai() -> void:
	brain = AiBrain.new(self)
	input.virtual = true
	input.use_keyboard = false
	input.joy_device = -1

var field_play: FieldPlay
var input := PlayerInput.new()
var velocity: Vector2 = Vector2.ZERO
var facing: Vector2 = Vector2.RIGHT
var stamina: float = 0.0
var state: State = State.NORMAL
var slide_direction: Vector2 = Vector2.RIGHT
## Lo pidió apretando A sin pelota; lo resuelve FieldPlay.
var push_requested: bool = false

var _state_left: float = 0.0
## La barrida ya tocó algo (pelota o jugador).
var _tackle_hit: bool = false
var _invulnerable_left: float = 0.0
var _stagger_left: float = 0.0
var _push_cooldown_left: float = 0.0
var _push_velocity: Vector2 = Vector2.ZERO
var _time_since_sprint: float = 0.0
var _charging: bool = false
var _placing: bool = false
## Remate aéreo: el botón quedó guardado esperando la pelota, y cómo va el salto.
var _aerial_buffer_left: float = 0.0
var _aerial_elapsed: float = 0.0
var _aerial_hit: bool = false
var _aerial_kind: StringName = &""
var _charge_time: float = 0.0
var _buffered_action: StringName = &""
var _buffered_charge: float = 0.0
var _buffer_left: float = 0.0
var _retouch_left: float = 0.0
var _rng := RandomNumberGenerator.new()

var _visual_root: Node3D
var _body: MeshInstance3D
var _body_material: StandardMaterial3D
var _shirt: MeshInstance3D
var _nose: MeshInstance3D
var _ring: MeshInstance3D


func _ready() -> void:
	# Que los jugadores se muevan antes que FieldPlay y la pelota en cada paso.
	process_physics_priority = -10
	stamina = Balance.player_base.stamina_max
	facing = Vector2.RIGHT if team == 0 else Vector2.LEFT
	_rng.randomize()
	var cs: CharacterStats = char_stats()
	if cs != null and cs.ability != null:
		ability = AbilityRunner.new(self, cs.ability)
	_build_visuals()
	Events.balance_changed.connect(_on_balance_changed)


# --- Personaje y habilidad ---

## Los multiplicadores del personaje (null si no hay).
func char_stats() -> CharacterStats:
	if character >= 0 and character < Balance.characters.size():
		return Balance.characters[character]
	return null


func is_fury() -> bool:
	return ability != null and ability.is_fury()


func _fury() -> FuryAbility:
	return ability.data as FuryAbility if is_fury() else null


## Un stat del personaje: el normal, o el de la Furia mientras dura.
func _mult(normal: StringName, fury_field: StringName) -> float:
	var cs: CharacterStats = char_stats()
	var base: float = float(cs.get(normal)) if cs != null else 1.0
	var f: FuryAbility = _fury()
	var fury_value: float = float(f.get(fury_field)) if f != null and fury_field != &"" else 0.0
	return AbilityLogic.stat_mult(base, fury_value, f != null)


func speed_mult() -> float:
	return _mult(&"speed_mult", &"speed_mult")


func sprint_mult() -> float:
	return _mult(&"sprint_mult", &"speed_mult")


func accel_mult() -> float:
	return _mult(&"accel_mult", &"accel_mult")


func shot_power_mult() -> float:
	return _mult(&"shot_power_mult", &"shot_power_mult")


## El pase: el del personaje, y en Furia además más fuerte (no toca fino).
func pass_power_mult() -> float:
	var f: FuryAbility = _fury()
	return _mult(&"pass_power_mult", &"") * (f.pass_power_mult if f != null else 1.0)


func weight() -> float:
	return Balance.player_base.weight * _mult(&"weight_mult", &"")


func push_mult() -> float:
	var f: FuryAbility = _fury()
	return f.push_mult if f != null else 1.0


func is_intangible() -> bool:
	return _intangible_left > 0.0


## ¿Puede patear ya mismo? (para las habilidades que necesitan la pelota al pie)
func can_ability_kick() -> bool:
	var s: PlayerBaseStats = Balance.player_base
	if state != State.NORMAL or ball == null:
		return false
	if field_play != null and field_play.is_taking_kickoff(self):
		return false
	return _can_kick(s)


## Paso de sombra: un dash intangible hacia donde apuntás (con la pelota pegada).
func shadow_step(sh: ShadowStepAbility) -> void:
	var dir: Vector2 = input.move.normalized() if input.move.length() > 0.1 else facing
	_start_dash(dir, sh.dash_distance, sh.dash_duration, sh.dash_duration)
	_intangible_left = sh.dash_duration
	_tackle_block_left = sh.dash_duration + sh.exit_recovery
	facing = dir


## Tiro de mercenario: cañonazo de lejos, comba a media distancia, picada de cerca.
func mercenary_kick(m: MercenaryShotAbility) -> bool:
	var s: PlayerBaseStats = Balance.player_base
	if not can_ability_kick():
		return false
	var origin: Vector2 = ball.state.position
	var goal_x: float = attack_side() * Balance.field.length * 0.5
	var goal := Vector2(goal_x, 0.0)
	var mode: StringName = AbilityLogic.mercenary_mode(origin.distance_to(goal), m.near_distance, m.far_distance)
	var aim: Vector2 = input.move.normalized() if input.move.length() > 0.1 else facing
	var assist_deg: float = (s.aim_assist_kb_deg if input.last_used_keyboard else s.aim_assist_joy_deg) * 1.5
	aim = AimAssist.assist(aim, origin, _goal_targets(), assist_deg, assist_deg * s.aim_assist_window_mult)
	var kind: StringName = PlayerInput.SHOT
	var speed: float = m.cannon_speed
	var lift: float = 0.0
	var spin: float = 0.0
	match mode:
		AbilityLogic.CURVE:
			kind = PLACED
			speed = m.curve_speed
			lift = m.curve_lift
			var target: Vector2 = origin + aim * (absf(goal_x - origin.x) / maxf(0.2, absf(aim.x)))
			var curve := KickLogic.curve_shot(origin, target, goal, speed, m.curve_deg)
			aim = curve.launch
			spin = curve.spin
		AbilityLogic.CHIP:
			kind = PlayerInput.LOB
			speed = m.chip_speed
			lift = m.chip_lift
	ball.kick(aim.normalized() * speed, lift, self)
	ball.state.spin = spin
	ball.reset_chain()
	_retouch_left = s.retouch_delay
	_charging = false
	_charge_time = 0.0
	Events.ball_kicked.emit(kind, 1.0 if mode == AbilityLogic.CANNON else 0.0, ball.get_center())
	return true


func ground_position() -> Vector2:
	return Vector2(position.x, position.z)


func attack_side() -> float:
	return 1.0 if team == 0 else -1.0


func is_charging() -> bool:
	return _charging


func charge_ratio() -> float:
	return KickLogic.charge_ratio(_charge_time, Balance.player_base) if _charging else 0.0


func is_overcharged() -> bool:
	return _charging and KickLogic.is_overcharged(_charge_time, Balance.player_base)


func stamina_ratio() -> float:
	return stamina / maxf(1.0, Balance.player_base.stamina_max)


func is_down() -> bool:
	return state == State.DOWN


func is_sliding() -> bool:
	return state == State.SLIDING


func is_invulnerable() -> bool:
	return _invulnerable_left > 0.0 or state == State.DOWN or is_dodging()


## En la ventana del amague: las barridas, empujones y latas le pasan de largo.
func is_dodging() -> bool:
	return _dodge_window_left > 0.0


## Haciendo el enganche (se mueve rápido de costado, con la pelota pegada).
func is_dodge_moving() -> bool:
	return _dodge_left > 0.0


func is_stunned() -> bool:
	return _stunned_left > 0.0 and state == State.DOWN


func was_dodged() -> bool:
	return _was_dodged


func mark_dodged() -> void:
	_was_dodged = true


## Puede llevar la pelota (no está barriendo, clavado ni en el piso, y no acaba de patear).
func can_control_ball() -> bool:
	return state == State.NORMAL and _retouch_left <= 0.0


## Acaba de patear: la pelota todavía no puede volver a tocarlo (ni rebotar en su cuerpo).
func just_kicked() -> bool:
	return _retouch_left > 0.0


func is_staggered() -> bool:
	return _stagger_left > 0.0


# --- Lo que le hace FieldPlay ---

func knock_down() -> void:
	var s: PlayerBaseStats = Balance.player_base
	state = State.DOWN
	_state_left = s.knockdown_time
	_charging = false
	_charge_time = 0.0
	_buffered_action = &""


## Mareado por las esporas: lento y con el stick torcido.
func make_dizzy(seconds: float) -> void:
	_dizzy_left = maxf(_dizzy_left, seconds)


func is_dizzy() -> bool:
	return _dizzy_left > 0.0


## Cambia cuánto se queda en el piso (por ejemplo, al tropezar con la chatarra).
func set_down_time(seconds: float) -> void:
	if state == State.DOWN:
		_state_left = seconds


## Quedó aturdido contra la pared: en el piso un rato más largo.
func wall_stun() -> void:
	knock_down()
	_state_left = Balance.player_base.wall_stun_time
	_stunned_left = _state_left


func stagger() -> void:
	var s: PlayerBaseStats = Balance.player_base
	if _stagger_left <= 0.0:
		velocity *= s.stagger_speed_mult
	_stagger_left = s.stagger_time


func apply_push(impulse: Vector2) -> void:
	_push_velocity += impulse


func tackle_has_hit() -> bool:
	return _tackle_hit


## La barrida tocó algo. Si `stop`, frena ahí (chocó a un jugador); si no, sigue
## deslizando hasta el final (se lleva la pelota puesta). Igual tarda en levantarse.
func register_tackle_hit(stop: bool) -> void:
	if state != State.SLIDING:
		return
	_tackle_hit = true
	if stop:
		state = State.STUCK
		_state_left = Balance.player_base.tackle_recovery
		velocity = Vector2.ZERO


## Lo pone en `spot`, quieto y parado, mirando hacia el arco rival (para el saque).
func reset_to(spot: Vector2) -> void:
	position = Vector3(spot.x, 0.0, spot.y)
	velocity = Vector2.ZERO
	_push_velocity = Vector2.ZERO
	facing = Vector2(attack_side(), 0.0)
	state = State.NORMAL
	_stagger_left = 0.0
	_charging = false
	_charge_time = 0.0
	_buffered_action = &""
	_dodge_left = 0.0
	_dodge_window_left = 0.0
	_stunned_left = 0.0
	_intangible_left = 0.0
	if ability != null:
		ability.stop()


func start_push_cooldown() -> void:
	_push_cooldown_left = Balance.player_base.push_cooldown


# --- Paso de física ---

func _physics_process(delta: float) -> void:
	var s: PlayerBaseStats = Balance.player_base
	if brain != null:
		brain.update(delta)
	input.poll(s.stick_deadzone)
	_tick_timers(delta)
	match state:
		State.NORMAL:
			_update_movement(delta, s)
			_update_actions(delta, s)
		State.SLIDING:
			_update_slide(delta, s)
		State.STUCK, State.DOWN:
			_update_recovery(delta, s)
		State.AERIAL:
			_update_aerial(delta, s)
	_apply_push_and_walls(delta, s)
	_update_visuals(s)


func _tick_timers(delta: float) -> void:
	_invulnerable_left -= delta
	_stagger_left -= delta
	_push_cooldown_left -= delta
	_retouch_left -= delta
	_buffer_left -= delta
	_aerial_buffer_left -= delta
	_dizzy_left -= delta
	_dodge_left -= delta
	_dodge_window_left -= delta
	_dodge_cooldown_left -= delta
	_intangible_left -= delta
	_tackle_block_left -= delta
	if ability != null:
		ability.update(delta)
	_stunned_left -= delta


func _update_movement(delta: float, s: PlayerBaseStats) -> void:
	var move: Vector2 = input.move
	if is_dizzy():
		# Mareado: el stick se tuerce para un lado y para el otro.
		var it: ItemSettings = Balance.items
		move = move.rotated(deg_to_rad(it.dizzy_wobble_deg) * sin(Time.get_ticks_msec() * 0.006))
	var sprinting: bool = input.sprint and move.length() > 0.1 and stamina > 0.0 and not is_dizzy()
	_time_since_sprint = 0.0 if sprinting else _time_since_sprint + delta
	stamina = MovementLogic.step_stamina(stamina, sprinting, _time_since_sprint, s, delta)

	if _dodge_left > 0.0:
		# El enganche: sale disparado para el costado, sin girar.
		velocity = _dodge_dir * _dash_speed
		return
	var top_speed: float = s.sprint_speed * sprint_mult() if sprinting else s.run_speed * speed_mult()
	if is_staggered():
		top_speed *= s.stagger_speed_mult
	if is_dizzy():
		top_speed *= Balance.items.dizzy_speed_mult
	var acc: float = accel_mult()
	velocity = MovementLogic.approach_velocity(velocity, move * top_speed, s.acceleration * acc, s.deceleration * acc, delta)
	if move.length() > 0.1:
		facing = MovementLogic.rotate_toward(facing, move.normalized(), s.turn_rate_deg * _mult(&"turn_mult", &""), delta)


func _update_slide(delta: float, s: PlayerBaseStats) -> void:
	var f: FuryAbility = _fury()
	var reach: float = s.tackle_distance * (f.tackle_distance_mult if f != null else 1.0)
	velocity = slide_direction * (reach / maxf(0.01, s.tackle_duration))
	_state_left -= delta
	if _state_left <= 0.0:
		# Termina en el piso: si erró, queda clavado más tiempo.
		state = State.STUCK
		_state_left = s.tackle_recovery if _tackle_hit else s.tackle_miss_stuck
		velocity *= 0.3


func _update_recovery(delta: float, s: PlayerBaseStats) -> void:
	velocity = MovementLogic.approach_velocity(velocity, Vector2.ZERO, s.acceleration, s.deceleration, delta)
	_state_left -= delta
	if _state_left <= 0.0:
		if state == State.DOWN:
			_invulnerable_left = s.getup_invulnerable
		state = State.NORMAL


func _apply_push_and_walls(delta: float, s: PlayerBaseStats) -> void:
	_push_velocity *= exp(-s.push_decay * delta)
	var total: Vector2 = velocity + _push_velocity
	var c := ArenaGeometry.resolve_circle(ground_position() + total * delta, s.body_radius, INF, Balance.field)
	var into_wall: float = 0.0
	for n: Vector2 in c.normals:
		var vn: float = velocity.dot(n)
		if vn < 0.0:
			velocity -= n * vn
		var pn: float = _push_velocity.dot(n)
		if pn < 0.0:
			into_wall = maxf(into_wall, -pn)
			_push_velocity -= n * pn
	if DuelLogic.wall_stuns(into_wall, s.wall_stun_min_speed) and not is_stunned():
		# Lo estrellaron contra la pared: queda aturdido (FieldPlay le saca la pelota).
		wall_stun()
		Events.player_wall_stunned.emit(self, global_position + Vector3.UP * 0.5)
	position = Vector3(c.position.x, 0.0, c.position.y)


func _update_actions(delta: float, s: PlayerBaseStats) -> void:
	input.dodge_threshold = s.dodge_stick_threshold
	if input.is_pressed(PlayerInput.DODGE) and _dodge_cooldown_left <= 0.0:
		_start_dodge(s)
	if input.is_pressed(PlayerInput.PASS):
		# A: con la pelota cerca es pase; sin pelota, empujón.
		if _ball_close(s):
			_buffer_action(PlayerInput.PASS, 0.0, s)
		elif _push_cooldown_left <= 0.0:
			push_requested = true
	if input.is_pressed(PlayerInput.LOB):
		_buffer_action(PlayerInput.LOB, 0.0, s)
	if input.is_pressed(PlayerInput.ITEM) and item != &"" and field_play != null and field_play.items != null:
		field_play.items.use(self, input.move)
	if input.is_pressed(PlayerInput.ABILITY) and ability != null:
		ability.try_activate()
		if _dodge_left > 0.0 or not is_instance_valid(ball):
			return
	if input.is_pressed(PlayerInput.TACKLE):
		# B: con la pelota cerca es pase aéreo (centro); sin pelota, barrida.
		if _ball_close(s):
			_buffer_action(LOFTED, 0.0, s)
		elif not _has_ball() and _tackle_block_left <= 0.0:
			_start_slide()
			return
	_update_shot_button(delta, s)
	if _aerial_buffer_left > 0.0 and _aerial_ready(s):
		_start_aerial(s)
		return

	if _buffered_action != &"" and _buffer_left <= 0.0:
		_buffered_action = &""
	if _buffered_action != &"" and _can_kick(s):
		_do_kick(_buffered_action, _buffered_charge, s)
		_buffered_action = &""


## Amague: un enganche corto para el lado del stick derecho (o de WASD). Si
## una barrida te llega justo en ese momento, pasa de largo.
func _start_dodge(s: PlayerBaseStats) -> void:
	var dir: Vector2 = input.dodge_dir
	if dir == Vector2.ZERO:
		if input.move.length() > 0.1:
			dir = input.move.normalized()
		else:
			dir = facing.orthogonal() * _dodge_side
			_dodge_side = -_dodge_side
	_start_dash(dir, s.dodge_distance, s.dodge_duration, s.dodge_window)
	_dodge_cooldown_left = s.dodge_cooldown


## Un enganche rápido (amague o paso de sombra): `window` es cuánto le pasan de largo.
func _start_dash(dir: Vector2, distance: float, duration: float, window: float) -> void:
	_dodge_dir = dir.normalized()
	_dodge_left = duration
	_dash_speed = distance / maxf(0.01, duration)
	_dodge_window_left = window


func _start_slide() -> void:
	state = State.SLIDING
	_tackle_hit = false
	_was_dodged = false
	_state_left = Balance.player_base.tackle_duration
	slide_direction = input.move.normalized() if input.move.length() > 0.1 else facing
	facing = slide_direction
	_charging = false
	_charge_time = 0.0
	_buffered_action = &""


func _has_ball() -> bool:
	return field_play != null and field_play.controller == self


## Tiro: R1 + X es colocado; X solo carga, pero únicamente con la pelota cerca.
## Si apretás sin pelota no carga nada; si llegás a la pelota con el botón
## apretado, empieza a cargar desde cero.
func _update_shot_button(delta: float, s: PlayerBaseStats) -> void:
	if input.is_pressed(PlayerInput.SHOT):
		_placing = input.is_held(PlayerInput.PLACE_MOD)
		if _ball_airborne_near(s):
			# Pelota en el aire: remate aéreo (cabezazo, volea o chilena).
			_aerial_buffer_left = s.aerial_buffer_time
			_placing = true # Que soltar el botón no dispare un tiro común.
		elif _placing:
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


## La pelota está cerca y se puede patear: es mía o está suelta. Si la lleva un
## rival, no: al que la lleva solo se la sacás barriendo (DECISIONES 2026-11-28).
func _ball_close(s: PlayerBaseStats) -> bool:
	if ball == null or ball.is_held():
		return false
	if field_play != null:
		var owner_player: Player = field_play.controller
		if owner_player != null and owner_player != self and owner_player.team != team:
			return false
		if field_play.tackle_carrier != null and field_play.tackle_carrier != self:
			return false
	return ball.state.position.distance_to(ground_position()) <= s.dribble_control_radius \
		and ball.state.height <= s.kick_max_height


# --- Juego aéreo ---

## La pelota viene por el aire y está cerca (para saber si X es remate aéreo).
func _ball_airborne_near(s: PlayerBaseStats) -> bool:
	if ball == null or ball.is_held():
		return false
	return ball.state.height >= s.aerial_min_height \
		and ball.state.position.distance_to(ground_position()) <= s.aerial_trigger_range


## Ya conviene saltar: la pelota está al alcance del salto.
func _aerial_ready(s: PlayerBaseStats) -> bool:
	if ball == null or ball.is_held() or ball.state.height < s.aerial_min_height:
		return false
	var reach: float = s.aerial_lunge_speed * s.aerial_time * 0.6 + s.aerial_contact_radius
	return ball.state.position.distance_to(ground_position()) <= reach


func _start_aerial(_s: PlayerBaseStats) -> void:
	state = State.AERIAL
	_state_left = Balance.player_base.aerial_time
	_aerial_elapsed = 0.0
	_aerial_buffer_left = 0.0
	_aerial_hit = false
	_aerial_kind = &""
	_charging = false
	_charge_time = 0.0
	_buffered_action = &""


## En el aire: se tira hacia la pelota y, si la alcanza, remata.
func _update_aerial(delta: float, s: PlayerBaseStats) -> void:
	_aerial_elapsed += delta
	_state_left -= delta
	if not _aerial_hit and ball != null and not ball.is_held():
		# Hacia donde va a estar la pelota en un ratito.
		var target: Vector2 = ball.state.position + ball.state.velocity * 0.08
		var to: Vector2 = target - ground_position()
		velocity = to.normalized() * minf(s.aerial_lunge_speed, to.length() / maxf(delta, 0.001)) if to.length() > 0.05 else Vector2.ZERO
		var side_dist: float = ball.state.position.distance_to(ground_position())
		if side_dist <= s.aerial_contact_radius and ball.state.height <= s.aerial_max_height:
			_aerial_strike(s)
	if _state_left <= 0.0:
		state = State.STUCK
		_state_left = s.aerial_recovery if _aerial_hit else s.aerial_miss_time
		velocity *= 0.3


func _aerial_strike(s: PlayerBaseStats) -> void:
	_aerial_hit = true
	var goal := Vector2(attack_side() * Balance.field.length * 0.5, 0.0)
	var to_goal: Vector2 = goal - ball.state.position
	var kind: StringName = KickLogic.aerial_kind(ball.state.height, facing, to_goal, s.header_height, s.chilena_angle_deg)
	_aerial_kind = kind
	# Apunta al arco rival con la ayuda de siempre (con el stick, si lo movés).
	var aim: Vector2 = input.move.normalized() if input.move.length() > 0.1 else to_goal.normalized()
	if kind == &"chilena":
		aim = to_goal.normalized() # La chilena va para atrás, al arco.
	var assist_deg: float = s.aim_assist_kb_deg if input.last_used_keyboard else s.aim_assist_joy_deg
	aim = AimAssist.assist(aim, ball.state.position, _goal_targets(), assist_deg, assist_deg * s.aim_assist_window_mult)

	var passer: Player = ball.last_kick_player as Player
	var passer_is_mate: bool = passer != null and passer != self and passer.team == team and ball.chain_team == team
	var one_touch: bool = KickLogic.is_one_touch(passer_is_mate, ball.time_since_kick, s.one_touch_max_flight, 0.0, s.one_touch_window)
	var links: int = mini(ball.pass_chain + 1, s.one_touch_max_links) if one_touch else 0

	var speed: float = s.volley_speed
	var lift: float = 0.5
	match kind:
		&"header":
			speed = s.header_speed
			lift = 0.0
		&"chilena":
			speed = s.chilena_speed
	speed *= KickLogic.one_touch_power(links, s.one_touch_power_per_link, s.one_touch_max_links) * shot_power_mult()
	ball.kick(aim.normalized() * speed, lift, self)
	if kind == &"header":
		ball.state.vertical_speed = -s.header_down # Pique hacia abajo.
	ball.pass_chain = links
	ball.chain_team = team
	ball.one_timer = links > 0
	_retouch_left = s.retouch_delay
	Events.ball_kicked.emit(kind, 0.0, ball.get_center())
	Events.aerial_strike.emit(kind, ball.get_center())
	if links > 0:
		Events.one_touch_kick.emit(links, ball.get_center())


func is_aerial() -> bool:
	return state == State.AERIAL


func _buffer_action(action: StringName, charge: float, s: PlayerBaseStats) -> void:
	_buffered_action = action
	_buffered_charge = charge
	_buffer_left = s.input_buffer_time


func _can_kick(s: PlayerBaseStats) -> bool:
	if not _ball_close(s):
		return false
	var dist: float = ball.state.position.distance_to(ground_position())
	return dist <= s.kick_reach and ball.state.height <= s.kick_max_height


func _do_kick(action: StringName, charge_time: float, s: PlayerBaseStats) -> void:
	var aim: Vector2 = input.move.normalized() if input.move.length() > 0.1 else facing
	var assist_deg: float = s.aim_assist_kb_deg if input.last_used_keyboard else s.aim_assist_joy_deg
	var window_deg: float = assist_deg * s.aim_assist_window_mult
	var origin: Vector2 = ball.state.position
	var speed: float = 0.0
	var lift: float = 0.0
	var power: float = 0.0
	var spin: float = 0.0

	# ¿De primera? Le llegó de un compañero y casi no la controló.
	var passer: Player = ball.last_kick_player as Player
	var passer_is_mate: bool = passer != null and passer != self and passer.team == team and ball.chain_team == team
	var controlled_for: float = field_play.control_time if field_play != null and field_play.controller == self else 0.0
	var one_touch: bool = KickLogic.is_one_touch(passer_is_mate, ball.time_since_kick, s.one_touch_max_flight, controlled_for, s.one_touch_window)
	var links: int = mini(ball.pass_chain + 1, s.one_touch_max_links) if one_touch else 0

	var pass_target: Player = null
	var homing: Node3D = null
	match action:
		PlayerInput.PASS, LOFTED:
			# A es pase: va al compañero. Sin mover el stick, siempre; moviéndolo,
			# salvo que apuntes claramente a otro lado.
			var targets: Array[Vector2] = _teammate_targets(s)
			if input.move.length() <= 0.1 and not targets.is_empty():
				aim = (targets[0] - origin).normalized()
			var pass_mult: float = _mult(&"aim_assist_mult", &"")
			var assisted: Vector2 = AimAssist.assist(aim, origin, targets, s.pass_assist_deg * pass_mult, s.pass_assist_window_deg * pass_mult)
			pass_target = _mate_in_window(aim, origin, s)
			aim = assisted
			# La pared de Stewie: si está en la cancha y apuntás para su lado, va a él.
			var helper: Node3D = field_play.helper_of(self) if field_play != null else null
			if helper != null and rad_to_deg(absf(aim.angle_to(_helper_target(helper, s) - origin))) < s.pass_assist_window_deg:
				homing = helper
			if action == LOFTED:
				var dist: float = 10.0
				if pass_target != null:
					dist = origin.distance_to(targets[0])
				lift = s.lofted_lift
				speed = KickLogic.lofted_speed(dist, lift, Balance.ball.gravity, s.lofted_target_height, s.lofted_min_speed, s.lofted_max_speed)
			else:
				speed = s.pass_speed * pass_power_mult()
		PlayerInput.LOB:
			aim = AimAssist.assist(aim, origin, _goal_targets(), assist_deg, window_deg)
			speed = s.lob_speed * shot_power_mult()
			lift = s.lob_lift
		PLACED:
			# Más suave, a media altura y con más ayuda: para ponerla en un rincón.
			var placed_deg: float = assist_deg * s.placed_aim_assist_mult
			aim = AimAssist.assist(aim, origin, _goal_targets(), placed_deg, placed_deg * s.aim_assist_window_mult)
			speed = s.placed_speed * shot_power_mult()
			lift = s.placed_lift
			# Comba: sale abierto y se cierra hacia donde apuntaste.
			var goal_x: float = attack_side() * Balance.field.length * 0.5
			var target: Vector2 = origin + aim * (absf(goal_x - origin.x) / maxf(0.2, absf(aim.x)))
			var curve := KickLogic.curve_shot(origin, target, Vector2(goal_x, 0.0), speed, s.placed_curve_deg)
			aim = curve.launch
			spin = curve.spin
		PlayerInput.SHOT:
			var shot := KickLogic.shot_from_charge(charge_time, s, _rng)
			aim = AimAssist.assist(aim, origin, _goal_targets(), assist_deg, window_deg)
			aim = aim.rotated(deg_to_rad(shot.deviation_deg))
			speed = shot.speed * shot_power_mult()
			lift = shot.lift
			power = KickLogic.charge_ratio(charge_time, s)

	if field_play != null and field_play.is_taking_kickoff(self):
		# Saque del medio: solo para atrás o al costado.
		aim = KickLogic.kickoff_direction(aim, attack_side())
		spin = 0.0
		links = 0
	speed *= KickLogic.one_touch_power(links, s.one_touch_power_per_link, s.one_touch_max_links)
	ball.kick(aim.normalized() * speed, lift, self)
	ball.state.spin = spin
	ball.pass_chain = links
	ball.chain_team = team
	ball.one_timer = links > 0
	if homing == null:
		homing = pass_target
	if homing != null and not (field_play != null and field_play.is_taking_kickoff(self)):
		# Medio teledirigido: en el aire dobla un poquito hacia el compañero.
		ball.homing_target = homing
		ball.homing_left = s.pass_homing_time
		ball.homing_rate = deg_to_rad(s.pass_homing_deg_per_s)
	_retouch_left = s.retouch_delay
	Events.ball_kicked.emit(action, power, ball.get_center())
	if links > 0:
		Events.one_touch_kick.emit(links, ball.get_center())


## El compañero al que apuntás más o menos (dentro de la ventana del pase), o null.
func _mate_in_window(aim: Vector2, origin: Vector2, s: PlayerBaseStats) -> Player:
	if field_play == null:
		return null
	var best: Player = null
	var best_ang: float = deg_to_rad(s.pass_assist_window_deg)
	for mate: Player in field_play.players:
		if mate == self or mate.team != team:
			continue
		var ang: float = absf(aim.angle_to(mate.ground_position() - origin))
		if ang <= best_ang:
			best = mate
			best_ang = ang
	return best


## Boca del arco rival, un poco adentro de los palos.
func _goal_targets() -> Array[Vector2]:
	var f: FieldSettings = Balance.field
	var x: float = attack_side() * f.length * 0.5
	var inner: float = maxf(0.0, f.goal_width * 0.5 - Balance.ball.radius * 2.0)
	var targets: Array[Vector2] = [Vector2(x, -inner), Vector2(x, inner)]
	return targets


## Compañeros, adonde van a estar en un ratito (el pase va a la carrera).
## Adonde va a estar Stewie cuando le llegue el pase.
func _helper_target(helper: Node3D, s: PlayerBaseStats) -> Vector2:
	var pos := Vector2(helper.global_position.x, helper.global_position.z)
	var travel: float = ground_position().distance_to(pos) / maxf(1.0, s.pass_speed)
	return pos + (helper as Stewie).velocity * travel


func _teammate_targets(s: PlayerBaseStats) -> Array[Vector2]:
	var targets: Array[Vector2] = []
	if field_play == null:
		return targets
	# Stewie primero: si está, la pared es la idea.
	var helper: Node3D = field_play.helper_of(self)
	if helper != null:
		var hp: Vector2 = _helper_target(helper, s)
		targets.append(hp)
		targets.append(hp)
	for mate: Player in field_play.players:
		if mate == self or mate.team != team:
			continue
		# Adonde va a estar cuando llegue la pelota (como mucho, pass_lead_time × 3).
		var travel: float = ground_position().distance_to(mate.ground_position()) / maxf(1.0, s.pass_speed)
		var lead: float = clampf(travel, s.pass_lead_time, s.pass_lead_time * 3.0)
		var point: Vector2 = mate.ground_position() + mate.velocity * lead
		targets.append(point)
		targets.append(point)
	return targets


# --- Dibujo ---

func _update_visuals(s: PlayerBaseStats) -> void:
	var radius_scale: float = s.body_radius / MESH_RADIUS
	var height_scale: float = s.body_height / MESH_HEIGHT
	_ring.scale = Vector3.ONE * radius_scale

	# Barriendo o en el piso, la cápsula se acuesta en la dirección del movimiento.
	var lean: float = 0.0
	match state:
		State.SLIDING, State.STUCK:
			lean = deg_to_rad(70.0)
		State.DOWN:
			lean = deg_to_rad(88.0)
	if is_staggered():
		lean = deg_to_rad(18.0) * sin(Time.get_ticks_msec() * 0.06)
	var lean_dir: Vector2 = slide_direction if state != State.NORMAL else facing
	if is_dodge_moving():
		# El enganche: se tira para el costado.
		lean = deg_to_rad(28.0)
		lean_dir = _dodge_dir
	elif is_stunned():
		# Aturdido: tirado y dando vueltitas.
		lean_dir = Vector2.RIGHT.rotated(Time.get_ticks_msec() * 0.012)

	# En el aire: salta (arco) y se inclina; la chilena, para atrás.
	_visual_root.position.y = 0.0
	if state == State.AERIAL:
		var t: float = clampf(_aerial_elapsed / maxf(0.01, s.aerial_time), 0.0, 1.0)
		_visual_root.position.y = sin(t * PI) * s.aerial_jump_height
		lean_dir = facing
		match _aerial_kind:
			&"chilena":
				lean = deg_to_rad(-150.0) * t
			&"header":
				lean = deg_to_rad(35.0) * sin(t * PI)
			_:
				lean = deg_to_rad(25.0) * t
	var lean_axis := Vector3(lean_dir.y, 0.0, -lean_dir.x)
	_visual_root.basis = Basis(lean_axis.normalized(), lean) if lean != 0.0 else Basis.IDENTITY
	_visual_root.scale = Vector3(radius_scale, height_scale, radius_scale)
	if is_fury():
		# Furia: más grandote (hasta que llegue el modelo de Tali Furia).
		_visual_root.scale *= (ability.data as FuryAbility).visual_scale

	# Mientras carga, se "infla" un poco; si se pasa, titila en blanco.
	var squash: float = 1.0 + charge_ratio() * 0.12
	_body.scale = Vector3(squash, 1.0, squash)
	_nose.position = Vector3(facing.x, 0.0, facing.y) * MESH_RADIUS + Vector3.UP * MESH_HEIGHT * 0.7
	var base_color: Color = _color()
	if is_overcharged():
		var blink: bool = int(Time.get_ticks_msec() / 70) % 2 == 0
		_body_material.albedo_color = Color.WHITE if blink else base_color
	elif is_intangible():
		_body_material.albedo_color = Color(0.55, 0.25, 0.85) # Paso de sombra: violeta.
	elif is_fury():
		_body_material.albedo_color = base_color.lerp(Color(0.95, 0.15, 0.1), 0.55 + 0.15 * sin(Time.get_ticks_msec() * 0.02))
	elif is_dodging():
		_body_material.albedo_color = base_color.lerp(Color(0.7, 1.0, 1.0), 0.45)
	elif _invulnerable_left > 0.0:
		_body_material.albedo_color = base_color.lerp(Color.WHITE, 0.5 if int(Time.get_ticks_msec() / 60) % 2 == 0 else 0.0)
	else:
		_body_material.albedo_color = base_color.lerp(Color.WHITE, charge_ratio() * 0.35)


## Color de la cápsula y el aro: el del jugador, o gris si es IA.
func _color() -> Color:
	return PlayerManager.AI_COLOR if is_ai() else PlayerManager.color_for(player_index)


func _build_visuals() -> void:
	var color: Color = _color()
	_visual_root = Node3D.new()
	add_child(_visual_root)

	_body_material = StandardMaterial3D.new()
	_body_material.albedo_color = color
	_body_material.roughness = 0.7
	var capsule := CapsuleMesh.new()
	capsule.radius = MESH_RADIUS
	capsule.height = MESH_HEIGHT
	_body = MeshInstance3D.new()
	_body.mesh = capsule
	_body.material_override = _body_material
	_body.position.y = MESH_HEIGHT * 0.5
	_visual_root.add_child(_body)

	# Camiseta: franja del color del equipo.
	var shirt_mesh := CylinderMesh.new()
	shirt_mesh.top_radius = MESH_RADIUS * 1.06
	shirt_mesh.bottom_radius = MESH_RADIUS * 1.06
	shirt_mesh.height = MESH_HEIGHT * 0.3
	var shirt_mat := StandardMaterial3D.new()
	shirt_mat.albedo_color = PlayerManager.team_color(team)
	shirt_mat.roughness = 0.8
	_shirt = MeshInstance3D.new()
	_shirt.mesh = shirt_mesh
	_shirt.material_override = shirt_mat
	_shirt.position.y = MESH_HEIGHT * 0.55
	_body.add_child(_shirt)
	_shirt.position = Vector3(0.0, MESH_HEIGHT * 0.05, 0.0)

	# "Nariz" para ver para dónde mira.
	var nose_mesh := BoxMesh.new()
	nose_mesh.size = Vector3(0.18, 0.12, 0.18)
	var nose_mat := StandardMaterial3D.new()
	nose_mat.albedo_color = Color(0.95, 0.95, 0.95)
	_nose = MeshInstance3D.new()
	_nose.mesh = nose_mesh
	_nose.material_override = nose_mat
	_visual_root.add_child(_nose)

	# Aro del color del jugador bajo los pies (no se acuesta con la cápsula).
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
