extends Node3D
## Escena de prueba de la Fase 1: una cancha, una pelota y una cápsula.

@onready var _ball: Ball = $Ball


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.physical_keycode == KEY_R:
			_ball.reset_to_center()
