extends Node

signal weapon_equipped
signal weapon_unequipped
@warning_ignore("unused_signal") # used in other places
signal item_loaded()
@warning_ignore("unused_signal") # used in other places
signal item_unloaded(item: ItemData)
@warning_ignore("unused_signal")
signal item_picked_up
@warning_ignore("unused_signal")
signal item_released(item: ItemData)
signal item_dropped

@warning_ignore("unused_signal")
signal mag_loaded(weapon: ItemData) # only used when dragging mag to weapon in inventory
@warning_ignore("unused_signal")
signal mag_unloaded(weapon: ItemData)
@warning_ignore("unused_signal")
signal attachment_loaded(weapon: ItemData)
@warning_ignore("unused_signal")
signal attachment_unloaded(weapon: ItemData)

const SLOT_SIZE = 24
const TOTAL_SLOTS = 44
const TOTAL_COLUMNS = 11
@warning_ignore("integer_division")
const TOTAL_ROWS = TOTAL_SLOTS / TOTAL_COLUMNS

const DROP_OFFSET = 10.0
const DROP_RAND_ROT = 0.6

const ITEM_SCENE = preload("res://scenes/objects/item.tscn")
const INVENTORY_ITEM_SCENE = preload("res://scenes/ui/inventory/inventory_item.tscn")

var player_grid := ItemGrid.new(TOTAL_COLUMNS, TOTAL_ROWS)
var container_grid: ItemGrid

var items_container: Control

# { Slot pos: ItemData }
var inventory: Dictionary[Vector2i, ItemData]:
	get():
		return player_grid.cells
# just an array of items in inventory
var inventory_items: Array[ItemData]:
	get():
		return player_grid.items

var equipped_items: Dictionary[String, ItemData] = { } # { "Equipment slot": ItemData }
var equipment_bounds: Dictionary[String, Dictionary] = { }

var equipped_weapons: Array[ItemData] = [null, null, null, null, null]
var weapon_index: int = -1

var hovered_item: InventoryItem
var dragged_item: InventoryItem
var context_menu_item: InventoryItem
var context_menu_open := false

var dragging_item := false
var hovered_equipment := ""
var hovered_attachment_slot: int = -1
var hovered_valid_container: ItemData

var hovered_inventory := false
var hovered_container := false

var container_size := Vector2.ZERO

var info_panel_shown_weapon: ItemData # theres probably a shorter name for this lol
var attachment_slot_bounds: Dictionary[AttachmentData.AttachmentType, Dictionary] = { }

var drag_target: InventoryItem

var sm := StateManager
var rng := Random.rng


# for placing items in inventory: when final position is known
func place_item(item: ItemData, slot: Vector2i, grid: ItemGrid = null) -> bool:
	if grid == null:
		grid = player_grid

	if not grid.can_place(item, slot):
		return false

	# clear item's old slots
	_clear_item(item)

	grid.place_item(item, slot)
	sm.update_inventory_weight()
	return true


# for placing items when final position has to be determined
func add_item(
	item: ItemData,
	duplicate_item := true,
	combine_items := true,
	grid: ItemGrid = null,
) -> bool:
	if grid == null:
		grid = player_grid

	# find a free slot
	var new_item: ItemData = item.duplicate(true) if duplicate_item else item

	if combine_items:
		for existing_item in grid.items:
			if new_item.id != existing_item.id or existing_item.count == existing_item.max_stack:
				continue

			var new_count: int = new_item.count + existing_item.count
			if new_count > existing_item.max_stack:
				new_item.count = new_count - existing_item.max_stack
				existing_item.count = existing_item.max_stack
			else:
				existing_item.count = new_count

				# inventory weight is updated by place_item below
				# this early return would not let that be reached so call update_inventory_weight() here
				sm.update_inventory_weight()
				return true

	var slot: Vector2i = grid.find_free_slot(new_item)
	if slot != Vector2i(-1, -1):
		place_item(new_item, slot, grid)
		spawn_inventory_item(new_item)
		return true

	drop_item(new_item)
	return false


func remove_item(item_data: ItemData, destroy_item := true) -> void:
	_clear_item(item_data)

	var item: InventoryItem = find_item_node(item_data)
	if item == null:
		return

	if destroy_item:
		item.exists = false
		item.queue_free()

	var equipped_slot: Variant = equipped_items.find_key(item_data)
	if equipped_slot:
		unequip_item(equipped_slot)

	if item.is_attached_to_shown_weapon():
		item.unequip_attachment(info_panel_shown_weapon)


func find_free_slot(item: ItemData, grid: ItemGrid = null) -> Vector2i:
	if grid == null:
		grid = player_grid
	return grid.find_free_slot(item)


func in_inventory_bounds(slot: Vector2i, size: Vector2i) -> bool:
	return player_grid.in_bounds(slot, size)


func in_container_bounds(slot: Vector2i, size: Vector2i) -> bool:
	return container_grid != null and container_grid.in_bounds(slot, size)


func can_place(item: ItemData, slot: Vector2i, grid: ItemGrid = null) -> bool:
	if grid == null:
		grid = player_grid
	return grid.can_place(item, slot)


## Spawns a world item node, does not touch inventory
func spawn_world_item(item_data: ItemData, position: Vector2) -> void:
	var inst := ITEM_SCENE.instantiate()
	get_tree().current_scene.add_child(inst)
	inst.global_position = position
	inst.global_rotation += rng.randf_range(-DROP_RAND_ROT, DROP_RAND_ROT)
	inst.setup(item_data)


## Spawns an inventory item node but does NOT touch internal state of items
func spawn_inventory_item(item_data: ItemData, container: Control = items_container) -> void:
	var item := INVENTORY_ITEM_SCENE.instantiate() as InventoryItem
	container.add_child(item)
	item.setup(item_data)


func drop_item(item_data: ItemData, from_player := true, pos := Vector2.ZERO) -> void:
	var spawn_pos: Vector2

	if from_player:
		remove_item(item_data)
		spawn_pos = get_tree() \
				.get_first_node_in_group("unique_player") \
				.global_position
		spawn_pos += Vector2(
			rng.randf_range(-DROP_OFFSET * 1.5, DROP_OFFSET * 1.5),
			rng.randf_range(-DROP_OFFSET / 2, -DROP_OFFSET),
		)
	else:
		spawn_pos = pos
	spawn_world_item(item_data, spawn_pos)
	item_dropped.emit()


func equip_item(equipment_slot: String, item: ItemData) -> bool:
	if equipment_slot in equipped_items:
		return false

	equipped_items[equipment_slot] = item

	match equipment_slot:
		"Primary":
			equipped_weapons[0] = item
		"Secondary":
			equipped_weapons[1] = item
		"Grenade1":
			equipped_weapons[3] = item
		"Grenade2":
			equipped_weapons[4] = item

	weapon_equipped.emit()
	return true


func unequip_item(equipment_slot: String) -> void:
	equipped_items.erase(equipment_slot)

	if equipment_slot == "Primary":
		equipped_weapons[0] = null
		weapon_unequipped.emit()
	elif equipment_slot == "Secondary":
		equipped_weapons[1] = null
		weapon_unequipped.emit()


func grid_of(item: ItemData) -> ItemGrid:
	if item in player_grid.items:
		return player_grid
	if container_grid and item in container_grid.items:
		return container_grid
	return null


func grid_at(pos: Vector2) -> ItemGrid:
	if player_grid.pos_is_in_grid(pos):
		return player_grid
	if container_grid and container_grid.pos_is_in_grid(pos):
		return container_grid
	return null


func find_item_node(item: ItemData) -> InventoryItem:
	for child in get_item_nodes():
		if child.data == item and not child.is_queued_for_deletion():
			return child
	return null


func get_item_nodes() -> Array[Node]:
	var nodes: Array[Node] = []
	var player_items: Control = get_tree().get_first_node_in_group("unique_inventory_items")
	var container_items: Control = get_tree().get_first_node_in_group("unique_container_items")
	var equipped_items_container: Control = get_tree().get_first_node_in_group(
		"unique_equipped_items"
	)
	nodes.append_array(player_items.get_children())
	nodes.append_array(container_items.get_children())
	nodes.append_array(equipped_items_container.get_children())

	return nodes


func pos_to_slot(pos: Vector2) -> Vector2:
	return floor(pos / SLOT_SIZE)


func slot_to_pos(slot: Vector2) -> Vector2:
	return slot * SLOT_SIZE


func get_container_weight() -> float:
	if container_grid == null:
		return 0.0

	var weight := 0.0
	for item in container_grid.items:
		weight += item.weight * item.count
	return weight


func reset_inventory() -> void:
	player_grid.clear()
	container_grid = null
	equipped_items = { }
	equipped_weapons = [null, null, null, null, null]

	hovered_item = null
	dragged_item = null
	context_menu_item = null
	context_menu_open = false
	dragging_item = false
	hovered_equipment = ""
	hovered_valid_container = null

	info_panel_shown_weapon = null
	hovered_attachment_slot = -1
	drag_target = null

	weapon_index = -1

	for child in get_item_nodes():
		child.queue_free()

	sm.set_input_lock("inventory", false)


func _clear_item(item: ItemData) -> void:
	player_grid.remove(item)
	if container_grid:
		container_grid.remove(item)
	sm.update_inventory_weight()
