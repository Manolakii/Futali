class_name Lobby
extends Control
## "Apretá un botón para unirte": cada uno se une con su joystick (o el teclado,
## uno solo), elige equipo (izquierda / derecha) y personaje (arriba / abajo), y
## marca "listo". Cuando todos están listos se elige la duración y se arranca.
## Los eventos se leen por dispositivo (InputEvent.device).

signal start_requested

const MATCH_SCENE := "res://scenes/match.tscn"
## Para las pruebas: si es false, no cambia de escena al arrancar.
var change_scene_on_start: bool = true

## Estado del stick por joystick, para mover de a un paso: device → Vector2i.
var _stick_dir: Dictionary[int, Vector2i] = {}
var _cards: Array[PanelContainer] = []
var _card_labels: Array[Label] = []
var _footer: Label


func _ready() -> void:
	PlayerManager.roster_active = false
	_build()
	_refresh()


func _input(event: InputEvent) -> void:
	var device: int = _device_of(event)
	if device == -2:
		return
	var lobby: LobbyLogic = PlayerManager.lobby
	var entry := lobby.find(device)

	# Moverse de a un paso: stick, cruz o flechas / WASD.
	var dir: Vector2i = _direction_of(event, device)
	if dir != Vector2i.ZERO and entry != null:
		if not entry.ready:
			if dir.x != 0:
				lobby.set_team(device, 0 if dir.x < 0 else 1)
			if dir.y != 0:
				lobby.cycle_character(device, dir.y)
		elif lobby.can_start() and dir.x != 0:
			PlayerManager.cycle_option(dir.x)
		_refresh()
		return

	if _is_toggle_ai(event) and entry != null:
		PlayerManager.fill_with_ai = not PlayerManager.fill_with_ai
		_refresh()
		return

	if _is_confirm(event):
		if entry == null:
			lobby.join(device)
		elif not entry.ready:
			lobby.set_ready(device, true)
		elif lobby.can_start():
			_start()
			return
		_refresh()
	elif _is_back(event) and entry != null:
		if entry.ready:
			lobby.set_ready(device, false)
		else:
			lobby.leave(device)
		_refresh()


func _start() -> void:
	PlayerManager.roster_active = true
	start_requested.emit()
	if change_scene_on_start:
		get_tree().change_scene_to_file.call_deferred(MATCH_SCENE)


# --- Lectura por dispositivo ---

## Número de dispositivo: LobbyLogic.KEYBOARD para el teclado, el del joystick, o -2 si no interesa.
func _device_of(event: InputEvent) -> int:
	if event is InputEventKey:
		var k := event as InputEventKey
		return LobbyLogic.KEYBOARD if k.pressed and not k.echo else -2
	if event is InputEventJoypadButton:
		return event.device if (event as InputEventJoypadButton).pressed else -2
	if event is InputEventJoypadMotion:
		return event.device
	return -2


func _direction_of(event: InputEvent, device: int) -> Vector2i:
	if event is InputEventKey:
		match (event as InputEventKey).physical_keycode:
			KEY_A, KEY_LEFT: return Vector2i(-1, 0)
			KEY_D, KEY_RIGHT: return Vector2i(1, 0)
			KEY_W, KEY_UP: return Vector2i(0, -1)
			KEY_S, KEY_DOWN: return Vector2i(0, 1)
	if event is InputEventJoypadButton:
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_DPAD_LEFT: return Vector2i(-1, 0)
			JOY_BUTTON_DPAD_RIGHT: return Vector2i(1, 0)
			JOY_BUTTON_DPAD_UP: return Vector2i(0, -1)
			JOY_BUTTON_DPAD_DOWN: return Vector2i(0, 1)
	if event is InputEventJoypadMotion:
		var m := event as InputEventJoypadMotion
		if m.axis != JOY_AXIS_LEFT_X and m.axis != JOY_AXIS_LEFT_Y:
			return Vector2i.ZERO
		var prev: Vector2i = _stick_dir.get(device, Vector2i.ZERO)
		var now: Vector2i = prev
		var value: int = 0
		if m.axis_value > 0.6:
			value = 1
		elif m.axis_value < -0.6:
			value = -1
		elif absf(m.axis_value) > 0.3:
			return Vector2i.ZERO # Zona muerta con memoria: no repite.
		if m.axis == JOY_AXIS_LEFT_X:
			now.x = value
		else:
			now.y = value
		_stick_dir[device] = now
		var fresh := Vector2i(now.x if now.x != prev.x else 0, now.y if now.y != prev.y else 0)
		return fresh
	return Vector2i.ZERO


func _is_confirm(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		var b: JoyButton = (event as InputEventJoypadButton).button_index
		return b == JOY_BUTTON_A or b == JOY_BUTTON_START
	if event is InputEventKey:
		return (event as InputEventKey).physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_J]
	return false


## Y / K: prender o apagar la IA en los lugares vacíos.
func _is_toggle_ai(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		return (event as InputEventJoypadButton).button_index == JOY_BUTTON_Y
	if event is InputEventKey:
		return (event as InputEventKey).physical_keycode == KEY_K
	return false


func _is_back(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		return (event as InputEventJoypadButton).button_index == JOY_BUTTON_B
	if event is InputEventKey:
		return (event as InputEventKey).physical_keycode in [KEY_BACKSPACE, KEY_ESCAPE, KEY_L]
	return false


# --- Dibujo ---

func _refresh() -> void:
	var lobby: LobbyLogic = PlayerManager.lobby
	for i in LobbyLogic.MAX_PLAYERS:
		var e: LobbyLogic.Entry = null
		for candidate: LobbyLogic.Entry in lobby.entries:
			if candidate.player_index == i:
				e = candidate
		var label: Label = _card_labels[i]
		var style := _cards[i].get_theme_stylebox("panel") as StyleBoxFlat
		if e == null:
			label.text = "P%d\n\n\nApretá A\n(o Espacio)\npara unirte" % (i + 1)
			label.modulate = Color(1.0, 1.0, 1.0, 0.45)
			style.border_color = Color(0.3, 0.3, 0.35)
			style.bg_color = Color(0.08, 0.09, 0.13)
			continue
		var device: String = "Teclado" if e.device == LobbyLogic.KEYBOARD else "Joystick %d" % (e.device + 1)
		var team_name: String = PlayerManager.TEAM_NAMES[e.team]
		var team_line: String = ("◀  %s" % team_name) if e.team == 1 else ("%s  ▶" % team_name)
		var status: String = "¡LISTO!\n(B para cambiar)" if e.ready else "A: listo · B: salir"
		label.text = "P%d · %s\n\n%s\n\n▲\n%s\n▼\n\n%s" % [
			i + 1, device, team_line, PlayerManager.character_name(e.character), status]
		label.modulate = Color.WHITE
		style.border_color = PlayerManager.color_for(i)
		style.bg_color = PlayerManager.team_color(e.team).darkened(0.65)

	var ai_line: String = "\nY (o K): IA en los lugares vacíos: %s" % ("SÍ" if PlayerManager.fill_with_ai else "NO")
	if lobby.entries.is_empty():
		_footer.text = "Cada uno se une con su joystick. Teclado: uno solo, sin mouse."
	elif lobby.can_start():
		_footer.text = "¡Todos listos!\n◀  %s  ▶\nA para arrancar%s" % [PlayerManager.current_option()["label"], ai_line]
	else:
		_footer.text = "Izquierda / derecha: equipo   ·   Arriba / abajo: personaje   ·   A: listo%s" % ai_line


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.12)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 48)
	root.add_theme_constant_override("separation", 28)
	add_child(root)

	var title := Label.new()
	title.text = "FULBITO TALINORTIA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	root.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "(nombre provisorio, como la paciencia de Champaka)"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 20)
	subtitle.modulate = Color(1.0, 1.0, 1.0, 0.6)
	root.add_child(subtitle)

	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 24)
	root.add_child(row)
	for i in LobbyLogic.MAX_PLAYERS:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(14)
		style.set_border_width_all(4)
		style.content_margin_top = 24.0
		style.content_margin_bottom = 24.0
		card.add_theme_stylebox_override("panel", style)
		var label := Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 26)
		card.add_child(label)
		row.add_child(card)
		_cards.append(card)
		_card_labels.append(label)

	_footer = Label.new()
	_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer.add_theme_font_size_override("font_size", 28)
	root.add_child(_footer)
