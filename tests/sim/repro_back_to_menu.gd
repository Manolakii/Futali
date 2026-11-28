extends SceneTree
## Reproduce "volver al menú": arma un partido desde el lobby, pausa y vuelve.
## godot --headless -s res://tests/sim/repro_back_to_menu.gd


func _initialize() -> void:
	_run.call_deferred()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _press(device: int, button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventJoypadButton.new()
		ev.device = device
		ev.button_index = button
		ev.pressed = pressed
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await process_frame


func _key(key: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		ev.keycode = key
		ev.pressed = pressed
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await process_frame


func _run() -> void:
	change_scene_to_file("res://scenes/lobby.tscn")
	await _wait(5)
	for round in 3:
		print("--- vuelta %d: lobby" % round)
		await _key(KEY_SPACE)   # unirse (si ya está unido, marca listo)
		await _key(KEY_SPACE)   # listo
		await _key(KEY_SPACE)   # arrancar
		await _wait(120)
		print("escena: ", current_scene.name if current_scene else "ninguna")
		await _key(KEY_ESCAPE)  # pausa
		await _wait(10)
		print("pausado: ", paused)
		await _key(KEY_BACKSPACE)  # volver al menú
		await _wait(30)
		print("escena: ", current_scene.name if current_scene else "ninguna")
	print("FIN OK")
	quit()
