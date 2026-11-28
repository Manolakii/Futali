class_name Items
extends Node3D
## Los objetos en la cancha: nubes de esporas, trampas de chatarra y latas.
## Los da FieldPlay (al voltear a alguien que va perdiendo) y los usa el jugador
## con LT (Q en teclado).

@export var field_play: FieldPlay

var _rng := RandomNumberGenerator.new()
## Cada efecto: {"kind", "pos": Vector2, "left": float, "team": int (el que lo tiró), "node": Node3D, ...}
var _active: Array[Dictionary] = []


func _ready() -> void:
	process_physics_priority = -4
	_rng.randomize()
	if field_play != null:
		field_play.items = self


## Al que voltearon le puede tocar un objeto (si su equipo no va ganando).
func award(victim: Player) -> void:
	var score: Array[int] = MatchState.rules.score
	var own: int = score[victim.team]
	var rival: int = score[1 - victim.team]
	if not ItemLogic.should_award(own, rival, Balance.items.award_when_tied, victim.item != &""):
		return
	victim.item = ItemLogic.pick(_rng)
	Events.item_awarded.emit(victim, victim.item)


## Usa el objeto del jugador, hacia donde apunta.
func use(p: Player, aim: Vector2) -> void:
	var item: StringName = p.item
	if item == &"":
		return
	p.item = &""
	var it: ItemSettings = Balance.items
	var dir: Vector2 = aim.normalized() if aim.length() > 0.1 else p.facing
	var me: Vector2 = p.ground_position()
	match item:
		ItemLogic.SPORES:
			var at: Vector2 = _clamp_in_field(me + dir * it.spores_throw_distance)
			_add({"kind": item, "pos": at, "left": it.spores_duration, "team": p.team}, _make_cloud())
		ItemLogic.SCRAP:
			var at: Vector2 = _clamp_in_field(me - dir * (Balance.player_base.body_radius + it.scrap_radius + 0.3))
			_add({"kind": item, "pos": at, "left": it.scrap_duration, "team": p.team}, _make_scrap())
		ItemLogic.CAN:
			var at: Vector2 = me + dir * (Balance.player_base.body_radius + it.can_radius + 0.2)
			_add({"kind": item, "pos": at, "vel": dir * it.can_speed, "left": it.can_max_time, "team": p.team, "bounces": 0}, _make_can())
	Events.item_used.emit(p, item)


func active_count(kind: StringName = &"") -> int:
	return _active.filter(func(e: Dictionary) -> bool: return kind == &"" or e["kind"] == kind).size()


func clear_all() -> void:
	for e: Dictionary in _active:
		(e["node"] as Node3D).queue_free()
	_active.clear()


func _physics_process(delta: float) -> void:
	if field_play == null:
		return
	var it: ItemSettings = Balance.items
	for e: Dictionary in _active.duplicate():
		e["left"] = float(e["left"]) - delta
		match e["kind"]:
			ItemLogic.SPORES:
				for p: Player in _rivals_of(e["team"]):
					if p.ground_position().distance_to(e["pos"]) <= it.spores_radius:
						p.make_dizzy(it.dizzy_time)
			ItemLogic.SCRAP:
				for p: Player in _rivals_of(e["team"]):
					if not p.is_down() and p.ground_position().distance_to(e["pos"]) <= it.scrap_radius + Balance.player_base.body_radius * 0.5:
						_trip(p)
						e["left"] = 0.0
						break
			ItemLogic.CAN:
				_move_can(e, delta, it)
		var node := e["node"] as Node3D
		node.position = Vector3(e["pos"].x, node.position.y, e["pos"].y)
		if e["kind"] == ItemLogic.CAN:
			node.rotate_y(delta * 18.0)
		if float(e["left"]) <= 0.0:
			node.queue_free()
			_active.erase(e)


func _move_can(e: Dictionary, delta: float, it: ItemSettings) -> void:
	var pos: Vector2 = e["pos"] + e["vel"] * delta
	var c := ArenaGeometry.resolve_circle(pos, it.can_radius, INF, Balance.field)
	pos = c.position
	var vel: Vector2 = e["vel"]
	for n: Vector2 in c.normals:
		if vel.dot(n) < 0.0:
			vel = vel.bounce(n)
			e["bounces"] = int(e["bounces"]) + 1
	e["pos"] = pos
	e["vel"] = vel
	if int(e["bounces"]) > it.can_max_bounces:
		e["left"] = 0.0
		return
	for p: Player in _rivals_of(e["team"]):
		if not p.is_down() and not p.is_dodging() and p.ground_position().distance_to(pos) <= it.can_radius + Balance.player_base.body_radius:
			_trip(p)
			e["left"] = 0.0
			return


## Se tropieza: al piso y pierde la pelota (no da objeto: eso es solo con las barridas).
func _trip(p: Player) -> void:
	if p.is_invulnerable():
		return
	p.knock_down()
	p.set_down_time(Balance.items.trip_time)
	if field_play.controller == p:
		field_play.controller = null
	Events.player_tackled.emit(p.global_position + Vector3.UP * 0.5)


func _rivals_of(team: int) -> Array[Player]:
	var out: Array[Player] = []
	for p: Player in field_play.players:
		if p.team != team:
			out.append(p)
	return out


func _clamp_in_field(pos: Vector2) -> Vector2:
	var f: FieldSettings = Balance.field
	return Vector2(clampf(pos.x, -f.length * 0.5 + 1.0, f.length * 0.5 - 1.0), clampf(pos.y, -f.width * 0.5 + 1.0, f.width * 0.5 - 1.0))


func _add(effect: Dictionary, node: Node3D) -> void:
	add_child(node)
	effect["node"] = node
	node.position = Vector3(effect["pos"].x, node.position.y, effect["pos"].y)
	_active.append(effect)


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


## Nube de esporas: una cúpula verdosa transparente.
func _make_cloud() -> Node3D:
	var r: float = Balance.items.spores_radius
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _mat(Color(0.55, 0.85, 0.35, 0.35))
	node.position.y = 0.2
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Trampa de chatarra: unos fierritos grises.
func _make_scrap() -> Node3D:
	var root := Node3D.new()
	var mat := _mat(Color(0.45, 0.42, 0.4))
	for i in 5:
		var box := BoxMesh.new()
		box.size = Vector3(0.3, 0.12, 0.18)
		var piece := MeshInstance3D.new()
		piece.mesh = box
		piece.material_override = mat
		piece.position = Vector3(_rng.randf_range(-0.4, 0.4), 0.06, _rng.randf_range(-0.4, 0.4))
		piece.rotation.y = _rng.randf_range(0.0, TAU)
		root.add_child(piece)
	return root


## Lata: un cilindrito plateado.
func _make_can() -> Node3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = Balance.items.can_radius
	mesh.bottom_radius = Balance.items.can_radius
	mesh.height = 0.5
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _mat(Color(0.8, 0.82, 0.88))
	node.position.y = 0.3
	node.rotation.z = PI * 0.5
	return node
