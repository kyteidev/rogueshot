class_name WeaponComposer

const MARGIN = 2

static var cache: Dictionary[String, Texture2D] = { }


static func get_texture(weapon: ItemData, mag_attached: bool, keep_base := true) -> Texture2D:
	var weapon_data: WeaponData = weapon.type_data

	var base_texture: Texture2D = weapon.icon
	if mag_attached:
		base_texture = weapon_data.loaded_icon

	if keep_base and weapon_data.attachments.size() == 0:
		return base_texture

	var key: String = _create_key(weapon, weapon_data, mag_attached)
	if key in cache:
		return cache[key]

	var base_image: Image = base_texture.get_image()
	var base_visible_rect: Rect2i = base_image.get_used_rect()
	var bounds: Rect2i = base_visible_rect
	var overlays: Array[Array] = []
	var laser_pos: Vector2

	for slot in weapon_data.attachments:
		var attachment_data: AttachmentData = weapon_data.attachments[slot].type_data
		var attachment_image: Image = attachment_data.overlay_texture.get_image()
		var visible_rect: Rect2i = attachment_image.get_used_rect()

		var attach_pos: Vector2i = weapon_data.attachment_mounts[slot] - attachment_data.origin_point
		var final_pos: Vector2i = attach_pos + visible_rect.position

		overlays.append([attachment_image, visible_rect, final_pos])
		bounds = bounds.merge(Rect2i(final_pos, visible_rect.size))

		if attachment_data.type_data is LaserData:
			laser_pos = Vector2(attach_pos) + attachment_data.type_data.laser_origin
	bounds = bounds.grow(MARGIN)

	var origin: Vector2i = -bounds.position
	var final_image: Image = Image.create_empty(
		bounds.size.x,
		bounds.size.y,
		false,
		Image.FORMAT_RGBA8,
	)
	final_image.blend_rect(base_image, base_visible_rect, base_visible_rect.position + origin)
	for overlay in overlays:
		final_image.blend_rect(overlay[0], overlay[1], overlay[2] + origin)

	var texture := ImageTexture.create_from_image(final_image)
	texture.set_meta("origin", origin)
	if laser_pos != null:
		texture.set_meta("laser_origin", laser_pos + Vector2(origin))

	cache[key] = texture
	return texture


# creates a unique key based on equipped attachments
# allows caching to work
static func _create_key(weapon: ItemData, weapon_data: WeaponData, mag_attached: bool) -> String:
	var active_slots: Array[AttachmentData.AttachmentType] = weapon_data.attachments.keys()
	active_slots.sort()

	var parts: Array[String] = [weapon.id, "loaded" if mag_attached else "empty"]
	for slot in active_slots:
		var attachment_id: StringName = weapon_data.attachments[slot].id
		parts.append(attachment_id)
	return "-".join(parts)
