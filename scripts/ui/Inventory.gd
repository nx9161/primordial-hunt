extends Control

class_name Inventory

@onready var category_btns: Array[Button] = [
	%AllBtn, %WeaponsBtn, %ArmorBtn, %MaterialsBtn, %ConsumablesBtn, %ToolsBtn, %QuestBtn
]
@onready var grid_container: GridContainer = %GridContainer
@onready var detail_icon: TextureRect = %DetailIcon
@onready var detail_name: Label = %DetailName
@onready var detail_desc: Label = %DetailDesc
@onready var detail_stats: VBoxContainer = %DetailStats
@onready var equip_btn: Button = %EquipBtn
@onready var use_btn: Button = %UseBtn
@onready var drop_btn: Button = %DropBtn
@onready var weight_info: Label = %WeightInfo
@onready var close_btn: Button = %CloseBtn

var current_category: String = "all"
var selected_item: String = ""
var item_buttons: Array[Button] = []

func _ready() -> void:
	close_btn.pressed.connect(_on_close)
	equip_btn.pressed.connect(_on_equip)
	use_btn.pressed.connect(_on_use)
	drop_btn.pressed.connect(_on_drop)
	
	for btn in category_btns:
		btn.pressed.connect(_on_category_selected.bind(btn.name))
	
	_refresh()

func _on_close() -> void:
	AudioManager.play_sfx(preload("res://resources/audio/sfx/ui_back.wav"))
	GameManager.change_state(GameManager.GameState.PLAYING)
	visible = false

func _on_category_selected(btn_name: String) -> void:
	current_category = btn_name.replace("Btn", "").to_lower()
	_refresh()

func _refresh() -> void:
	# Clear grid
	for btn in item_buttons:
		btn.queue_free()
	item_buttons.clear()
	
	# Update weight
	var total_weight = _calculate_weight()
	weight_info.text = "Weight: %.1f / 50.0" % total_weight
	
	# Get items for category
	var items = _get_items_for_category(current_category)
	
	for item_id in items:
		var count = GameManager.inventory.get(item_id, 0)
		if count <= 0:
			continue
		
		var btn = TextureButton.new()
		btn.custom_minimum_size = Vector2(72, 72)
		btn.stretch_mode = 1
		btn.tooltip_text = "%s x%d" % [item_id.replace("_", " ").capitalize(), count]
		
		# Add count label
		var count_lbl = Label.new()
		count_lbl.text = "x%d" % count
		count_lbl.custom_font_sizes/font_size = 12
		count_lbl.horizontal_alignment = 2
		count_lbl.anchors_preset = 8
		count_lbl.anchor_right = 1.0
		count_lbl.anchor_bottom = 1.0
		count_lbl.offset_left = -40
		count_lbl.offset_top = -20
		count_lbl.offset_right = -4
		count_lbl.offset_bottom = -4
		btn.add_child(count_lbl)
		
		btn.pressed.connect(_on_item_selected.bind(item_id))
		grid_container.add_child(btn)
		item_buttons.append(btn)

func _get_items_for_category(category: String) -> Array[String]:
	var all_items = GameManager.inventory.keys()
	
	if category == "all":
		return all_items
	
	var category_map = {
		"weapons": ["spear_", "club_", "stone_"],
		"armor": ["hide_", "mammoth_", "sabertooth_", "wyrm_"],
		"materials": ["_shard", "_chunk", "_hide", "_pelt", "_scale", "_fang", "_claw", "_feather", "_bone", "_sinew", "_vine", "_wood", "_rock", "_ore", "_dust", "_core", "_heart", "_gland", "_root", "_herb", "_water", "_fat", "_honey", "_bait", "_stake", "_cord", "_hook"],
		"consumables": ["poultice", "brew", "tonic", "meat"],
		"tools": ["grappling_hook", "climbing_claws", "glider"],
		"quest": ["signal_tower_part_", "campfire_", "workbench"]
	}
	
	var prefixes = category_map.get(category, [])
	var filtered = []
	for item_id in all_items:
		for prefix in prefixes:
			if item_id.begins_with(prefix):
				filtered.append(item_id)
				break
	return filtered

func _on_item_selected(item_id: String) -> void:
	selected_item = item_id
	var count = GameManager.inventory.get(item_id, 0)
	
	detail_name.text = item_id.replace("_", " ").capitalize()
	detail_desc.text = _get_item_description(item_id)
	
	# Clear stats
	for child in detail_stats.get_children():
		child.queue_free()
	
	var stats = _get_item_stats(item_id)
	for stat_name in stats:
		var lbl = Label.new()
		lbl.text = "%s: %s" % [stat_name, stats[stat_name]]
		lbl.custom_font_sizes/font_size = 13
		lbl.add_theme_color_override("font_color", Color(0.8, 0.8, 0.7, 1))
		detail_stats.add_child(lbl)
	
	# Enable/disable action buttons
	var is_equippable = item_id.begins_with("spear_") or item_id.begins_with("club_") or item_id.begins_with("hide_") or item_id.begins_with("mammoth_") or item_id.begins_with("sabertooth_") or item_id.begins_with("wyrm_")
	var is_consumable = item_id.begins_with("poultice") or item_id.begins_with("brew") or item_id.begins_with("tonic") or item_id.ends_with("meat")
	
	equip_btn.disabled = not is_equippable
	use_btn.disabled = not is_consumable
	drop_btn.disabled = false
	
	if is_equippable:
		var equipped = (item_id.begins_with("spear_") or item_id.begins_with("club_")) and GameManager.equipped_weapon == item_id
		equipped = equipped or (item_id.begins_with("hide_") or item_id.begins_with("mammoth_") or item_id.begins_with("sabertooth_") or item_id.begins_with("wyrm_")) and GameManager.equipped_armor == item_id
		equip_btn.text = "UNEQUIP" if equipped else "EQUIP"

func _get_item_description(item_id: String) -> String:
	var descriptions = {
		"spear_basic": "A sturdy shaft tipped with sharpened obsidian. Reliable reach and piercing power.",
		"club_basic": "Dense basalt head on a wooden haft. Crushing force shatters armor and bone.",
		"stone_basic": "Hand-sized volcanic rocks. Limited ammo but reusable.",
		"hide_basic": "Basic protection from scraped hides. Light and flexible.",
		"healing_poultice": "Restores 40 health over 5 seconds.",
		"stamina_brew": "Restores 50 stamina instantly.",
		"grappling_hook": "Grapple to ledges and swing across gaps.",
		# ... more descriptions
	}
	return descriptions.get(item_id, "No description available.")

func _get_item_stats(item_id: String) -> Dictionary:
	# Return stats based on item type
	var stats = {}
	
	var weapon_db = load("res://resources/data/weapon_data.tres")
	if weapon_db and item_id in weapon_db.weapons:
		var wd = weapon_db.weapons[item_id]
		stats["Damage"] = str(wd.get("damage", 0))
		stats["Reach"] = "%.1fm" % wd.get("reach", 0)
		stats["Speed"] = "%.1f" % wd.get("attack_speed", 1)
		stats["Stamina (Light)"] = str(wd.get("stamina_cost_light", 0))
		stats["Stamina (Heavy)"] = str(wd.get("stamina_cost_heavy", 0))
		return stats
	
	var armor_db = load("res://resources/data/armor_data.tres")
	if armor_db and item_id in armor_db.armor_sets:
		var ad = armor_db.armor_sets[item_id]
		stats["Defense"] = str(ad.get("total_defense", 0))
		stats["Weight"] = "%.1f" % ad.get("total_weight", 0)
		if ad.get("set_bonus"):
			stats["Set Bonus"] = ad.set_bonus.name
		return stats
	
	return {"Type": "Material"}

func _calculate_weight() -> float:
	var total = 0.0
	var weights = {
		"spear_basic": 2.0, "spear_barbed": 2.5, "spear_long": 3.0,
		"club_basic": 4.0, "club_spiked": 5.0,
		"stone_basic": 0.5, "trap_snare": 1.0, "trap_pit": 3.0,
		"hide_basic": 7.5, "hide_reinforced": 15.0, "hide_light": 3.8,
		"mammoth_hide": 30.0, "sabertooth_pelt": 14.5, "wyrm_scale": 20.0,
		"healing_poultice": 0.2, "stamina_brew": 0.2, "fire_resist_tonic": 0.3,
		"grappling_hook": 2.0, "climbing_claws": 1.5, "glider": 4.0
	}
	for item_id in GameManager.inventory:
		var count = GameManager.inventory[item_id]
		total += weights.get(item_id, 0.5) * count
	return total

func _on_equip() -> void:
	if not selected_item:
		return
	
	var is_weapon = selected_item.begins_with("spear_") or selected_item.begins_with("club_")
	var is_armor = selected_item.begins_with("hide_") or selected_item.begins_with("mammoth_") or selected_item.begins_with("sabertooth_") or selected_item.begins_with("wyrm_")
	
	if is_weapon:
		if GameManager.equipped_weapon == selected_item:
			# Can't unequip weapon (must have one)
			return
		GameManager.equipped_weapon = selected_item
		SignalBus.hud_show_notification.emit("Equipped %s" % selected_item.replace("_", " ").capitalize(), 2.0, "success")
	elif is_armor:
		if GameManager.equipped_armor == selected_item:
			GameManager.equipped_armor = "hide_basic"  # Default
			SignalBus.hud_show_notification.emit("Unequipped armor", 2.0, "info")
		else:
			GameManager.equipped_armor = selected_item
			SignalBus.hud_show_notification.emit("Equipped %s" % selected_item.replace("_", " ").capitalize(), 2.0, "success")
	
	_refresh()
	_on_item_selected(selected_item)

func _on_use() -> void:
	if not selected_item:
		return
	
	if selected_item == "healing_poultice":
		GameManager.remove_from_inventory("healing_poultice", 1)
		GameManager.heal_player(40.0)
		SignalBus.hud_show_notification.emit("Used Healing Poultice", 2.0, "success")
	elif selected_item == "stamina_brew":
		GameManager.remove_from_inventory("stamina_brew", 1)
		GameManager.restore_stamina(50.0)
		SignalBus.hud_show_notification.emit("Used Stamina Brew", 2.0, "success")
	elif selected_item == "fire_resist_tonic":
		GameManager.remove_from_inventory("fire_resist_tonic", 1)
		# Apply fire resistance buff
		SignalBus.hud_show_notification.emit("Used Fire Resist Tonic", 2.0, "success")
	
	_refresh()
	if GameManager.inventory.get(selected_item, 0) <= 0:
		selected_item = ""
		detail_name.text = "Select an item"
		detail_desc.text = ""
		equip_btn.disabled = true
		use_btn.disabled = true
		drop_btn.disabled = true

func _on_drop() -> void:
	if not selected_item:
		return
	
	GameManager.remove_from_inventory(selected_item, 1)
	# TODO: Spawn item in world at player position
	SignalBus.hud_show_notification.emit("Dropped %s" % selected_item.replace("_", " ").capitalize(), 2.0, "info")
	_refresh()
	if GameManager.inventory.get(selected_item, 0) <= 0:
		selected_item = ""
		detail_name.text = "Select an item"
		detail_desc.text = ""
		equip_btn.disabled = true
		use_btn.disabled = true
		drop_btn.disabled = true

func _on_visibility_changed() -> void:
	if visible:
		close_btn.grab_focus()
		InputManager.set_mouse_mode(InputManager.MOUSE_MODE_VISIBLE)
	else:
		InputManager.set_mouse_mode(InputManager.MOUSE_MODE_CAPTURED)