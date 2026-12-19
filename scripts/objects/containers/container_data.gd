class_name ContainerData
extends Resource

@export var name: String
## Number of columns. Maximum is 10.
@export var columns: int
@export var rows: int
var total_slots: int:
	get():
		return columns * rows
@export var items: Dictionary[Vector2i, ItemData]
