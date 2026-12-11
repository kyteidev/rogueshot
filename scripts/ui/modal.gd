class_name Modal
extends Panel

@onready var modal_text: Label = %ModalText
@onready var ok_button: Button = %OkButton
@onready var cancel_button: Button = %CancelButton


func _ready() -> void:
	visible = false


func show_modal(
	text: String,
	ok_function: Callable,
	cancel_function := Callable(),
	ok_text := "OK",
	cancel_text := "Cancel",
) -> void:
	modal_text.text = text
	ok_button.text = ok_text
	cancel_button.text = cancel_text

	visible = true

	ok_button.pressed.connect(
		func() -> void:
			ok_function.call()
			visible = false,
		CONNECT_ONE_SHOT,
	)
	cancel_button.pressed.connect(
		func() -> void:
			if cancel_function.is_valid():
				cancel_function.call()
			visible = false,
		CONNECT_ONE_SHOT,
	)
