class_name Commentator
extends Node
## El relator bobo: escucha lo que pasa en la cancha y tira una frase (la muestra
## el HUD). También mide qué tan bueno fue cada gol, para el grito.
## Las frases y los números están en data/commentary.tres; las cuentas, en CommentaryLogic.

## Dijo algo (el HUD lo muestra abajo).
signal spoke(text: String)

const KEEPER_NAMES: Array[String] = ["Champaka", "Pipo"]

@export var ball: Ball
@export var field_play: FieldPlay

## El último remate: tipo, desde dónde, toques de primera y si fue jugada épica.
var _shot_kind: StringName = &""
var _shot_pos: Vector2 = Vector2.ZERO
var _shot_links: int = 0
var _shot_epic: bool = false

var _rng := RandomNumberGenerator.new()
var _last_index: Dictionary[StringName, int] = {}
var _last_spoke_msec: int = -100000
var _current_priority: int = 0
var _warned_last_seconds: bool = false


func _ready() -> void:
	_rng.randomize()
	Events.ball_kicked.connect(_on_ball_kicked)
	Events.aerial_strike.connect(_on_aerial_strike)
	Events.one_touch_kick.connect(_on_one_touch_kick)
	Events.epic_moment_started.connect(_on_epic_started)
	Events.goal_celebration_started.connect(_on_goal_celebration_started)
	Events.keeper_saved.connect(_on_keeper_saved)
	Events.keeper_blunder.connect(_on_keeper_blunder)
	Events.player_tackled.connect(_on_player_tackled)
	Events.tackle_dodged.connect(_on_tackle_dodged)
	Events.player_wall_stunned.connect(_on_player_wall_stunned)
	Events.item_used.connect(_on_item_used)
	Events.ability_used.connect(func(p: Node, ab: StringName) -> void: _chatter(ab, {"name": name_of(p)}))
	Events.golden_goal_started.connect(_on_golden_goal_started)
	Events.match_started.connect(_on_match_started)
	Events.match_finished.connect(_on_match_finished)


## Qué tan bueno fue el gol que se acaba de hacer (0 a 3), para el grito.
func goal_hype() -> int:
	var c: CommentarySettings = Balance.commentary
	var goal_x: float = Balance.field.length * 0.5 * (signf(ball.state.position.x) if ball != null else 1.0)
	var distance: float = _shot_pos.distance_to(Vector2(goal_x, 0.0))
	return CommentaryLogic.goal_hype(_shot_kind, distance, _shot_links, _shot_epic, c.long_range_distance)


## Dice una frase de la lista `key` (si puede: las más importantes pisan a las otras).
func say(key: StringName, priority: int, vars: Dictionary = {}) -> bool:
	var c: CommentarySettings = Balance.commentary
	var lines: PackedStringArray = c.get(key)
	if lines.is_empty():
		return false
	var now: int = Time.get_ticks_msec()
	var since: float = float(now - _last_spoke_msec) / 1000.0
	var current: int = _current_priority if since < c.line_time else 0
	if not CommentaryLogic.can_speak(priority, current, since, c.cooldown):
		return false
	var i: int = CommentaryLogic.pick_index(lines.size(), _last_index.get(key, -1), _rng.randf())
	_last_index[key] = i
	_last_spoke_msec = now
	_current_priority = priority
	spoke.emit(CommentaryLogic.fill(lines[i], vars))
	return true


func _process(_delta: float) -> void:
	var r: MatchRules = MatchState.rules
	var c: CommentarySettings = Balance.commentary
	if _warned_last_seconds or not MatchState.is_playing() or r.practice or r.golden_goal or r.goal_target > 0:
		return
	if r.time_left <= c.last_seconds and r.time_left > 0.0:
		_warned_last_seconds = true
		say(&"last_seconds_lines", 2)


## Nombre para el relator: el personaje y quién lo maneja.
static func name_of(p: Node) -> String:
	var pl := p as Player
	if pl == null:
		return "alguien"
	var who: String = "IA" if pl.is_ai() else "P%d" % (pl.player_index + 1)
	if pl.character >= 0 and pl.character < Balance.characters.size():
		return "%s (%s)" % [Balance.characters[pl.character].display_name, who]
	return who


func _chatter(key: StringName, vars: Dictionary) -> void:
	if _rng.randf() < Balance.commentary.chatter_chance:
		say(key, 1, vars)


func _on_ball_kicked(kind: StringName, _power: float, pos: Vector3) -> void:
	_shot_kind = kind
	_shot_pos = Vector2(pos.x, pos.z)
	_shot_links = 0
	_shot_epic = false


func _on_aerial_strike(kind: StringName, _pos: Vector3) -> void:
	_shot_kind = kind


func _on_one_touch_kick(links: int, _pos: Vector3) -> void:
	_shot_links = links


func _on_epic_started() -> void:
	# La cámara lenta del gol también avisa; esa no cuenta como jugada épica.
	if ball != null and ball.is_in_goal():
		return
	_shot_epic = true
	say(&"epic", 2)


func _on_goal_celebration_started(team: int, scorer: Node) -> void:
	var vars: Dictionary = {"name": name_of(scorer), "keeper": KEEPER_NAMES[1 - team], "team": PlayerManager.TEAM_NAMES[team]}
	var key: StringName = &"goal"
	if scorer is Player and (scorer as Player).team != team:
		key = &"own_goal"
	elif goal_hype() >= 2:
		key = &"great_goal"
	say(key, 3, vars)


func _on_keeper_saved(outcome: int, pos: Vector3) -> void:
	var key: StringName = &"belly" if outcome == GoalkeeperLogic.Save.CLEAR else &"save"
	say(key, 2 if key == &"belly" else 1, {"keeper": KEEPER_NAMES[0 if pos.x < 0.0 else 1]})


func _on_keeper_blunder(_keeper: Node, pos: Vector3) -> void:
	say(&"blunder", 2, {"keeper": KEEPER_NAMES[0 if pos.x < 0.0 else 1]})


func _on_player_tackled(pos: Vector3) -> void:
	# El que barrió: el que está barriendo más cerca del golpe.
	var tackler: Player = null
	if field_play != null:
		var best: float = 3.0
		for p: Player in field_play.players:
			var d: float = p.global_position.distance_to(pos)
			if (p.is_sliding() or p.state == Player.State.STUCK) and d < best:
				best = d
				tackler = p
	if tackler != null:
		_chatter(&"tackle", {"name": name_of(tackler)})


func _on_tackle_dodged(dodger: Node, _pos: Vector3) -> void:
	_chatter(&"dodge", {"name": name_of(dodger)})


func _on_player_wall_stunned(p: Node, _pos: Vector3) -> void:
	_chatter(&"wall", {"name": name_of(p)})


func _on_item_used(p: Node, _item: StringName) -> void:
	_chatter(&"item", {"name": name_of(p)})


func _on_golden_goal_started() -> void:
	say(&"golden_goal", 3)


func _on_match_started() -> void:
	_warned_last_seconds = false
	if not MatchState.rules.practice:
		say(&"kickoff", 3)


func _on_match_finished(winner: int) -> void:
	if winner < 0:
		say(&"draw", 4)
	else:
		say(&"win", 4, {"team": PlayerManager.TEAM_NAMES[winner]})
