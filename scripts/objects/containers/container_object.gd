class_name ContainerObject
extends WorldObject

@export var container_data: ContainerData
var grid: ItemGrid


func open_container() -> void:
	if grid == null:
		_create_grid()
	var inventory: Inventory = get_tree().get_first_node_in_group("unique_inventory")
	inventory.open_container(container_data, grid)


func _create_grid() -> void:
	grid = ItemGrid.new(container_data.columns, container_data.rows)
	for slot: Vector2i in container_data.items:
		var item: ItemData = container_data.items[slot].duplicate(true)
		grid.place_item(item, slot)
