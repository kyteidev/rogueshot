extends PanelContainer

var im := ItemManager

var stat_text := "":
	set(value):
		stat_text = value + "\n"

@onready var name_label: Label = $MarginContainer/VBoxContainer/NameLabel
@onready var stat_label: Label = $MarginContainer/VBoxContainer/StatLabel
@onready var extra_label: Label = $MarginContainer/VBoxContainer/ExtraLabel
@onready var description_label: Label = $MarginContainer/VBoxContainer/DescriptionLabel


func _ready() -> void:
	visible = false


func show_tooltip(data: ItemData) -> void:
	if im.context_menu_open or im.dragging_item:
		return

	name_label.text = data.tooltip_name
	description_label.text = data.description

	stat_text = ""
	stat_text += str(ItemData.ItemType.keys()[data.type]).replace("_", " ").capitalize()
	stat_text += "Weight: %skg" % (data.weight * data.count + data.container_weight)
	if data.has_durability:
		stat_text += "Durability: %.2f%%" % data.durability
	stat_label.text = stat_text.strip_edges()

	# extra labels idk yeah
	extra_label.visible = true
	var extra_label_text: String = ""
	var type_data: ItemTypeData = data.type_data
	if type_data is WeaponData or type_data is MagData:
		extra_label_text += "Caliber: %s\n" % str(Helper.caliber_string[type_data.caliber])
	elif type_data is AttachmentData:
		# yeah attachment data specific stuff
		var attachment_data: AttachmentTypeData = type_data.type_data
		if attachment_data is OpticData:
			if attachment_data.min_magnification != attachment_data.max_magnification:
				extra_label_text += "Magnification: %s-%sx\n" % [
					attachment_data.min_magnification,
					attachment_data.max_magnification,
				]
			else:
				extra_label_text += "Magnification: %sx\n" % attachment_data.max_magnification

	else:
		extra_label.visible = false
	extra_label.text = extra_label_text.strip_edges()

	visible = true
	reset_size()


func hide_tooltip() -> void:
	visible = false
	extra_label.visible = false
