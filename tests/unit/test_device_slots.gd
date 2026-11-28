extends GutTest
## Tests de qué dispositivo maneja cada jugador.


func _joys(ids: Array) -> Array[int]:
	var out: Array[int] = []
	out.assign(ids)
	return out


func test_no_joysticks_keyboard_is_p1() -> void:
	var slots := DeviceSlots.build(_joys([]), 4)
	assert_eq(slots.size(), 1)
	assert_true(slots[0].use_keyboard)


func test_joysticks_first_then_keyboard() -> void:
	var slots := DeviceSlots.build(_joys([1, 0]), 4)
	assert_eq(slots.size(), 3)
	assert_eq(slots[0].joy_device, 0, "P1 es el primer joystick")
	assert_eq(slots[1].joy_device, 1)
	assert_true(slots[2].use_keyboard)


func test_four_joysticks_no_keyboard() -> void:
	var slots := DeviceSlots.build(_joys([0, 1, 2, 3]), 4)
	assert_eq(slots.size(), 4)
	for slot: DeviceSlots.Slot in slots:
		assert_false(slot.use_keyboard)


func test_never_more_than_max() -> void:
	assert_eq(DeviceSlots.build(_joys([0, 1, 2, 3, 4, 5]), 4).size(), 4)
