class_name InventoryItem
extends Panel

const DURABILITY_HIGH_COLOR = Color("#3cffae")
const DURABILITY_MEDIUM_COLOR = Color("#ffb49e")
const DURABILITY_LOW_COLOR = Color("#ff2e8a")

var im := ItemManager
var sm := StateManager
var data: ItemData

var mouse_offset: Vector2
var mouse_has_entered := false
var mouse_hovered := false
var mouse_dragging := false:
	set(value):
		if mouse_dragging == value:
			return

		mouse_dragging = value
		im.dragging_item = value

		var update := (func() -> void:
			im.dragged_item = self if value else null
		)
		update.call_deferred()

var saved_vars := false
var prev_grid: ItemGrid
var prev_slot: Vector2i
var prev_pos: Vector2
var prev_rotated := false

var prev_mag_attached := false
var prev_drag := false

var drop_target := false

var exists := true
var pos_set := true

var load_item: InventoryItem
var unload_item: ItemData

var item_count: int = 0

var orig_z_index: int

# maybe keep separate load and unload times for clarity
var loading_item := false
var unloading_item := false
var load_time := 0.0
var unload_time := 0.0

var ammo_sfx_running := false

var showing_tooltip := false

@onready var player_items: Control = get_tree().get_first_node_in_group("unique_inventory_items")
@onready var container_items: Control = get_tree().get_first_node_in_group("unique_container_items")
@onready var equipped_items: Control = get_tree().get_first_node_in_group("unique_equipped_items")

@onready var inventory: CanvasLayer = get_tree().get_first_node_in_group("unique_inventory")
@onready var tooltip: PanelContainer = inventory.get_node("./Tooltip")
@onready var slot_preview: ColorRect = inventory.get_node("./InventoryContainer/ItemSlotPreview")

@onready var icon: TextureRect = $Icon
@onready var bg: ColorRect = $Background
@onready var item_label: Label = $ItemName/Label
@onready var count_label: Label = $ItemCount/Label
@onready var container_label: Label = $ContainerCount/Label
@onready var tooltip_timer: Timer = $Timer

@onready var durability_bar_outline: TextureRect = %DurabilityBarOutline
@onready var durability_bar: TextureProgressBar = %DurabilityBar

@onready var load_timer: Timer = $LoadTimer
@onready var load_bar: TextureProgressBar = $LoadProgress
@onready var unload_timer: Timer = $UnloadTimer
@onready var overlay: ColorRect = $Overlay


func _ready() -> void:
	orig_z_index = z_index

	sm.weapon_info_panel_toggled.connect(
		func(on: bool) -> void:
			# for showinbg/hiding equipped weapon
			if data in im.equipped_items.values():
				visible = not on

			# for showing/hiding equipped attachments
			if (
				sm.weapon_info_shown
				and data in im.info_panel_shown_weapon.type_data.attachments.values()
			):
				visible = true
				_place_in_attachment_slot()
			elif im.grid_of(data) == null and data not in im.equipped_items.values():
				visible = false,
	)


func _process(_delta: float) -> void:
	if not sm.inventory_open:
		_hide_tooltip()
		return

	if not is_visible_in_tree() or overlay.visible:
		_hide_tooltip()
		tooltip_timer.stop()
		mouse_hovered = false
		prev_drag = false

		if im.hovered_item and im.hovered_item == self:
			im.hovered_item = null

		return

	# item is not in im.inventory_items when equipped
	if (
		im.grid_of(data) == null and sm.weapon_info_shown
		and data.type != ItemData.ItemType.ATTACHMENT
	):
		return

	# play sfx when starting drag
	if prev_drag != mouse_dragging:
		if mouse_dragging:
			AudioManager.play("inventory_item_drag", null, -10.0)
		else:
			AudioManager.play("inventory_item_release", null, -12.0)
	prev_drag = mouse_dragging

	# update count labels
	count_label.text = str(data.count) if data.max_stack > 1 else ""

	var container_text := ""
	if data.container:
		if (
			data.type == ItemData.ItemType.PRIMARY_WEAPON
			or data.type == ItemData.ItemType.SECONDARY_WEAPON
		):
			if (data.container_items.size() > 0):
				if data.container_items[0].container_items.size() == 0:
					container_text = "0"
				else:
					var ammo: int = data.container_items[0].container_items[0].count
					container_text = str(ammo)

					# also update ammo count
					data.type_data.total_ammo = ammo
		elif data.container_max_size > 1:
			var count: int = 0
			for item in data.container_items:
				count += item.count
			container_text = str(count)
	container_label.text = container_text

	# update durability bar if needed
	if data.has_durability:
		durability_bar_outline.visible = true
		durability_bar.value = data.durability

		if data.durability <= 25.0:
			durability_bar.tint_progress = DURABILITY_LOW_COLOR
		elif data.durability <= 50.0:
			durability_bar.tint_progress = DURABILITY_MEDIUM_COLOR
		else:
			durability_bar.tint_progress = DURABILITY_HIGH_COLOR
	else:
		durability_bar_outline.visible = false

	# item type specific logic
	_item_type_logic()

	# check if item rotation key pressed
	if (
		mouse_dragging and im.dragged_item == self
		and Input.is_action_just_pressed("ui_rotate_item")
	):
		_rotate()

	# check mouse hover
	var mouse_pos: Vector2 = get_global_mouse_position()
	if (
		mouse_pos.x >= global_position.x and mouse_pos.y >= global_position.y
		and mouse_pos.x <= global_position.x + size.x and mouse_pos.y <= global_position.y + size.y
	):
		mouse_hovered = true

		if not im.dragged_item or im.dragged_item == self:
			im.hovered_item = self
			if not im.context_menu_open:
				im.context_menu_item = self

		# tooltip timer stuff idk
		if (
			tooltip_timer.time_left == 0.0 and not mouse_dragging
			and not im.context_menu_open and not showing_tooltip
		):
			tooltip_timer.start()
	else:
		mouse_hovered = false

		if im.hovered_item and im.hovered_item.data == data:
			im.hovered_item = null

		tooltip_timer.stop()
		_hide_tooltip()

	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and mouse_dragging:
		pos_set = false
		global_position = get_global_mouse_position() - mouse_offset
	elif not pos_set:
		_release_item()
		pos_set = true

	if not im.context_menu_open:
		_update_hover_visual()

	# make inventory item appear on top when dragging
	z_index = orig_z_index
	if mouse_dragging:
		z_index += 1


func _input(event: InputEvent) -> void:
	if not sm.inventory_open or overlay.visible or not visible:
		return

	if mouse_hovered and not im.context_menu_open:
		# ignore if isn't left mouse button
		if event is InputEventMouseButton and event.button_index == 1:
			# item drag and drop handling
			if not im.dragged_item or im.dragged_item == self:
				if event.is_pressed():
					if not saved_vars:
						prev_grid = im.grid_of(data)
						# item manager's pos_to_slot version doesnt work because this might be located in container,
						# and the pos_to_slot function is only for inventory
						prev_slot = data.slot if prev_grid else Vector2i(-1, -1)
						prev_rotated = data.rotated
						saved_vars = true
					mouse_dragging = true
					mouse_offset = get_global_mouse_position() - global_position
					move_to_front()

					tooltip_timer.stop()
					_hide_tooltip()
				elif event.is_released():
					if not pos_set:
						_release_item()
						pos_set = true


func setup(item_data: ItemData) -> void:
	data = item_data
	custom_minimum_size = data.size * im.SLOT_SIZE
	size = custom_minimum_size
	icon.texture = data.icon
	icon.scale = Vector2.ONE * data.item_scale
	icon.pivot_offset_ratio = Vector2.ONE * 0.5
	item_label.text = data.name
	position = im.slot_to_pos(data.slot)
	_update_parent()
	snap_to_grid()

	# rotate icon if set to rotated during load
	_update_icon_rotation()

	load_timer.wait_time = data.container_load_time if data.container_load_time != 0.0 else 0.001
	unload_timer.wait_time = data.container_load_time if data.container_load_time != 0.0 else 0.001

	# for refreshing icon when equipping attachments
	if data.type_data is WeaponData:
		im.attachment_loaded.connect(_refresh_icon.unbind(1))
		im.attachment_unloaded.connect(_refresh_icon.unbind(1))
		_refresh_icon()

	if not data.default_weight_applied:
		data.default_weight_applied = true

		# update container weight if item comes with default items in container
		if data.container:
			data.container_weight += _calc_default_weight(data)

		# also include weapon attachment weights
		var weight := 0.0
		if data.type_data is WeaponData:
			for attachment: ItemData in data.type_data.attachments.values():
				weight += attachment.weight # can only have one per stack, no need to multiply by count
		data.container_weight += weight
		sm.update_inventory_weight()

	# render pre-equipped attachments if they exist
	if data.type_data is WeaponData:
		for attachment: ItemData in data.type_data.attachments.values():
			attachment.type_data.attached = true
			attachment.type_data.attached_to = data

			if im.find_item_node(attachment) == null:
				im.spawn_inventory_item(attachment)

	if data.type_data is AttachmentData and data.type_data.attached:
		equip_attachment(data.type_data.attached_to)
		visible = sm.weapon_info_shown

	# hide tooltip if inventory closed
	sm.inventory_toggled.connect(
		func(on: bool) -> void:
			if not on and showing_tooltip:
				_hide_tooltip(),
	)


func _calc_default_weight(item: ItemData) -> float:
	var total_weight := 0.0
	for child in item.container_items:
		if child.container and not child.default_weight_applied:
			child.default_weight_applied = true
			child.container_weight += _calc_default_weight(child)
		total_weight += child.weight * child.count + child.container_weight
	return total_weight


func equip_item() -> void:
	prev_grid = im.grid_of(data)
	prev_slot = data.slot if prev_grid else Vector2i(-1, -1)
	prev_rotated = data.rotated

	if data.rotated:
		_rotate()

	var old_slot: Variant = im.equipped_items.find_key(data)
	if old_slot != null:
		im.unequip_item(old_slot)
	im.remove_item(data, false)

	var correct_equipment_slot := ""
	var compatible_slot := ""
	if not im.hovered_equipment:
		var equipment_container: Control = get_tree().get_first_node_in_group(
			"unique_inventory_equipment"
		)
		for child in equipment_container.get_children():
			if data.type == equipment_container.SLOT_TYPES[child.name]:
				compatible_slot = child.name

				if not im.equipped_items.get(child.name):
					correct_equipment_slot = child.name
				elif data.type == ItemData.ItemType.GRENADE:
					# Grenade1 slot gets checked first above so no need to check it again
					if not im.equipped_items.get("Grenade2"):
						correct_equipment_slot = "Grenade2"
				break
	else:
		correct_equipment_slot = im.hovered_equipment

	# slot is taken
	if correct_equipment_slot == "":
		var occupant: ItemData = im.equipped_items[compatible_slot]
		if not _check_valid_swap(occupant):
			return

		im.unequip_item(compatible_slot)
		_swap_item(occupant)
		correct_equipment_slot = compatible_slot

	var equipment_slot_data: Dictionary = im.equipment_bounds[correct_equipment_slot]
	var equipment_slot_pos: Vector2 = equipment_slot_data["pos"]
	var equipment_slot_size: Vector2 = equipment_slot_data["size"]
	global_position.x = equipment_slot_pos.x + (equipment_slot_size.x - size.x) / 2
	global_position.y = equipment_slot_pos.y

	im.equip_item(correct_equipment_slot, data)
	_update_parent()

	prev_pos = global_position


func unequip_item() -> void:
	if im.find_free_slot(data, im.player_grid) == Vector2i(-1, -1):
		im.drop_item(data)
	elif im.add_item(data):
		im.remove_item(data)


# for equipping attachments in weapon info panel
func equip_attachment(to_weapon: ItemData = null) -> void:
	var weapon: ItemData = to_weapon if to_weapon else im.info_panel_shown_weapon
	var attachment_type: AttachmentData.AttachmentType = data.type_data.type
	var panel_weapon_shown: bool = sm.weapon_info_shown and im.info_panel_shown_weapon == weapon

	# when dropping back to same slot
	if weapon.type_data.attachments.get(attachment_type) == data:
		if panel_weapon_shown:
			_place_in_attachment_slot()
		return

	# when dragging attachment from another weapon
	var holder: ItemData = im.info_panel_shown_weapon
	if holder and holder != weapon and data in holder.type_data.attachments.values():
		unequip_attachment(holder)

	if data.rotated:
		_rotate()
	im.remove_item(data, false)

	visible = panel_weapon_shown
	if panel_weapon_shown:
		_place_in_attachment_slot()

	# equip attachment in state
	weapon.type_data.attachments[attachment_type] = data
	weapon.container_weight += data.weight
	sm.update_inventory_weight()

	im.attachment_loaded.emit(weapon)
	AudioManager.play("weapon_attachment_equip", null, -8.0)

	data.type_data.attached = true
	data.type_data.attached_to = weapon

	_update_parent()


func unequip_attachment(weapon: ItemData, attachment: ItemData = data) -> void:
	var attachments: Dictionary[AttachmentData.AttachmentType, ItemData] = weapon \
			.type_data \
			.attachments
	var slot: AttachmentData.AttachmentType = attachments.find_key(attachment)
	attachments.erase(slot)

	weapon.container_weight -= attachment.weight
	sm.update_inventory_weight()

	im.attachment_unloaded.emit(weapon)
	AudioManager.play("weapon_attachment_equip", null, -8.0)

	attachment.type_data.attached = false
	attachment.type_data.attached_to = null


func unload_items() -> void:
	if data.container_items.size() == 0 or unloading_item:
		return
	unloading_item = true

	unload_item = data.container_items[-1]
	# inventory weight is updated when unloaded item is added
	# no need to call the update function again
	data.container_weight -= (unload_item.weight * unload_item.count + unload_item.container_weight)

	if unload_timer.wait_time != 0.001:
		unload_time = data.container_load_time * unload_item.count
		load_bar.max_value = unload_time
		unload_timer.start(unload_time)
	else:
		_finish_unload()

	# show unload animation if its a magazine
	if _is_equipped_weapon() and unload_item.type == ItemData.ItemType.MAGAZINE:
		var weapon: Node2D = get_tree().get_first_node_in_group("unique_weapon")
		weapon.unload_mag_anim(false)


func split_stack() -> void:
	if data.count <= 1:
		return

	var new_item_data: ItemData = data.duplicate(true)
	@warning_ignore("integer_division")
	new_item_data.count = floori(new_item_data.count / 2)
	data.count -= new_item_data.count

	im.add_item(new_item_data, true, false, im.grid_of(data))
	sm.update_inventory_weight()


func snap_to_grid() -> void:
	var grid: ItemGrid = im.grid_of(data)
	if grid and grid.view != null:
		global_position = grid.slot_to_global(data.slot)


# cancels any e.g. mag loads
# this is here so that loads don't break when containers are closed
# originally they wouldnt break if loading in inventory, but they might if loading in container when its closed
func cancel_transfer(container: ItemGrid) -> void:
	var load_valid: bool = loading_item and load_item != null
	var involved: bool = (
		data in container.items or (load_valid and load_item.data in container.items)
	)
	if not involved:
		return

	if unloading_item:
		data.container_weight += (
			unload_item.weight * unload_item.count + unload_item.container_weight
		)
	if load_valid:
		load_item.overlay.visible = false

	loading_item = false
	unloading_item = false
	load_timer.stop()
	unload_timer.stop()
	load_bar.value = 0.0
	sm.update_inventory_weight()


func is_attached_to_shown_weapon() -> bool:
	var shown_weapon: ItemData = im.info_panel_shown_weapon
	return shown_weapon != null and data in shown_weapon.type_data.attachments.values()


func _rotate() -> void:
	data.rotated = not data.rotated

	custom_minimum_size = im.slot_to_pos(data.size)
	size = custom_minimum_size
	_update_icon_rotation()

	mouse_offset = size / 2


func _update_icon_rotation() -> void:
	if data.rotated:
		var image: Image = data.icon.get_image()
		image.rotate_90(CLOCKWISE)
		icon.texture = ImageTexture.create_from_image(image)
	else:
		icon.texture = data.icon


func _load_item(loaded_item: InventoryItem) -> void:
	var item_data: ItemData = loaded_item.data
	var present := false
	var overflow := false
	var added_count: int = loaded_item.data.count

	for item in data.container_items:
		if item.type == loaded_item.data.type:
			var count: int = 0
			for item2 in data.container_items:
				count += item2.count

			if count + added_count > data.container_max_size:
				added_count = data.container_max_size - count
				loaded_item.data.count -= added_count
				item.count += added_count
				overflow = true
			else:
				item.count += loaded_item.data.count
			present = true

	if not present:
		var count: int = 0
		for item2 in data.container_items:
			count += item2.count

		if count + item_data.count > data.container_max_size:
			item_data.count -= data.container_max_size
			item_data = loaded_item.data.duplicate(true)
			item_data.count = data.container_max_size
			added_count = item_data.count
			overflow = true
		data.container_items.append(item_data)

	if not overflow:
		im.remove_item(item_data)

	im.item_loaded.emit()

	# update weight
	data.container_weight += (item_data.weight * added_count + item_data.container_weight)
	sm.update_inventory_weight()

	if item_data.type == ItemData.ItemType.MAGAZINE:
		if not _is_equipped_weapon():
			# if weapon is equipped, then the load mag anim function will play the sound
			AudioManager.play("weapon_" + item_data.id.trim_suffix("_mag") + "_load", null, -9.0)

		data.type_data.mag_attached = true
		im.mag_loaded.emit(data)
		item_data.durability -= item_data.durability_rate


func _update_parent() -> void:
	var is_equipped: bool = data in im.equipped_items.values()
	var is_attached: bool = data.type_data is AttachmentData and data.type_data.attached

	var target_container: Control = player_items
	if is_equipped or is_attached:
		target_container = equipped_items
	elif im.container_grid != null and im.grid_of(data) == im.container_grid:
		target_container = container_items

	if get_parent() != target_container:
		reparent(target_container)


func _item_drag_to_self() -> void:
	# dragging item to container logic
	if (
		data.container and im.dragged_item.data.type == data.container_item_type
		and _check_compatibility() and not loading_item
	):
		# make sure theres enough space
		# TODO: maybe combine item count logic with the one in _is_valid_drop_target?
		# idk or maybe not since this is setting container_full...
		item_count = 0
		for item in data.container_items:
			item_count += item.count

		if item_count == data.container_max_size:
			return

		var loaded_item: InventoryItem = im.dragged_item

		if load_timer.wait_time != 0.001:
			var available_space: int = data.container_max_size - item_count

			load_time = data.container_load_time * min(loaded_item.data.count, available_space)
			load_bar.max_value = load_time
			load_timer.start(load_time)
			loading_item = true

			load_item = loaded_item
			loaded_item.overlay.visible = true
		else:
			_load_item(loaded_item)

	# for attaching attachments to weapon
	elif _can_load_attachment():
		im.dragged_item.equip_attachment(data)
		im.dragged_item.mouse_dragging = false
		im.dragged_item.saved_vars = false
		im.dragged_item.pos_set = true

	# stacking items logic
	elif _can_stack_with(im.dragged_item.data):
		_stack_items(im.dragged_item.data)


func _update_hover_visual() -> void:
	var hovered: bool = im.hovered_item and im.hovered_item.data == data

	if hovered or _is_valid_drop_target():
		bg.modulate = Color(1.5, 1.5, 1.5, 0.784)

		if im.dragged_item != self and not mouse_dragging:
			im.hovered_valid_container = data
			im.drag_target = self
	else:
		bg.modulate = Color(1.0, 1.0, 1.0)

		if im.drag_target == self:
			im.hovered_valid_container = null
			im.drag_target = null


# for checking compatibility when dragging to container item
func _check_compatibility() -> bool:
	var item_type: ItemData.ItemType = im.dragged_item.data.type
	var types := ItemData.ItemType

	match item_type:
		types.MAGAZINE:
			if im.dragged_item.data.type_data.compatible != data.type_data.weapon:
				return false
		types.AMMO:
			if im.dragged_item.data.type_data.type != data.type_data.caliber:
				return false
	return true


func _is_equipped_weapon() -> bool:
	return im.weapon_index != -1 and im.equipped_weapons[im.weapon_index] == data


func _can_accept_dragged_item() -> bool:
	if not mouse_hovered or im.dragged_item == null or im.dragged_item == self:
		return false

	var can_stack: bool = _can_stack_with(im.dragged_item.data)
	var is_valid_container: bool = (
		data.container and im.dragged_item.data.type == data.container_item_type
		and _check_compatibility() and not _is_container_full()
	)
	return can_stack or is_valid_container or _can_load_attachment()


func _is_valid_drop_target() -> bool:
	if _can_accept_dragged_item():
		return true

	if not mouse_hovered or im.dragged_item == null or im.dragged_item == self:
		return false

	# when dragging item to replace equipped item
	var equipped_hovered := false
	var equipment_slot: Variant = im.equipped_items.find_key(data)
	if (
		equipment_slot != null and im.dragged_item.data.type == data.type
		and im.hovered_equipment == equipment_slot
	):
		equipped_hovered = true

	return equipped_hovered


func _is_container_full() -> bool:
	var total: int = 0
	for item in data.container_items:
		total += item.count
	return total >= data.container_max_size # shouldnt be possible to overflow but just in case lol


func _can_load_attachment() -> bool:
	var item_type := ItemData.ItemType
	var dragged_data: ItemData = im.dragged_item.data
	var dragged_type: ItemData.ItemType = dragged_data.type

	var can_load_attachment := false
	var is_weapon: bool = (
		data.type == item_type.PRIMARY_WEAPON or data.type == item_type.SECONDARY_WEAPON
	)
	if is_weapon and dragged_type == item_type.ATTACHMENT:
		var attachments: Dictionary[AttachmentData.AttachmentType, ItemData] = data \
				.type_data \
				.attachments
		var compatible: bool = data.type_data.weapon in dragged_data.type_data.compatible
		var slot_empty: bool = not attachments.has(dragged_data.type_data.type)

		can_load_attachment = (compatible and slot_empty)
	return can_load_attachment


# when releasing item from drag
func _release_item() -> void:
	pos_set = true
	mouse_dragging = false
	saved_vars = false

	if (
		im.drag_target != null and im.drag_target != self
		and im.drag_target._can_accept_dragged_item()
	):
		im.drag_target._item_drag_to_self()
		_snap_back()
		return

	# snap to slot
	# converting to slot and back to pos coords automatically snaps to grid
	var center_position: Vector2 = global_position + Vector2.ONE * im.SLOT_SIZE / 2
	var grid: ItemGrid = im.grid_at(center_position)

	if sm.weapon_info_shown and grid == im.container_grid:
		grid = null
		if im.hovered_attachment_slot == -1:
			_snap_back()
			return

	# dragging item to invalid slot or unequipping from equipped items/attachments
	if grid:
		var slot: Vector2i = grid.global_to_slot(center_position)
		if not im.place_item(data, slot, grid):
			_snap_back()
			return

		global_position = grid.slot_to_global(slot)
		if data in im.equipped_items.values():
			im.unequip_item(im.equipped_items.find_key(data))
		if is_attached_to_shown_weapon():
			unequip_attachment(im.info_panel_shown_weapon)

		_update_parent()

	# dragging item to equipment slot
	elif im.hovered_equipment != "" and im.container_grid == null:
		var occupant: ItemData = im.equipped_items.get(im.hovered_equipment)

		# replacing item in equipment slot with dragged item
		if occupant != null and occupant != data:
			if not _check_valid_swap(occupant):
				return

			im.unequip_item(im.hovered_equipment)
			_swap_item(occupant)
		equip_item()

	# dragging item to attachment slot
	elif im.hovered_attachment_slot != -1:
		var weapon: ItemData = im.info_panel_shown_weapon
		var occupant: ItemData = weapon.type_data.attachments.get(im.hovered_attachment_slot)

		if occupant != null and occupant != data:
			if not _check_valid_swap(occupant):
				return

			unequip_attachment(weapon, occupant)
			_swap_item(occupant)

		equip_attachment(weapon)

	else:
		# if dragging e.g. mag to equipped weapon
		if im.hovered_valid_container != null and im.hovered_valid_container != data:
			_snap_back()
			return

		im.hovered_valid_container = null
		im.drag_target = null

		await get_tree().process_frame
		if exists:
			im.drop_item(data)

	im.item_released.emit(data)


# checks if the item swap can happen
func _check_valid_swap(item: ItemData) -> bool:
	var grid: ItemGrid = prev_grid if prev_grid else im.player_grid
	if prev_grid:
		im.remove_item(data, false)

	if im.can_place(item, prev_slot, grid) or im.find_free_slot(item, grid) != Vector2i(-1, -1):
		return true

	if prev_grid:
		if data.rotated != prev_rotated:
			_rotate()
		im.place_item(data, prev_slot, prev_grid)
	_snap_back()
	return false


func _swap_item(item: ItemData) -> void:
	var grid: ItemGrid = prev_grid if prev_grid else im.player_grid
	var slot: Vector2i = prev_slot
	if not im.can_place(item, slot, grid):
		slot = im.find_free_slot(item, grid)

	im.remove_item(item, true)
	im.place_item(item, slot, grid)
	im.spawn_inventory_item(item)


func _snap_back() -> void:
	if data in im.equipped_items.values() or is_attached_to_shown_weapon():
		global_position = prev_pos
	elif prev_grid:
		if data.rotated != prev_rotated:
			_rotate()
		global_position = prev_grid.slot_to_global(prev_slot)


func _place_in_attachment_slot() -> void:
	var slot_type: AttachmentData.AttachmentType = data.type_data.type
	var bounds: Dictionary = im.attachment_slot_bounds[slot_type]
	var slot_pos: Vector2 = bounds["pos"]
	var slot_size: Vector2 = bounds["size"]
	global_position = Vector2(slot_pos.x + (slot_size.x - size.x) / 2, slot_pos.y)
	prev_pos = global_position


# this is needed for stacking item to specific spot
# item manager add_items only checks for first spot
func _stack_items(item: ItemData) -> void:
	var new_count: int = data.count + item.count
	if new_count > data.max_stack:
		item.count = new_count - data.max_stack
		data.count = data.max_stack
	else:
		data.count = new_count
		im.remove_item(item)
	sm.update_inventory_weight()


func _can_stack_with(item: ItemData) -> bool:
	return data.id == item.id and item.max_stack > 1


func _on_tooltip_timer_timeout() -> void:
	if tooltip.visible or not mouse_hovered or mouse_dragging or im.context_menu_open:
		return

	var mouse_pos: Vector2 = get_global_mouse_position()
	tooltip.global_position = mouse_pos
	tooltip.move_to_front()
	tooltip.show_tooltip(data)
	showing_tooltip = true


func _item_type_logic() -> void:
	var types := ItemData.ItemType
	match data.type:
		types.PRIMARY_WEAPON, types.SECONDARY_WEAPON:
			var mag_attached: bool = data.container_items.size() > 0
			data.type_data.mag_attached = mag_attached
			if prev_mag_attached != mag_attached:
				prev_mag_attached = mag_attached
				_refresh_icon()
		types.MAGAZINE:
			# play load sounds when loading ammo
			if (
				(loading_item and load_item.data.type == types.AMMO)
				or (unloading_item and unload_item.type == types.AMMO)
			):
				_ammo_load_sfx()


func _finish_unload() -> void:
	unloading_item = false

	if unload_item.type == ItemData.ItemType.MAGAZINE:
		if not _is_equipped_weapon():
			AudioManager.play(
				"weapon_" + unload_item.id.trim_suffix("_mag") + "_unload",
				null,
				-9.0,
			)

	data.container_items.pop_back()
	im.add_item(unload_item, false, true, im.grid_of(data))

	if unload_item.type == ItemData.ItemType.MAGAZINE:
		unload_item.durability -= unload_item.durability_rate
		data.type_data.mag_attached = false
		im.mag_unloaded.emit(data)

	im.item_unloaded.emit(unload_item)

	await get_tree().process_frame # idk why this is here but its probably important


func _refresh_icon() -> void:
	icon.texture = WeaponComposer.get_texture(data, data.type_data.mag_attached)


func _hide_tooltip() -> void:
	if showing_tooltip:
		showing_tooltip = false
		tooltip.hide_tooltip()


func _ammo_load_sfx() -> void:
	if ammo_sfx_running or not (loading_item or unloading_item):
		return

	ammo_sfx_running = true
	_queue_ammo_load_sfx(0.5)


func _queue_ammo_load_sfx(delay_mult := 1.0) -> void:
	var count: int
	var total_time: float
	if loading_item:
		var available_space: int = data.container_max_size - item_count
		count = min(load_item.data.count, available_space)
		total_time = load_time
	else:
		count = unload_item.count
		total_time = unload_time

	var delay: float = max(total_time / max(count, 1), 0.02) * delay_mult
	get_tree().create_timer(delay, false).timeout.connect(_play_ammo_load_sfx, CONNECT_ONE_SHOT)


func _play_ammo_load_sfx() -> void:
	if not (loading_item or unloading_item):
		ammo_sfx_running = false
		return

	AudioManager.play("weapon_bullet_mag_load", null, -5.0)
	_queue_ammo_load_sfx()


func _on_load_timer_timeout() -> void:
	loading_item = false
	if load_item:
		_load_item(load_item)
		load_item.overlay.visible = false


func _on_unload_timer_timeout() -> void:
	_finish_unload()
