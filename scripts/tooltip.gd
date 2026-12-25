extends PanelContainer

var im := ItemManager

@onready var name_label: Label = %NameLabel
@onready var stat_label: Label = %StatLabel
@onready var extra_label: Label = %ExtraLabel
@onready var description_label: Label = %DescriptionLabel
@onready var compatible_label: Label = %CompatibleLabel


func _ready() -> void:
	hide_tooltip()


func show_tooltip(data: ItemData) -> void:
	if im.context_menu_open or im.dragging_item:
		return

	_set_label(name_label, data.tooltip_name)
	_set_label(stat_label, "\n".join(_get_stat_lines(data)))
	_set_label(extra_label, "\n".join(_get_extra_lines(data)))
	_set_label(description_label, data.description)
	_set_label(compatible_label, _get_compatibility_line(data))

	visible = true
	reset_size()


func hide_tooltip() -> void:
	visible = false
	extra_label.visible = false


func _set_label(label: Label, text: String) -> void:
	label.text = text.strip_edges()
	label.visible = not label.text.is_empty()


func _get_stat_lines(data: ItemData) -> PackedStringArray:
	var lines := PackedStringArray()

	lines.append(str(ItemData.ItemType.keys()[data.type]).replace("_", " ").capitalize())
	lines.append("Weight: %skg" % (data.weight * data.count + data.container_weight))
	if data.has_durability:
		lines.append("Durability: %.2f%%" % data.durability)

	return lines


func _get_extra_lines(data: ItemData) -> PackedStringArray:
	var lines := PackedStringArray()
	var type_data: ItemTypeData = data.type_data

	if type_data is WeaponData or type_data is MagData:
		lines.append("Caliber: %s\n" % str(Helper.caliber_string[type_data.caliber]))

	elif type_data is AttachmentData:
		# yeah attachment data specific stuff
		var attachment_data: AttachmentTypeData = type_data.type_data

		if attachment_data is OpticData:
			if attachment_data.min_magnification != attachment_data.max_magnification:
				lines.append(
					"Magnification: %s-%sx\n"
					% [attachment_data.min_magnification, attachment_data.max_magnification]
				)
			else:
				lines.append("Magnification: %sx\n" % attachment_data.max_magnification)

	return lines


func _get_compatibility_line(data: ItemData) -> String:
	if data.type != ItemData.ItemType.ATTACHMENT:
		return ""

	var weapons := PackedStringArray()
	for weapon: WeaponData.Weapon in data.type_data.compatible:
		weapons.append(Helper.weapon_string.get(weapon))
	weapons.sort()
	return "Fits: %s" % ", ".join(weapons)
