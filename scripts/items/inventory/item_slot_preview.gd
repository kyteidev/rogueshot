extends ColorRect

var im := ItemManager
var sm := StateManager


func _ready() -> void:
	visible = false


func _physics_process(_delta: float) -> void:
	visible = false
	size = Vector2.ZERO

	var dragged_item: InventoryItem = im.dragged_item
	if not im.dragging_item or not dragged_item:
		return

	var item_center_position: Vector2 = dragged_item.global_position + Vector2.ONE * im.SLOT_SIZE / 2
	var item_grid: ItemGrid = im.grid_at(item_center_position)
	if item_grid == null or (item_grid == im.container_grid and sm.weapon_info_shown):
		return

	var item_slot: Vector2 = item_grid.global_to_slot(item_center_position)
	if not item_grid.can_place(dragged_item.data, item_slot):
		return

	visible = true
	size = dragged_item.data.size * im.SLOT_SIZE
	global_position = item_grid.slot_to_global(item_slot)
