class_name ContainerData
extends Resource

@export var name: String
## Number of columns. Maximum is 10.
@export var columns: int
@export var rows: int
@export var starting_items: Dictionary[Vector2i, ItemData]
var total_slots: int:
	get():
		return columns * rows
var items: Dictionary[Vector2i, ItemData]
