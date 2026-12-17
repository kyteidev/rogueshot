class_name Inventory
extends CanvasLayer

const ITEM_SCENE = preload("res://scenes/ui/inventory/inventory_item.tscn")
const SLOT_TEXTURE = preload("res://assets/sprites/ui/inventory/inventory-slot.png")

const SLOT_SIZE = 24.0

@export var reticle: Node2D
@export var starting_items: Array[ItemData]

var sm := StateManager
var im := ItemManager

var showing_container := false

@onready var slots_container: GridContainer = $InventoryContainer/SlotsContainer
@onready var items_container: Control = $InventoryContainer/ItemsContainer

@onready var equipment_layout: TextureRect = %EquipmentLayout
@onready var equipment_container: Control = %EquipmentContainer

@onready var container_view: Control = %ContainerView
@onready var container_label: Label = %ContainerLabel
@onready var container_items: Control = %ContainerItemsContainer
@onready var container_slots: GridContainer = $InventoryContainer/ContainerView/ContainerSlots

@onready var context_menu: Control = $ContextMenu

@onready var weight_label: Label = $InventoryContainer/WeightLabel


func _ready() -> void:
	visible = false

	# set up inventory slots rendering
	render_slots(im.TOTAL_SLOTS, im.TOTAL_COLUMNS, slots_container)

	# connect signals
	im.new_item_placed.connect(_new_item_placed)

	# clear inventory
	im.reset_inventory()

	# place starting items
	for item in starting_items:
		im.add_item(item.duplicate(true))


func _process(_delta: float) -> void:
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


func _unhandled_input(_event: InputEvent) -> void:
	if (
		Input.is_action_just_pressed("ui_inventory")
		or (visible and Input.is_action_just_pressed("ui_cancel"))
	):
		toggle_inventory()


func toggle_inventory(standard_view := true) -> void:
	# toggle between mouse cursor and reticle
	visible = not visible
	sm.inventory_open = visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible else Input.MOUSE_MODE_HIDDEN
	context_menu.process_mode = Node.PROCESS_MODE_INHERIT if visible else Node.PROCESS_MODE_DISABLED

	equipment_layout.visible = standard_view and visible
	equipment_container.visible = standard_view and visible

	container_view.visible = not standard_view and visible

	# move cursor to reticle after exiting
	if reticle.position != get_viewport().get_mouse_position():
		get_viewport().warp_mouse(reticle.get_global_transform_with_canvas().get_origin())

	reticle.cancel_reload()

	sm.set_input_lock("inventory", visible)

	if visible:
		AudioManager.play("inventory_open", null, -5.0, 0.05)

	showing_container = false


func update_container_label(text: String) -> void:
	container_label.text = text


func render_slots(amount: int, columns: int, container: GridContainer) -> void:
	container.columns = columns

	for index in range(amount):
		var slot := TextureRect.new()
		slot.texture = SLOT_TEXTURE
		slot.custom_minimum_size = Vector2.ONE * SLOT_SIZE
		container.add_child(slot)


func _new_item_placed(item_data: ItemData) -> void:
	var item := ITEM_SCENE.instantiate() as InventoryItem
	items_container.add_child(item)

	item.setup(item_data)
