class_name DebugPanel
extends CanvasLayer
## Panel para cambiar los números del feel en vivo (F1 o Back en el joystick).
## Arma una fila por cada número de los .tres de data/. "Guardar" escribe los
## cambios en data/ (solo corriendo desde el editor).

const PANEL_WIDTH := 560.0

var _panel: PanelContainer
var _content: VBoxContainer
var _status: Label
var _extra_buttons: HBoxContainer


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_panel.offset_left = -PANEL_WIDTH
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.06, 0.09, 0.88)
	bg.content_margin_left = 12.0
	bg.content_margin_right = 12.0
	bg.content_margin_top = 10.0
	bg.content_margin_bottom = 10.0
	_panel.add_theme_stylebox_override("panel", bg)
	add_child(_panel)

	var root := VBoxContainer.new()
	_panel.add_child(root)

	var title := Label.new()
	title.text = "Panel de números (F1 / Back para cerrar)"
	title.add_theme_font_size_override("font_size", 20)
	root.add_child(title)

	var buttons := HBoxContainer.new()
	root.add_child(buttons)
	var save := Button.new()
	save.text = "Guardar en data/"
	save.pressed.connect(_on_save)
	buttons.add_child(save)
	var reload := Button.new()
	reload.text = "Descartar cambios"
	reload.pressed.connect(_on_reload)
	buttons.add_child(reload)
	_status = Label.new()
	buttons.add_child(_status)
	_extra_buttons = HBoxContainer.new()
	root.add_child(_extra_buttons)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_content)

	_rebuild()
	_panel.visible = false


## Suma un botón arriba del panel (para cosas de la escena de prueba).
func add_action_button(text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	_extra_buttons.add_child(button)


func _input(event: InputEvent) -> void:
	var toggle: bool = false
	if event is InputEventKey:
		var key := event as InputEventKey
		toggle = key.pressed and not key.echo and key.physical_keycode == KEY_F1
	elif event is InputEventJoypadButton:
		var joy := event as InputEventJoypadButton
		toggle = joy.pressed and joy.button_index == JOY_BUTTON_BACK
	if toggle:
		_panel.visible = not _panel.visible
		get_viewport().set_input_as_handled()


func _rebuild() -> void:
	for child in _content.get_children():
		child.queue_free()
	var sections: Array = [
		["PELOTA", Balance.ball],
		["JUGADOR", Balance.player_base],
		["FEEL Y CÁMARA", Balance.feel],
		["CANCHA", Balance.field],
		["PARTIDO", Balance.match_settings],
		["CHAMPAKA (arco izquierdo)", Balance.goalkeepers[0]],
		["PIPO (arco derecho)", Balance.goalkeepers[1]],
		["ARQUEROS (COMÚN)", Balance.goalkeeper_common],
		["IA DE CAMPO", Balance.ai],
		["OBJETOS", Balance.items],
		["RELATOR", Balance.commentary],
	]
	for c: CharacterStats in Balance.characters:
		sections.append(["PERSONAJE: " + c.display_name, c])
		if c.ability != null:
			sections.append(["HABILIDAD: " + c.ability.display_name, c.ability])
	for section: Array in sections:
		var res := section[1] as Resource
		if res == null:
			continue
		_add_header(section[0] as String, 18, Color(1.0, 0.85, 0.3))
		for prop: Dictionary in res.get_property_list():
			var usage: int = prop["usage"]
			if usage & PROPERTY_USAGE_GROUP:
				_add_header(prop["name"] as String, 15, Color(0.6, 0.8, 1.0))
			elif usage & PROPERTY_USAGE_SCRIPT_VARIABLE and (prop["type"] == TYPE_FLOAT or prop["type"] == TYPE_INT):
				_add_row(res, prop)
			elif usage & PROPERTY_USAGE_SCRIPT_VARIABLE and prop["type"] == TYPE_BOOL:
				_add_toggle(res, prop["name"] as String)


func _add_header(text: String, font_size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_content.add_child(label)


func _add_row(res: Resource, prop: Dictionary) -> void:
	var prop_name: String = prop["name"]
	var is_int: bool = prop["type"] == TYPE_INT
	var min_v: float = 0.0
	var max_v: float = 100.0
	var step: float = 1.0 if is_int else 0.01
	if prop["hint"] == PROPERTY_HINT_RANGE:
		var parts: PackedStringArray = (prop["hint_string"] as String).split(",")
		if parts.size() >= 2:
			min_v = parts[0].to_float()
			max_v = parts[1].to_float()
		if parts.size() >= 3:
			step = parts[2].to_float()

	var row := HBoxContainer.new()
	_content.add_child(row)
	var label := Label.new()
	label.text = prop_name.capitalize()
	label.custom_minimum_size.x = 230.0
	label.clip_text = true
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	row.add_child(slider)
	var spin := SpinBox.new()
	spin.min_value = min_v
	spin.max_value = max_v
	spin.step = step
	spin.allow_greater = true
	spin.allow_lesser = true
	spin.custom_minimum_size.x = 100.0
	row.add_child(spin)

	var value: float = float(res.get(prop_name))
	slider.set_value_no_signal(value)
	spin.set_value_no_signal(value)
	slider.value_changed.connect(func(v: float) -> void:
		spin.set_value_no_signal(v)
		_apply(res, prop_name, v, is_int))
	spin.value_changed.connect(func(v: float) -> void:
		slider.set_value_no_signal(v)
		_apply(res, prop_name, v, is_int))


func _add_toggle(res: Resource, prop_name: String) -> void:
	var check := CheckBox.new()
	check.text = prop_name.capitalize()
	check.focus_mode = Control.FOCUS_NONE
	check.set_pressed_no_signal(bool(res.get(prop_name)))
	check.toggled.connect(func(on: bool) -> void:
		res.set(prop_name, on)
		_status.text = "(sin guardar)"
		Events.balance_changed.emit(res))
	_content.add_child(check)


func _apply(res: Resource, prop_name: String, value: float, is_int: bool) -> void:
	if is_int:
		res.set(prop_name, roundi(value))
	else:
		res.set(prop_name, value)
	_status.text = "(sin guardar)"
	Events.balance_changed.emit(res)


func _on_save() -> void:
	_status.text = "Guardado ✔" if Balance.save_all() == OK else "No se pudo guardar"


func _on_reload() -> void:
	Balance.reload_all()
	Events.balance_changed.emit(null)
	_rebuild()
	_status.text = "Volvió a lo guardado"
