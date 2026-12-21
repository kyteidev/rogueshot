extends CanvasLayer

var om := OptionsManager
@onready var crt: ColorRect = $CRT


func _ready() -> void:
	visible = om.get_option("crt_filter")
	crt.material.set("shader_parameter/discolor", om.get_option("crt_discoloration"))

	# maybe disable crt filter completely to maybe save some performance?
	om.option_changed.connect(
		func(option: String) -> void:
			if option == "crt_filter":
				visible = om.get_option("crt_filter")
			elif option == "crt_discoliration":
				crt.material.set("shader_parameter/discolor", om.get_option("crt_discoloration")),
	)
