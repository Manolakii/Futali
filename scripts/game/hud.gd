class_name Hud
extends CanvasLayer
## HUD del partido: marcador y reloj arriba, cartel de gol, cartel de gol de oro,
## pantalla de resultado, barras de stamina y carga arriba de cada jugador,
## ayuda de controles y datos de debug.

@export var field_play: FieldPlay
@export var ball: Ball
@export var camera: Camera3D
@export var match_flow: MatchFlow
## El relator: sus frases van abajo, y mide qué tan bueno fue el gol para el grito.
@export var commentator: Commentator

const TEAM_NAMES: Array[String] = ["Equipo Champaka", "Equipo Pipo"]
const GOAL_SUBLINES: Array[String] = [
	"Que lo vea la hinchada alienígena.",
	"Eso se patea así, mirá y aprendé.",
	"El arquero todavía la está buscando.",
	"Golazo de barrio, de los que se cuentan.",
]
const OWN_GOAL_SUBLINES: Array[String] = [
	"Se la hizo solito, con amor.",
	"Un abrazo para el rival, ¿no?",
	"Fue sin querer queriendo.",
]
const SAVE_LINES: Array[String] = ["¡Atajada!", "¡Manos de hongo!", "¡No pasa nada!", "¡Paradón!"]

var _score_label: Label
var _clock_label: Label
var _center_label: Label
var _center_left: float = 0.0
## El grito de gol, gigante y con rebote.
var _shout_label: Label
var _shout_left: float = 0.0
## La frase del relator, abajo al medio.
var _relator_label: Label
var _relator_left: float = 0.0
var _hint_label: Label
var _save_label: Label
var _save_left: float = 0.0
var _result_panel: PanelContainer
var _result_label: Label
var _info: Label
var _fill_label: Label
var _pause_panel: PanelContainer
var _pause_label: Label
## Por jugador (id del nodo): [jugador, etiqueta, barra de stamina, barra de carga].
## Se guarda por id y no por jugador, porque al rearmar los jugadores los viejos se borran.
var _tags: Dictionary[int, Array] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	if match_flow != null:
		match_flow.pause_changed.connect(_on_pause_changed)
		match_flow.practice_changed.connect(func(label: String) -> void: _show_center(label + "\n(cruz arriba / abajo o F2 para cambiar)", 2.0))
	Events.score_changed.connect(_on_score_changed)
	Events.kickoff_expired.connect(func() -> void: _show_center("¡Dale que se va!\nYa pueden entrar a buscarla", 1.5))
	if commentator != null:
		commentator.spoke.connect(_on_commentator_spoke)
	Events.goal_celebration_started.connect(_on_goal_celebration_started)
	Events.goal_celebration_finished.connect(_on_goal_celebration_finished)
	Events.golden_goal_started.connect(_on_golden_goal_started)
	Events.match_started.connect(_on_match_started)
	Events.match_finished.connect(_on_match_finished)
	Events.keeper_saved.connect(_on_keeper_saved)
	Events.one_touch_kick.connect(_on_one_touch_kick)
	Events.aerial_strike.connect(_on_aerial_strike)
	Events.item_awarded.connect(_on_item_awarded)
	Events.item_used.connect(_on_item_used)
	Events.tackle_dodged.connect(_on_tackle_dodged)
	Events.keeper_blunder.connect(_on_keeper_blunder)
	Events.ability_used.connect(_on_ability_used)
	Events.player_wall_stunned.connect(_on_player_wall_stunned)


func _process(delta: float) -> void:
	if _center_left > 0.0:
		_center_left -= delta
		_center_label.visible = _center_left > 0.0
	if _shout_left > 0.0:
		_shout_left -= delta
		_shout_label.visible = _shout_left > 0.0
	if _relator_left > 0.0:
		_relator_left -= delta
		_relator_label.modulate.a = clampf(_relator_left / 0.4, 0.0, 1.0)
	if _save_left > 0.0:
		_save_left -= delta
		_save_label.visible = _save_left > 0.0
	_clock_label.text = "¡GOL DE ORO!" if MatchState.rules.golden_goal else MatchState.rules.clock_text()
	if MatchState.rules.golden_goal:
		_clock_label.modulate = Color(1.0, 0.85, 0.2)
	elif MatchState.rules.clock_held or not MatchState.is_playing():
		_clock_label.modulate = Color(0.6, 0.75, 1.0) # Reloj frenado: se ve celestito.
	elif _is_last_seconds():
		# Últimos segundos: el reloj late en rojo.
		var beat: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)
		_clock_label.modulate = Color(1.0, 0.25 + 0.35 * beat, 0.25 + 0.35 * beat)
	else:
		_clock_label.modulate = Color.WHITE

	if field_play == null or camera == null:
		return
	_sync_tags()
	if not PlayerManager.roster_active:
		_fill_label.text = "Lugares vacíos: %s (F2)" % field_play.fill_mode_name()
	for id: int in _tags:
		var parts: Array = _tags[id]
		var p := parts[0] as Player
		var label := parts[1] as Label
		var stamina_bar := parts[2] as ProgressBar
		var charge_bar := parts[3] as ProgressBar
		var head: Vector3 = p.global_position + Vector3.UP * (Balance.player_base.body_height + 0.5)
		var screen: Vector2 = camera.unproject_position(head)
		var base: String = label.get_meta("base", label.text)
		label.text = base + ("  [%s · LT/Q]" % ItemLogic.display_name(p.item) if p.item != &"" else "")
		if p.is_dizzy():
			label.text += "  ~mareado~"
		if p.is_stunned():
			label.text += "  *aturdido*"
		if p.is_fury():
			label.text += "  ¡FURIA!"
		# La habilidad: barrita celeste que se llena; llena = lista (LB / E).
		var ability_bar := parts[4] as ProgressBar
		ability_bar.visible = p.ability != null
		if p.ability != null:
			var ratio: float = p.ability.ready_ratio()
			ability_bar.value = ratio * 100.0
			ability_bar.position = screen + Vector2(-40.0, 2.0)
			var ready: bool = ratio >= 1.0
			ability_bar.size = Vector2(80.0, 6.0)
			ability_bar.modulate = Color(1.6, 1.6, 1.6) if ready and int(Time.get_ticks_msec() / 300) % 2 == 0 else Color.WHITE
			if ready:
				label.text += "  ★ LB"
		label.position = screen + Vector2(-label.size.x * 0.5, -48.0)
		stamina_bar.position = screen + Vector2(-40.0, -10.0)
		stamina_bar.value = p.stamina_ratio() * 100.0
		stamina_bar.visible = p.stamina_ratio() < 0.999
		charge_bar.position = screen + Vector2(-40.0, -24.0)
		charge_bar.visible = p.is_charging()
		charge_bar.value = p.charge_ratio() * 100.0
		charge_bar.modulate = Color(1.0, 0.3, 0.3) if p.is_overcharged() else Color.WHITE

	if ball != null:
		var holder: String = "nadie"
		if ball.is_held():
			holder = "el arquero"
		elif field_play.controller != null:
			holder = "P%d" % (field_play.controller.player_index + 1)
		_info.text = "FPS: %d   ·   Pelota: %.1f m/s, altura %.2f m   ·   La tiene: %s   ·   %s" % [
			Engine.get_frames_per_second(), ball.speed(), ball.state.height, holder, _keeper_stats_text()]


func _is_last_seconds() -> bool:
	var r: MatchRules = MatchState.rules
	if not MatchState.is_playing() or r.practice or r.goal_target > 0 or r.golden_goal:
		return false
	return r.time_left <= Balance.commentary.last_seconds


## El grito de gol: aparece gigante y rebota (más grande cuanto mejor el gol).
func _shout(text: String, color: Color, level: int, seconds: float) -> void:
	_shout_label.text = text
	_shout_label.add_theme_color_override("font_color", color)
	_shout_label.visible = true
	_shout_left = seconds
	_shout_label.pivot_offset = _shout_label.size * 0.5
	var big: float = 1.0 + 0.15 * float(level)
	_shout_label.scale = Vector2.ONE * (big * 1.8)
	_shout_label.rotation = 0.0
	var tween := create_tween()
	tween.tween_property(_shout_label, "scale", Vector2.ONE * big, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if level >= 2:
		# Golazo: además tiembla para los costados.
		tween.tween_property(_shout_label, "rotation", 0.06, 0.08)
		tween.tween_property(_shout_label, "rotation", -0.06, 0.08)
		tween.tween_property(_shout_label, "rotation", 0.0, 0.08)


func _on_commentator_spoke(text: String) -> void:
	_relator_label.text = "Relator:  «%s»" % text
	_relator_label.modulate.a = 1.0
	_relator_left = Balance.commentary.line_time


func _show_center(text: String, seconds: float) -> void:
	_center_label.text = text
	_center_label.visible = true
	_center_left = seconds


func _on_score_changed(score: Array[int]) -> void:
	_score_label.text = "%s  %d  —  %d  %s" % [TEAM_NAMES[0], score[0], score[1], TEAM_NAMES[1]]


func _on_match_started() -> void:
	_result_panel.visible = false
	_hint_label.visible = false
	_show_center("¡A jugar!\nSaca el %s" % TEAM_NAMES[MatchState.rules.kickoff_team], 1.5)


func _on_goal_celebration_started(team: int, scorer: Node) -> void:
	var who: String = ""
	var sub: String = GOAL_SUBLINES[randi() % GOAL_SUBLINES.size()]
	if scorer is Player:
		var p := scorer as Player
		if p.team == team:
			who = " de P%d" % (p.player_index + 1)
		else:
			who = " en contra de P%d" % (p.player_index + 1)
			sub = OWN_GOAL_SUBLINES[randi() % OWN_GOAL_SUBLINES.size()]
	var golden: String = "\n¡Y ES GOL DE ORO!" if MatchState.rules.golden_goal else ""
	var level: int = commentator.goal_hype() if commentator != null else 1
	if golden != "":
		level = maxi(level, 2)
	var seconds: float = Balance.match_settings.celebration_time + 0.2
	_shout(CommentaryLogic.goal_word(level), PlayerManager.TEAM_COLORS[team].lightened(0.3), level, seconds)
	# Abajo del grito: de quién fue y el chiste.
	_show_center("\n\nGol%s\n%s%s" % [who, sub, golden], seconds)
	_hint_label.visible = true


func _on_goal_celebration_finished(kickoff_team: int) -> void:
	_hint_label.visible = false
	_show_center("Saca el %s" % TEAM_NAMES[kickoff_team], 1.0)


func _on_golden_goal_started() -> void:
	_show_center("¡GOL DE ORO!\nEl que la mete, gana. Sin presión.", Balance.match_settings.golden_goal_banner_time)


func _on_match_finished(winner: int) -> void:
	_hint_label.visible = false
	_center_label.visible = false
	var score: Array[int] = MatchState.rules.score
	var title: String
	if winner < 0:
		title = "Empate %d a %d\nNadie quiere perder, eh." % [score[0], score[1]]
	else:
		var loser: int = 1 - winner
		title = "¡Ganó el %s!\n%d a %d. El %s pide revancha." % [TEAM_NAMES[winner], score[winner], score[loser], TEAM_NAMES[loser]]
	var back: String = "   ·   Menú: B (Backspace)" if PlayerManager.roster_active else ""
	_result_label.text = "%s\n\nRevancha: A / Start (Espacio / Enter)%s" % [title, back]
	_result_panel.visible = true


## Cartelito que sale de la pelota y sube: "¡DE PRIMERA!", "¡x2!".
func _on_one_touch_kick(links: int, pos: Vector3) -> void:
	_popup("¡DE PRIMERA!" if links == 1 else "¡DE PRIMERA x%d!" % links, pos, 30 + links * 6, Color(0.45, 0.92, 1.0), -60.0)


func _on_item_awarded(p: Node, item: StringName) -> void:
	var pl := p as Player
	_popup("¡%s para P%d!" % [ItemLogic.display_name(item), pl.player_index + 1], pl.global_position + Vector3.UP * 2.0, 26, Color(0.75, 1.0, 0.5), -70.0)


func _on_item_used(p: Node, item: StringName) -> void:
	var lines: Dictionary = {
		ItemLogic.SPORES: "¡Esporas! A marearse",
		ItemLogic.SCRAP: "¡Chatarra en el piso!",
		ItemLogic.CAN: "¡Latazo!",
	}
	_popup(lines.get(item, "¡Zas!"), (p as Player).global_position + Vector3.UP * 2.0, 26, Color(1.0, 0.8, 0.5), -70.0)


func _on_tackle_dodged(_dodger: Node, pos: Vector3) -> void:
	var lines: PackedStringArray = ["¡AMAGUE!", "¡OLÉ!", "¡Se comió el amague!", "¡Pasó de largo!"]
	_popup(lines[randi() % lines.size()], pos + Vector3.UP * 1.2, 34, Color(0.6, 1.0, 1.0), -80.0)


func _on_player_wall_stunned(_p: Node, pos: Vector3) -> void:
	var lines: PackedStringArray = ["¡CONTRA LA PARED!", "¡A la pared!", "¡Se comió el muro!", "¡Pegó en la publicidad!"]
	_popup(lines[randi() % lines.size()], pos + Vector3.UP * 1.2, 34, Color(1.0, 0.55, 0.4), -80.0)


func _on_aerial_strike(kind: StringName, pos: Vector3) -> void:
	var texts: Dictionary = {&"header": "¡CABEZAZO!", &"volley": "¡VOLEA!", &"chilena": "¡¡CHILENA!!"}
	var size: int = 48 if kind == &"chilena" else 36
	_popup(texts.get(kind, "¡ZAS!"), pos, size, Color(1.0, 0.95, 0.4), -110.0)


func _popup(text: String, pos: Vector3, font_size: int, color: Color, offset_y: float) -> void:
	if camera == null:
		return
	var label := _big_label(font_size)
	label.text = text
	label.add_theme_color_override("font_color", color)
	add_child(label)
	label.position = camera.unproject_position(pos) + Vector2(-120.0, offset_y)
	var tween := create_tween()
	tween.tween_property(label, "position:y", label.position.y - 60.0, 0.9)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.9).set_delay(0.4)
	tween.tween_callback(label.queue_free)


func _on_pause_changed(message: String) -> void:
	_pause_label.text = message
	_pause_panel.visible = message != ""


## Contador de debug: atajadas / tiros de cada arquero, y su cansancio.
func _keeper_stats_text() -> String:
	var parts: PackedStringArray = []
	for k: Goalkeeper in field_play.keepers:
		var pct: float = k.save_percent()
		var pct_text: String = "-" if pct < 0.0 else "%d %%" % roundi(pct)
		parts.append("%s: %d/%d atajadas (%s), cansancio %d" % [k.stats.display_name, k.saves, k.saves + k.goals_against, pct_text, roundi(k.fatigue)])
	return "   ".join(parts)


func _on_ability_used(p: Node, ability: StringName) -> void:
	var texts: Dictionary = {
		&"fury": "¡¡FURIAAA!!",
		&"mercenary_shot": "¡Tiro de mercenario!",
		&"shadow_step": "¡Paso de sombra!",
		&"wall_pass": "¡Stewie, vení!",
	}
	_popup(texts.get(ability, "¡Habilidad!"), (p as Player).global_position + Vector3.UP * 2.2, 32, Color(0.6, 0.85, 1.0), -95.0)


func _on_keeper_blunder(keeper: Node, pos: Vector3) -> void:
	var k := keeper as Goalkeeper
	var text: String = "¡MOCO! ¡Entre las piernas!" if k != null and k.stats.blunder_kind == &"legs" else "¡MOCO! ¡Se tropezó solo!"
	_popup(text, pos + Vector3.UP * 1.5, 38, Color(1.0, 0.5, 0.3), -90.0)


func _on_keeper_saved(outcome: int, _position: Vector3) -> void:
	_save_label.text = SAVE_LINES[randi() % SAVE_LINES.size()]
	if outcome == GoalkeeperLogic.Save.REBOUND:
		_save_label.text += " ¡Ojo el rebote!"
	elif outcome == GoalkeeperLogic.Save.CLEAR:
		_save_label.text = "¡PLOF! ¡Panzazo!"
	_save_label.visible = true
	_save_left = 1.0


## Crea o borra las etiquetas cuando cambian los jugadores.
func _sync_tags() -> void:
	var alive: Array[int] = []
	for p: Player in field_play.players:
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			alive.append(p.get_instance_id())
	for id: int in _tags.keys():
		if not alive.has(id):
			for i in range(1, (_tags[id] as Array).size()):
				(_tags[id][i] as Node).queue_free()
			_tags.erase(id)
	for p: Player in field_play.players:
		var id: int = p.get_instance_id()
		if _tags.has(id):
			continue
		var label := Label.new()
		var device: String = "quieta"
		if p.is_ai():
			device = "IA"
		elif not p.is_dummy:
			device = "teclado" if p.input.use_keyboard else "joystick %d" % (p.input.joy_device + 1)
		var who: String = device
		if PlayerManager.roster_active:
			who = PlayerManager.character_name(p.character) + (" (IA)" if p.is_ai() else "")
		label.text = "P%d · %s" % [p.player_index + 1, who]
		label.set_meta("base", label.text)
		label.add_theme_font_size_override("font_size", 15)
		label.add_theme_color_override("font_color", PlayerManager.AI_COLOR if p.is_ai() else PlayerManager.color_for(p.player_index))
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 5)
		add_child(label)
		_tags[id] = [p, label, _make_bar(Color(0.3, 0.9, 0.4)), _make_bar(Color(1.0, 0.8, 0.2)), _make_bar(Color(0.45, 0.75, 1.0))]

func _big_label(font_size: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", maxi(4, font_size / 5))
	return label


func _build() -> void:
	# Marcador y reloj, arriba al medio.
	var top := VBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 8)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(top)
	_score_label = _big_label(30)
	_score_label.text = "%s  0  —  0  %s" % [TEAM_NAMES[0], TEAM_NAMES[1]]
	top.add_child(_score_label)
	_clock_label = _big_label(34)
	top.add_child(_clock_label)

	_center_label = _big_label(54)
	_center_label.set_anchors_preset(Control.PRESET_CENTER)
	_center_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_center_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	_center_label.offset_top = -220.0
	_center_label.visible = false
	add_child(_center_label)

	_shout_label = _big_label(110)
	_shout_label.set_anchors_preset(Control.PRESET_CENTER)
	_shout_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_shout_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	_shout_label.offset_top = -260.0
	_shout_label.visible = false
	add_child(_shout_label)

	_relator_label = _big_label(24)
	_relator_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.7))
	_relator_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 0)
	_relator_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_relator_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_relator_label.offset_bottom = -150.0
	_relator_label.modulate.a = 0.0
	add_child(_relator_label)

	_hint_label = _big_label(20)
	_hint_label.text = "Apretá cualquier botón para seguir"
	_hint_label.set_anchors_preset(Control.PRESET_CENTER)
	_hint_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint_label.offset_top = 40.0
	_hint_label.visible = false
	add_child(_hint_label)

	_save_label = _big_label(34)
	_save_label.add_theme_color_override("font_color", Color(0.6, 0.95, 1.0))
	_save_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_save_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_save_label.offset_top = 110.0
	_save_label.visible = false
	add_child(_save_label)

	# Pantalla de resultado.
	_result_panel = PanelContainer.new()
	_result_panel.set_anchors_preset(Control.PRESET_CENTER)
	_result_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_result_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.04, 0.05, 0.1, 0.92)
	bg.set_corner_radius_all(12)
	bg.content_margin_left = 48.0
	bg.content_margin_right = 48.0
	bg.content_margin_top = 32.0
	bg.content_margin_bottom = 32.0
	_result_panel.add_theme_stylebox_override("panel", bg)
	_result_label = _big_label(40)
	_result_panel.add_child(_result_label)
	_result_panel.visible = false
	add_child(_result_panel)

	# Cartel de pausa (también avisa si se desconecta un joystick).
	_pause_panel = PanelContainer.new()
	_pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	_pause_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_pause_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var pbg := StyleBoxFlat.new()
	pbg.bg_color = Color(0.1, 0.04, 0.04, 0.92)
	pbg.set_corner_radius_all(12)
	pbg.content_margin_left = 40.0
	pbg.content_margin_right = 40.0
	pbg.content_margin_top = 28.0
	pbg.content_margin_bottom = 28.0
	_pause_panel.add_theme_stylebox_override("panel", pbg)
	_pause_label = _big_label(34)
	_pause_panel.add_child(_pause_label)
	_pause_panel.visible = false
	add_child(_pause_panel)

	_fill_label = Label.new()
	_fill_label.position = Vector2(16.0, 36.0)
	_fill_label.add_theme_font_size_override("font_size", 16)
	add_child(_fill_label)

	_info = Label.new()
	_info.position = Vector2(16.0, 12.0)
	_info.add_theme_font_size_override("font_size", 16)
	add_child(_info)

	var help := Label.new()
	help.add_theme_font_size_override("font_size", 16)
	help.add_theme_color_override("font_outline_color", Color.BLACK)
	help.add_theme_constant_override("outline_size", 6)
	help.text = "\n".join([
		"Moverse: WASD / stick izq.   Sprint: Shift / RT   ·   Sin pelota: barrida L / B, empujón J / A (contra la pared, aturde)",
		"Amague (esquiva barridas si lo hacés justo): U / stick derecho de golpe para un lado   ·   Habilidad del personaje: E / LB (barrita celeste)",
		"Pase: J / A   ·   Pase aéreo: L / B   ·   Tiro: Espacio / X (mantené para cargar)   ·   Colocado: I + Espacio / R1 + X   ·   Globo: K / Y",
		"Pelota en el aire + Espacio / X: cabezazo, volea o chilena (de espaldas al arco)",
		"Objeto (lo ganás si te voltean yendo abajo): LT / Q   ·   Start / Esc: pausa   ·   F1 / Back: panel de números   ·   R: pelota al medio   ·   F2: lugares vacíos (IA / quietas / nada)",
	])
	add_child(help)
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)


func _make_bar(color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.size = Vector2(80.0, 10.0)
	bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.0, 0.0, 0.0, 0.6)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	bar.visible = false
	add_child(bar)
	return bar
