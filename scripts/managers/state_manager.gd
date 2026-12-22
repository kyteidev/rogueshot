extends Node

signal game_paused
signal game_unpaused

@warning_ignore("unused_signal")
signal weapon_info_panel_toggled(on: bool)

@warning_ignore("unused_signal")
signal inventory_toggled(on: bool)

enum PlayerStatus {
	OVERWEIGHT,
}

var im := ItemManager

# player stats
var health := 100.0
var max_health := 100.0
var enemy_damage := 0.0

var damage := 0.0
var ammo: int = 0
var max_ammo: int = 0
var mags: int = 0

var reloading := false
var not_aiming := false

var lost_health := false

var stamina := 100.0
var stamina_depleted := false
var used_stamina := false

var inventory_weight := 0.0
var max_weight := 25.0

var active_statuses: Array[PlayerStatus] = []

# other states
var inventory_open := false
var weapon_info_shown := false
var ads := false

var settings_applied := true

var showing_container := false

# attachment stats
var optic_attached := false
var min_magnification := 1.0
var max_magnification := 1.0

# misc
var reticle_distance := 0.0
var effective_range := 0.0
var max_range := 0.0

# input lock
var input_locks := { }


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_PAUSED:
			game_paused.emit()
		NOTIFICATION_UNPAUSED:
			game_unpaused.emit()


func set_input_lock(origin: String, enabled: bool) -> void:
	if enabled:
		input_locks[origin] = true
	else:
		input_locks.erase(origin)


func is_input_locked() -> bool:
	return not input_locks.is_empty()


func update_inventory_weight() -> void:
	inventory_weight = 0.0
	for item in ItemManager.inventory_items:
		inventory_weight += (item.weight * item.count + item.container_weight)
