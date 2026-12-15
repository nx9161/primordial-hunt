extends Node

## Game state
enum GameState { TITLE, PLAYING, PAUSED, CRAFTING, MAP, TUTORIAL, SETTINGS, GAME_OVER }
var current_state: GameState = GameState.TITLE

## Player data
var player_health: float = 100.0
var player_max_health: float = 100.0
var player_stamina: float = 100.0
var player_max_stamina: float = 100.0
var player_hunger: float = 100.0
var player_max_hunger: float = 100.0

## Inventory
var inventory: Dictionary = {}
var equipped_weapon: String = "spear_basic"
var equipped_armor: String = "hide_basic"
var quick_heal_count: int = 3

## Progression
var discovered_regions: Array[String] = []
var hunted_beasts: Dictionary = {}
var crafted_items: Dictionary = {}
var signal_tower_progress: float = 0.0

## Current session
var current_region: String = ""
var active_hunt_target: String = ""
var campfire_position: Vector3 = Vector3.ZERO

## Settings
var master_volume: float = 1.0
var music_volume: float = 0.8
var sfx_volume: float = 1.0
var camera_sensitivity: float = 1.0
var invert_y: bool = false
var vibration_enabled: bool = true
var accessibility_mode: bool = false

## Signals
signal game_state_changed(new_state: GameState)
signal player_stats_changed()
signal inventory_changed()
signal progression_updated()
signal region_discovered(region_name: String)
signal beast_hunted(beast_id: String)
signal tower_progress_changed(progress: float)

func _ready() -> void:
	load_settings()
	var save_data = SaveSystem.load_game()
	_on_game_loaded(save_data)
	
	# Instantiate TitleScreen
	var title_screen = preload("res://scenes/ui/TitleScreen.tscn").instantiate()
	add_child(title_screen)
	
	# Instantiate SettingsMenu
	var settings_menu = preload("res://scenes/ui/SettingsMenu.tscn").instantiate()
	add_child(settings_menu)
	
	# Initialize to TITLE state
	change_state(GameState.TITLE)

func _on_game_loaded(save_data: Dictionary) -> void:
	if save_data:
		player_health = save_data.get("player_health", 100.0)
		player_max_health = save_data.get("player_max_health", 100.0)
		player_stamina = save_data.get("player_stamina", 100.0)
		player_max_stamina = save_data.get("player_max_stamina", 100.0)
		player_hunger = save_data.get("player_hunger", 100.0)
		player_max_hunger = save_data.get("player_max_hunger", 100.0)
		inventory = save_data.get("inventory", {})
		equipped_weapon = save_data.get("equipped_weapon", "spear_basic")
		equipped_armor = save_data.get("equipped_armor", "hide_basic")
		quick_heal_count = save_data.get("quick_heal_count", 3)
		discovered_regions = save_data.get("discovered_regions", [])
		hunted_beasts = save_data.get("hunted_beasts", {})
		crafted_items = save_data.get("crafted_items", {})
		signal_tower_progress = save_data.get("signal_tower_progress", 0.0)
		current_region = save_data.get("current_region", "")
		campfire_position = Vector3(save_data.get("campfire_position", [0, 0, 0]))
		player_stats_changed.emit()
		inventory_changed.emit()
		progression_updated.emit()

func change_state(new_state: GameState) -> void:
	if current_state == new_state:
		return
	current_state = new_state
	game_state_changed.emit(new_state)
	match new_state:
		GameState.PLAYING:
			InputManager.set_mouse_mode(InputManager.MOUSE_MODE_CAPTURED)
			_load_game_world()
		GameState.PAUSED, GameState.SETTINGS, GameState.CRAFTING, GameState.MAP:
			InputManager.set_mouse_mode(InputManager.MOUSE_MODE_VISIBLE)
		GameState.TITLE:
			InputManager.set_mouse_mode(InputManager.MOUSE_MODE_VISIBLE)
			_unload_game_world()

func add_to_inventory(item_id: String, amount: int = 1) -> void:
	inventory[item_id] = inventory.get(item_id, 0) + amount
	inventory_changed.emit()

func remove_from_inventory(item_id: String, amount: int = 1) -> bool:
	if inventory.get(item_id, 0) >= amount:
		inventory[item_id] -= amount
		if inventory[item_id] <= 0:
			inventory.erase(item_id)
		inventory_changed.emit()
		return true
	return false

func has_item(item_id: String, amount: int = 1) -> bool:
	return inventory.get(item_id, 0) >= amount

func heal_player(amount: float) -> void:
	player_health = min(player_health + amount, player_max_health)
	player_stats_changed.emit()

func damage_player(amount: float) -> void:
	player_health = max(player_health - amount, 0.0)
	player_stats_changed.emit()
	if player_health <= 0.0:
		on_player_death()

func consume_stamina(amount: float) -> bool:
	if player_stamina >= amount:
		player_stamina -= amount
		player_stats_changed.emit()
		return true
	return false

func restore_stamina(amount: float) -> void:
	player_stamina = min(player_stamina + amount, player_max_stamina)
	player_stats_changed.emit()

func consume_hunger(amount: float) -> void:
	player_hunger = max(player_hunger - amount, 0.0)
	player_stats_changed.emit()
	if player_hunger <= 0.0:
		damage_player(1.0)

func eat_food(nutrition: float) -> void:
	player_hunger = min(player_hunger + nutrition, player_max_hunger)
	player_stats_changed.emit()

func discover_region(region_name: String) -> void:
	if region_name not in discovered_regions:
		discovered_regions.append(region_name)
		region_discovered.emit(region_name)
		progression_updated.emit()

func record_hunt(beast_id: String) -> void:
	hunted_beasts[beast_id] = hunted_beasts.get(beast_id, 0) + 1
	beast_hunted.emit(beast_id)
	progression_updated.emit()

func record_craft(item_id: String) -> void:
	crafted_items[item_id] = crafted_items.get(item_id, 0) + 1
	progression_updated.emit()

func update_tower_progress(amount: float) -> void:
	signal_tower_progress = clamp(signal_tower_progress + amount, 0.0, 1.0)
	tower_progress_changed.emit(signal_tower_progress)
	progression_updated.emit()

func on_player_death() -> void:
	change_state(GameState.GAME_OVER)

func save_game() -> void:
	var save_data: Dictionary = {
		"player_health": player_health,
		"player_max_health": player_max_health,
		"player_stamina": player_stamina,
		"player_max_stamina": player_max_stamina,
		"player_hunger": player_hunger,
		"player_max_hunger": player_max_hunger,
		"inventory": inventory,
		"equipped_weapon": equipped_weapon,
		"equipped_armor": equipped_armor,
		"quick_heal_count": quick_heal_count,
		"discovered_regions": discovered_regions,
		"hunted_beasts": hunted_beasts,
		"crafted_items": crafted_items,
		"signal_tower_progress": signal_tower_progress,
		"current_region": current_region,
		"campfire_position": [campfire_position.x, campfire_position.y, campfire_position.z]
	}
	SaveSystem.save_game(save_data)

func load_settings() -> void:
	var config = ConfigFile.new()
	if config.load("user://settings.cfg") == OK:
		master_volume = config.get_value("audio", "master_volume", 1.0)
		music_volume = config.get_value("audio", "music_volume", 0.8)
		sfx_volume = config.get_value("audio", "sfx_volume", 1.0)
		camera_sensitivity = config.get_value("controls", "camera_sensitivity", 1.0)
		invert_y = config.get_value("controls", "invert_y", false)
		vibration_enabled = config.get_value("controls", "vibration_enabled", true)
		accessibility_mode = config.get_value("accessibility", "accessibility_mode", false)
	apply_settings()

func save_settings() -> void:
	var config = ConfigFile.new()
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "sfx_volume", sfx_volume)
	config.set_value("controls", "camera_sensitivity", camera_sensitivity)
	config.set_value("controls", "invert_y", invert_y)
	config.set_value("controls", "vibration_enabled", vibration_enabled)
	config.set_value("accessibility", "accessibility_mode", accessibility_mode)
	config.save("user://settings.cfg")

func apply_settings() -> void:
	AudioManager.set_master_volume(master_volume)
	AudioManager.set_music_volume(music_volume)
	AudioManager.set_sfx_volume(sfx_volume)

func _load_game_world() -> void:
	# Load Island scene
	var island_scene = preload("res://scenes/world/Island.tscn")
	var island = island_scene.instantiate()
	add_child(island)
	
	# Load Player scene
	var player_scene = preload("res://scenes/player/Player.tscn")
	var player = player_scene.instantiate()
	player.name = "Player"
	island.add_child(player)
	
	# Position player at spawn point based on current region
	if current_region == "jungle_ravines" or current_region == "":
		player.global_position = Vector3(0, 5, 0)
	elif current_region == "black_sand_coast":
		player.global_position = Vector3(100, 5, 0)
	elif current_region == "steaming_springs":
		player.global_position = Vector3(200, 5, 0)
	elif current_region == "lava_fields":
		player.global_position = Vector3(300, 5, 0)
	elif current_region == "high_caldera_paths":
		player.global_position = Vector3(400, 5, 0)
	elif current_region == "signal_tower":
		player.global_position = Vector3(500, 5, 0)
	else:
		player.global_position = campfire_position if campfire_position != Vector3.ZERO else Vector3(0, 5, 0)
	
	# Apply saved equipment stats
	_apply_equipment_stats(player)

func _unload_game_world() -> void:
	# Remove Island and Player if they exist
	for child in get_children():
		if child.name == "Island" or child.name == "Player":
			child.queue_free()

func _apply_equipment_stats(player: Node) -> void:
	# Apply armor stats
	var armor_data = load("res://resources/data/armor_data.tres")
	if armor_data and equipped_armor in armor_data.armor_sets:
		var armor = armor_data.armor_sets[equipped_armor]
		player.max_health = 100.0 + armor.total_defense * 2
		player.health = min(player.health, player.max_health)

func _notification(what: int) -> void:
	if what == 1002:  # NOTIFICATION_WM_QUIT_REQUEST
		# Only save on actual quit, not during initialization
		if Engine.get_frames_drawn() > 0:
			save_game()
			save_settings()