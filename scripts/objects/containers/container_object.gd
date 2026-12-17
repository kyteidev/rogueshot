class_name ContainerObject
extends WorldObject

@export var container_data: ContainerData


func open_container() -> void:
	var inventory: Inventory = get_tree().get_first_node_in_group("unique_inventory")
	inventory.showing_container = true
	inventory.update_container_label(container_data.name)
	inventory.render_slots(
		container_data.total_slots,
		container_data.columns,
		inventory.container_slots,
	)
	inventory.toggle_inventory(false)
