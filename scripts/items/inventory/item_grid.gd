class_name ItemGrid
extends RefCounted

var columns: int
var rows: int
var cells: Dictionary[Vector2i, ItemData] = { }
var items: Array[ItemData] = []
var view: Control

var im := ItemManager


func _init(set_cols: int, set_rows: int) -> void:
	columns = set_cols
	rows = set_rows


func in_bounds(slot: Vector2i, size: Vector2i) -> bool:
	return slot.x >= 0 and slot.y >= 0 and slot.x + size.x <= columns and slot.y + size.y <= rows


func can_place(item: ItemData, slot: Vector2i) -> bool:
	if not in_bounds(slot, item.size):
		return false

	# check if every slot the item occupies is free
	for x in item.size.x:
		for y in item.size.y:
			var occupant: ItemData = cells.get(slot + Vector2i(x, y))
			if occupant != null and occupant != item:
				return false
	return true


# for placing items in inventory: when final position is known
func place_item(item: ItemData, slot: Vector2i) -> bool:
	if not can_place(item, slot):
		return false

	remove(item)

	# update item's slot data and replace slots with item
	item.slot = slot
	for x in item.size.x:
		for y in item.size.y:
			cells[Vector2i(x, y) + slot] = item

	items.append(item)
	return true


func remove(item: ItemData) -> void:
	for key: Vector2i in cells.keys():
		if cells[key] == item:
			cells.erase(key)
	items.erase(item)


func clear() -> void:
	cells.clear()
	items.clear()


func find_free_slot(item: ItemData) -> Vector2i:
	for x in columns:
		for y in rows:
			var possible_slot := Vector2i(x, y)
			if can_place(item, possible_slot):
				return possible_slot
	return Vector2i(-1, -1)


func global_to_slot(pos: Vector2) -> Vector2i:
	return floor((pos - view.global_position) / im.SLOT_SIZE)


func slot_to_global(slot: Vector2i) -> Vector2:
	return view.global_position + Vector2(slot) * im.SLOT_SIZE


func pos_is_in_grid(pos: Vector2) -> bool:
	if view == null or not view.visible:
		return false

	var area := Rect2(view.global_position, Vector2(columns, rows) * ItemManager.SLOT_SIZE)
	return area.has_point(pos)
