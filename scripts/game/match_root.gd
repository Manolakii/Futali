extends Node3D
## Escena del partido. Si se abre directo (F6, sin pasar por el lobby), es la
## escena de prueba: los jugadores se arman solos según los joysticks.
## R: pelota al medio. F2: los lugares vacíos son IA / cápsulas quietas / nada.

@onready var _ball: Ball = $Ball
@onready var _field_play: FieldPlay = $FieldPlay
@onready var _debug_panel: DebugPanel = $DebugPanel


func _ready() -> void:
	_debug_panel.add_action_button("Relleno: IA / quietas / nada (F2)", _field_play.cycle_fill_mode)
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
			if PlayerManager.practice_mode() != &"":
				_field_play.reset_for_practice()
			else:
				_ball.reset_to_center()
		KEY_F2:
			if not PlayerManager.roster_active:
				_field_play.cycle_fill_mode()
