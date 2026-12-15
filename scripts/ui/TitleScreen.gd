extends Control

class_name TitleScreen

@onready var new_game_btn: Button = %NewGameBtn
@onready var continue_btn: Button = %ContinueBtn
@onready var settings_btn: Button = %SettingsBtn
@onready var credits_btn: Button = %CreditsBtn
@onready var quit_btn: Button = %QuitBtn
@onready var save_info: HBoxContainer = %SaveInfo

func _ready() -> void:
	new_game_btn.pressed.connect(_on_new_game)
	continue_btn.pressed.connect(_on_continue)
	settings_btn.pressed.connect(_on_settings)
	credits_btn.pressed.connect(_on_credits)
	quit_btn.pressed.connect(_on_quit)
	
	_check_save_file()

func _check_save_file() -> void:
	var has_save = SaveSystem.has_save()
	continue_btn.disabled = not has_save
	
	if has_save:
		var info = SaveSystem.get_save_info()
		save_info.visible = true
		# Update labels
		%SaveInfo/SaveSlot/SaveDetails/RegionLabel.text = "Region: %s" % info.get("region", "Unknown")
		%SaveInfo/SaveSlot/SaveDetails/ProgressLabel.text = "Tower: %d%% | Beasts: ?/6" % (info.get("tower_progress", 0.0) * 100)
		var playtime = info.get("playtime", 0)
		var hours = int(playtime / 3600)
		var mins = int((playtime % 3600) / 60)
		%SaveInfo/SaveSlot/SaveDetails/PlaytimeLabel.text = "Playtime: %dh %dm" % [hours, mins]

func _on_new_game() -> void:
	AudioManager.play_sfx(preload("res://resources/audio/sfx/ui_select.wav"))
	SaveSystem.delete_save()
	GameManager.change_state(GameManager.GameState.TUTORIAL)
	# Initialize new game
	GameManager.player_health = GameManager.player_max_health
	GameManager.player_stamina = GameManager.player_max_stamina
	GameManager.player_hunger = GameManager.player_max_hunger
	GameManager.inventory.clear()
	GameManager.discovered_regions.clear()
	GameManager.hunted_beasts.clear()
	GameManager.crafted_items.clear()
	GameManager.signal_tower_progress = 0.0
	GameManager.current_region = "jungle_ravines"
	GameManager.discover_region("jungle_ravines")
	# Give starting items
	GameManager.add_to_inventory("spear_basic", 1)
	GameManager.add_to_inventory("hide_basic", 1)
	GameManager.add_to_inventory("healing_poultice", 3)
	GameManager.add_to_inventory("stone_basic", 10)
	GameManager.equipped_weapon = "spear_basic"
	GameManager.equipped_armor = "hide_basic"
	GameManager.quick_heal_count = 3
	
	# Start at crash site
	var player = get_tree().root.get_node("Main/Player")
	if player:
		player.global_position = Vector3(0, 5, 0)  # Will be adjusted by level

func _on_continue() -> void:
	AudioManager.play_sfx(preload("res://resources/audio/sfx/ui_select.wav"))
	var save_data = SaveSystem.load_game()
	if save_data:
		GameManager._on_game_loaded(save_data)
		GameManager.change_state(GameManager.GameState.PLAYING)

func _on_settings() -> void:
	AudioManager.play_sfx(preload("res://resources/audio/sfx/ui_select.wav"))
	get_node("/root/Main/SettingsMenu").visible = true
	get_node("/root/Main/SettingsMenu").get_node("Panel").grab_focus()

func _on_credits() -> void:
	AudioManager.play_sfx(preload("res://resources/audio/sfx/ui_select.wav"))
	# TODO: Create credits screen
	SignalBus.hud_show_notification.emit("Credits screen coming soon", 2.0, "info")

func _on_quit() -> void:
	AudioManager.play_sfx(preload("res://resources/audio/sfx/ui_select.wav"))
	get_tree().quit()