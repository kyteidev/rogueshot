extends CheckButton

@export var setting_key: String

var om := OptionsManager


func _ready() -> void:
	toggled.connect(
		func(_enabled: bool) -> void:
			StateManager.settings_applied = false,
	)
	om.options_applied.connect(
		func() -> void:
			om.set_option(setting_key, button_pressed),
	)
