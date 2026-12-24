class_name Inventory
extends CanvasLayer

const SLOT_TEXTURE = preload("res://assets/sprites/ui/inventory/inventory_slot.png")
const SLOT_SIZE = 24.0

const SLIDE_DURATION = 0.2

@export var reticle: Node2D
@export var starting_items: Array[ItemData]

var sm := StateManager
var im := ItemManager
var om := OptionsManager

var showing_container := false:
	set(value):
		showing_container = value
		sm.showing_container = value

var slide_tween: Tween

var equipment_view_orig_pos: Vector2
var equipment_layout_orig_pos: Vector2
var equipment_container_orig_pos: Vector2

var weapon_info_orig_pos: Vector2
var equipped_items_orig_pos: Vector2

var container_view_orig_pos: Vector2
var inventory_view_orig_pos: Vector2

@onready var slots_container: GridContainer = %SlotsContainer
@onready var items_container: Control = %ItemsContainer
@onready var equipped_items_container: Control = %EquippedItemsContainer

@onready var equipment_view: VBoxContainer = %EquipmentView
@onready var equipment_layout: TextureRect = %EquipmentLayout
@onready var equipment_container: Control = %EquipmentContainer
@onready var equipment_label: Label = %EquipmentLabel

@onready var weapon_info: Control = %WeaponInfo

@onready var container_view: Control = %ContainerView
@onready var container_label: Label = %ContainerLabel
@onready var container_items: Control = %ContainerItemsContainer
@onready var container_slots: GridContainer = %ContainerSlots

@onready var inventory_view: VBoxContainer = %InventoryView

@onready var context_menu: Control = $ContextMenu

@onready var weight_label: Label = %WeightLabel
@onready var container_weight_label: Label = %ContainerWeightLabel


func _ready() -> void:
	visible = false
	im.player_grid.view = slots_container

	# set up inventory slots rendering
	render_slots(im.TOTAL_SLOTS, im.TOTAL_COLUMNS, slots_container)

	im.items_container = items_container

	# clear inventory
	im.reset_inventory()

	# place starting items
	for item in starting_items:
		im.add_item(item.duplicate(true))

	# set original pos stuff
	equipment_view_orig_pos = equipment_view.global_position
	equipment_layout_orig_pos = equipment_layout.global_position
	equipment_container_orig_pos = equipment_container.global_position

	weapon_info_orig_pos = weapon_info.global_position
	equipped_items_orig_pos = equipped_items_container.global_position

	container_view_orig_pos = container_view.global_position
	inventory_view_orig_pos = inventory_view.global_position


func _process(_delta: float) -> void:
	# player inventory weight label
	weight_label.text = "[%s/%skg]" % [sm.inventory_weight, sm.max_weight]
	var weight_percent: float = sm.inventory_weight / sm.max_weight
	var weight_label_color: Color
	if weight_percent >= 1.0:
		weight_label_color = Color("#ff2e8a")
	elif weight_percent >= 0.5:
		weight_label_color = Color("#ffb49e")
	else:
		weight_label_color = Color("#3cffae")
	weight_label.modulate = weight_label_color

	# container weight label
	container_weight_label.text = "[%skg]" % im.get_container_weight()

	# check for hovers
	var inv_pos: Vector2 = items_container.global_position
	var inv_size: Vector2 = items_container.size
	var cont_pos: Vector2 = container_items.global_position
	var cont_size: Vector2 = container_items.size
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()

	im.hovered_inventory = (
		mouse_pos.x > inv_pos.x and mouse_pos.x < inv_pos.x + inv_size.x
		and mouse_pos.y > inv_pos.y and mouse_pos.y < inv_pos.y + inv_size.y
	)
	im.hovered_container = (
		mouse_pos.x > cont_pos.x and mouse_pos.x < cont_pos.x + cont_size.x
		and mouse_pos.y > cont_pos.y and mouse_pos.y < cont_pos.y + cont_size.y
	)


func _unhandled_input(event: InputEvent) -> void:
	if (
		event.is_action_pressed("ui_inventory")
		or (visible and event.is_action_pressed("ui_cancel"))
	):
		toggle_inventory()
		get_viewport().set_input_as_handled()


func toggle_inventory(standard_view := true) -> void:
	# toggle between mouse cursor and reticle
	visible = not visible
	sm.inventory_open = visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible else Input.MOUSE_MODE_HIDDEN
	context_menu.process_mode = Node.PROCESS_MODE_INHERIT if visible else Node.PROCESS_MODE_DISABLED

	if not sm.weapon_info_shown:
		equipment_layout.visible = standard_view and visible
		equipment_container.visible = standard_view and visible
		equipment_label.visible = standard_view and visible

		container_view.visible = not standard_view and visible

	# move cursor to reticle after exiting
	if reticle.position != get_viewport().get_mouse_position():
		get_viewport().warp_mouse(reticle.get_global_transform_with_canvas().get_origin())

	reticle.cancel_reload()

	sm.set_input_lock("inventory", visible)

	if visible:
		AudioManager.play("inventory_open", null, -5.0, 0.05)

		# in case layout moves since last render
		# maybe useful when implementing body looting for enemies,
		# i'll add this here in case i forget and spend hours trying to fix bugs lmao
		_snap_all_items.call_deferred()
	else:
		close_container()

	_animate_inventory()

	showing_container = false
	sm.inventory_toggled.emit(visible)


func open_container(container_data: ContainerData, grid: ItemGrid) -> void:
	update_container_label(container_data.name)
	render_slots(container_data.total_slots, container_data.columns, container_slots)
	toggle_inventory(false)
	showing_container = true

	grid.view = container_slots
	im.container_grid = grid
	im.container_size = Vector2(grid.columns, grid.rows)

	equipped_items_container.visible = false

	for item in grid.items:
		im.spawn_inventory_item(item, container_items)


func close_container() -> void:
	var grid: ItemGrid = im.container_grid
	if grid == null:
		return

	for child: InventoryItem in im.get_item_nodes():
		child.cancel_transfer(grid)

	for child: InventoryItem in container_items.get_children():
		child.mouse_dragging = false
		child.exists = false
		child.visible = false
		child.queue_free()

	equipped_items_container.visible = true

	im.hovered_item = null
	im.context_menu_item = null
	im.hovered_valid_container = null
	im.drag_target = null
	im.container_grid = null
	im.container_size = Vector2.ZERO
	grid.view = null
	showing_container = false


func update_container_label(text: String) -> void:
	container_label.text = text


func render_slots(amount: int, columns: int, container: GridContainer) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()

	container.columns = columns

	for index in range(amount):
		var slot := TextureRect.new()
		slot.texture = SLOT_TEXTURE
		slot.custom_minimum_size = Vector2.ONE * SLOT_SIZE
		container.add_child(slot)


func _animate_inventory() -> void:
	if slide_tween:
		slide_tween.kill()

	if not visible:
		return

	slide_tween = create_tween().set_parallel() \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# sync "equipment" text animation to match the equipment slots
	# they're different size rn and like im too lazy to properly do the ui rn :P
	# also putting equipment stuff under one node just breaks everything :(
	# yeah this approach would work in case i move the ui elements in the future :)
	var equipment_offset: float = maxf(
		equipment_view_orig_pos.x + equipment_view.size.x,
		equipment_layout_orig_pos.x + equipment_layout.size.x,
	)
	equipment_offset = maxf(
		equipment_offset,
		equipment_container_orig_pos.x + equipment_container.size.x,
	)
	equipment_offset = maxf(
		equipment_offset,
		equipped_items_orig_pos.x + equipped_items_container.size.x,
	)
	equipment_offset = maxf(equipment_offset, weapon_info_orig_pos.x + weapon_info.size.x)

	_slide_in(
		equipment_view,
		equipment_view_orig_pos.x - equipment_offset,
		equipment_view_orig_pos.x,
	)
	_slide_in(
		equipment_layout,
		equipment_layout_orig_pos.x - equipment_offset,
		equipment_layout_orig_pos.x,
	)
	_slide_in(
		equipment_container,
		equipment_container_orig_pos.x - equipment_offset,
		equipment_container_orig_pos.x,
	)
	_slide_in(
		equipped_items_container,
		equipped_items_orig_pos.x - equipment_offset,
		equipped_items_orig_pos.x,
	)
	_slide_in(weapon_info, weapon_info_orig_pos.x - equipment_offset, weapon_info_orig_pos.x)

	_slide_in(container_view, -248.0, container_view_orig_pos.x)
	_slide_in(inventory_view, 640.0, inventory_view_orig_pos.x)


func _slide_in(panel: Control, from: float, to: float) -> void:
	var duration: float = SLIDE_DURATION if om.get_option("inventory_animation") else 0.0
	slide_tween.tween_property(panel, "global_position:x", to, duration).from(from)


func _snap_all_items() -> void:
	for child in im.get_item_nodes():
		if child is InventoryItem:
			child.snap_to_grid()
