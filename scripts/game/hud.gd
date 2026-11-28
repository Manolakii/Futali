class_name Hud
extends CanvasLayer
## HUD de prueba: barras de stamina y carga arriba del jugador, cartel de gol,
## ayuda de controles y datos rápidos.

@export var player: Player
@export var ball: Ball
@export var camera: Camera3D

const GOAL_LINES: Array[String] = [
	"¡GOOOOL!\n(contra nadie, pero gol al fin)",
	"¡ADENTRO!\nLa pelota vuelve al medio, vos quedate ahí.",
	"¡GOLAZO!\nEl arquero todavía no existe, pero igual.",
]

var _goal_label: Label
var _goal_left: float = 0.0
var _info: Label
var _stamina_bar: ProgressBar
var _charge_bar: ProgressBar


func _ready() -> void:
	_build()
	Events.goal_scored.connect(_on_goal_scored)


func _process(delta: float) -> void:
	if _goal_left > 0.0:
		_goal_left -= delta
		_goal_label.visible = _goal_left > 0.0

	if player == null or camera == null:
		return
	var head: Vector3 = player.global_position + Vector3.UP * (Balance.player_base.body_height + 0.5)
	var screen: Vector2 = camera.unproject_position(head)
	_stamina_bar.position = screen + Vector2(-40.0, -10.0)
	_stamina_bar.value = player.stamina_ratio() * 100.0
	_stamina_bar.visible = player.stamina_ratio() < 0.999
	_charge_bar.position = screen + Vector2(-40.0, -26.0)
	_charge_bar.visible = player.is_charging()
	_charge_bar.value = player.charge_ratio() * 100.0
	_charge_bar.modulate = Color(1.0, 0.3, 0.3) if player.is_overcharged() else Color.WHITE

	if ball != null:
		_info.text = "FPS: %d   ·   Pelota: %.1f m/s, altura %.2f m" % [
			Engine.get_frames_per_second(), ball.speed(), ball.state.height]


func _on_goal_scored(_side: int) -> void:
	_goal_label.text = GOAL_LINES[randi() % GOAL_LINES.size()]
	_goal_label.visible = true
	_goal_left = Balance.field.goal_reset_delay


func _build() -> void:
	_goal_label = Label.new()
	_goal_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_goal_label.position.y = 80.0
	_goal_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_goal_label.add_theme_font_size_override("font_size", 56)
	_goal_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_goal_label.add_theme_constant_override("outline_size", 12)
	_goal_label.visible = false
	add_child(_goal_label)

	_info = Label.new()
	_info.position = Vector2(16.0, 12.0)
	_info.add_theme_font_size_override("font_size", 18)
	add_child(_info)

	var help := Label.new()
	help.add_theme_font_size_override("font_size", 16)
	help.add_theme_color_override("font_outline_color", Color.BLACK)
	help.add_theme_constant_override("outline_size", 6)
	help.text = "\n".join([
		"Moverse: WASD / stick izq.   Sprint: Shift / RT",
		"Pase: J / A   ·   Tiro: Espacio / X (mantené para cargar)   ·   Colocado: I + Espacio / R1 + X   ·   Globo: K / Y",
		"F1 / Back: panel de números   ·   R: pelota al medio",
	])
	add_child(help)
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)

	_stamina_bar = _make_bar(Color(0.3, 0.9, 0.4))
	_charge_bar = _make_bar(Color(1.0, 0.8, 0.2))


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
