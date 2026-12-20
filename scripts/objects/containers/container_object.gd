class_name ContainerObject
extends WorldObject

@export var container_data: ContainerData
var grid: ItemGrid

var im := ItemManager


func _ready() -> void:
	super()

	_create_grid()
	# place starting items
	for slot: Vector2i in container_data.starting_items.keys():
		var item: ItemData = container_data.starting_items.get(slot)
		item = item.duplicate(true)
		if not grid.place_item(item, slot):
			slot = grid.find_free_slot(item)
			if slot != Vector2i(-1, -1):
				grid.place_item(item, slot)


func open_container() -> void:
	var inventory: Inventory = get_tree().get_first_node_in_group("unique_inventory")
	inventory.open_container(container_data, grid)


func _create_grid() -> void:
	grid = ItemGrid.new(container_data.columns, container_data.rows)
	for slot: Vector2i in container_data.items:
		var item: ItemData = container_data.items[slot].duplicate(true)
		grid.place_item(item, slot)
