extends CanvasLayer

var om := OptionsManager


func _ready() -> void:
	visible = om.get_option("crt_filter")
	# maybe disable crt filter completely to maybe save some performance?
	om.option_changed.connect(
		func(option: String) -> void:
			if option == "crt_filter":
				visible = om.get_option("crt_filter"),
	)
