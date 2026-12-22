extends CanvasLayer

@export var reticle: Node2D
@export var inventory: CanvasLayer


func _ready() -> void:
	visible = false
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if not inventory.visible:
			get_viewport().set_input_as_handled()
			_toggle_pause()


func _toggle_pause() -> void:
	visible = not visible
	get_tree().paused = not get_tree().paused
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if get_tree().paused else Input.MOUSE_MODE_HIDDEN

	reticle.visible = not visible
	if reticle.position != get_viewport().get_mouse_position():
		get_viewport().warp_mouse(reticle.get_global_transform_with_canvas().get_origin())


func _on_resume_button_pressed() -> void:
	_toggle_pause()


func _on_menu_button_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menus/main_menu.tscn")
