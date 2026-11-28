class_name DeviceSlots
extends RefCounted
## Qué dispositivo maneja cada jugador. Función pura.
## Los joysticks van primero, en orden de conexión (P1, P2...). Si queda lugar,
## el teclado ocupa el siguiente. Como máximo un jugador con teclado.


class Slot:
	var use_keyboard: bool = false
	## -1 = sin joystick.
	var joy_device: int = -1


static func build(joy_ids: Array[int], max_players: int) -> Array[Slot]:
	var sorted_ids: Array[int] = joy_ids.duplicate()
	sorted_ids.sort()
	var slots: Array[Slot] = []
	for id: int in sorted_ids:
		if slots.size() >= max_players:
			break
		var slot := Slot.new()
		slot.joy_device = id
		slots.append(slot)
	if slots.size() < max_players:
		var kb := Slot.new()
		kb.use_keyboard = true
		slots.append(kb)
	return slots
