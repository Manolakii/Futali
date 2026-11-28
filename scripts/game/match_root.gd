extends Node3D
## Escena de prueba: una cancha, una pelota y de 1 a 4 cápsulas.
## R: pelota al medio. F2: prender/apagar las cápsulas quietas.

@onready var _ball: Ball = $Ball
@onready var _field_play: FieldPlay = $FieldPlay
@onready var _debug_panel: DebugPanel = $DebugPanel


func _ready() -> void:
	_debug_panel.add_action_button("Cápsulas quietas (F2)", _field_play.toggle_dummies)
	_debug_panel.add_action_button("Pelota al medio (R)", _ball.reset_to_center)
	_debug_panel.add_action_button("Rearmar jugadores", _field_play.spawn_players)


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_R:
			_ball.reset_to_center()
		KEY_F2:
			_field_play.toggle_dummies()
