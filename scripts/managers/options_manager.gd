extends Node

signal option_changed(option: String)
# for telling options buttons and stuff to apply settings and write to save file
# not for detecting when options have changed
@warning_ignore("unused_signal")
signal options_applied

enum Category {
	GAMEPLAY,
	VIDEO,
	AUDIO,
	CONTROLS,
}

var options: Array


func _ready() -> void:
	# default options
	# layer 0: tab type as index
	# 		-> 0: gameplay, 1: video, 2: audio, 3: controls
	# layer 1: options
	options = [
		{ "camera_shake": true, "particles": true, "inventory_animation": true },
		{ "crt_filter": true, "crt_discoloration": false },
		{ "master_volume": 100.0, "bgm": true, "sfx": true },
		# keybinds are managed independently in option_keybind_button.gd
		# this is for displaying the keybind in options menu
		{
			"player_left": "A",
			"player_right": "D",
			"player_jump": "W",
			"player_sprint": "Shift",
			"player_facing_lock": "Z",
			"player_interact": "F",
			"ui_inventory": "E",
			"ui_rotate_item": "R",
			"player_shoot": "LMB",
			"player_aim": "RMB",
			"weapon_reload": "R",
			"weapon_cycle": "Q",
			"weapon_primary": "1",
			"weapon_secondary": "2",
			"weapon_melee": "3",
			"weapon_grenade1": "4",
			"weapon_grenade2": "5",
		},
	]

	# load options from file
	# setting default values initializes all the fields
	SaveManager.load_settings()

	# set keybinds
	var keybinds: Dictionary = options[Category.CONTROLS]
	for control: String in keybinds.keys():
		InputMap.action_erase_events(control)

		var keybind: String = keybinds[control]
		var keycode: Variant
		match keybind:
			"LMB":
				var mouse_event := InputEventMouseButton.new()
				mouse_event.button_index = MOUSE_BUTTON_LEFT
				keycode = mouse_event
			"RMB":
				var mouse_event := InputEventMouseButton.new()
				mouse_event.button_index = MOUSE_BUTTON_RIGHT
				keycode = mouse_event
			"MMB":
				var mouse_event := InputEventMouseButton.new()
				mouse_event.button_index = MOUSE_BUTTON_MIDDLE
				keycode = mouse_event
			_:
				keycode = OS.find_keycode_from_string(keybind)

		if keycode is Key:
			var input_key := InputEventKey.new()
			input_key.physical_keycode = keycode

			InputMap.action_add_event(control, input_key)
		elif keycode is InputEventMouseButton:
			InputMap.action_add_event(control, keycode)


func get_option(option: String) -> Variant:
	var value: Variant = null
	for category: Dictionary in options:
		if category.has(option):
			value = category.get(option)
			break
	return value


func set_option(option: String, value: Variant) -> void:
	for category: Dictionary in options:
		if category.has(option):
			category[option] = value
			break
	option_changed.emit(option)
