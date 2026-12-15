extends Control

class_name CraftingMenu

@onready var station_tabs: TabBar = %StationTabs
@onready var category_btns: Array[Button] = [
	%AllBtn, %WeaponsBtn, %ArmorBtn, %TrapsBtn, %ConsumablesBtn, %ToolsBtn, %UpgradesBtn
]
@onready var recipe_vbox: VBoxContainer = %RecipeVBox
@onready var detail_name: Label = %DetailName
@onready var detail_desc: Label = %DetailDesc
@onready var ingredients_list: VBoxContainer = %IngredientsList
@onready var craft_btn: Button = %CraftBtn
@onready var craft_time: Label = %CraftTime
@onready var close_btn: Button = %CloseBtn

var recipes: Array[Dictionary] = []
var current_station: String = "campfire"
var current_category: String = "all"
var selected_recipe: Dictionary = null
var recipe_buttons: Array[Button] = []

func _ready() -> void:
	close_btn.pressed.connect(_on_close)
	craft_btn.pressed.connect(_on_craft)
	station_tabs.tab_changed.connect(_on_station_changed)
	
	for btn in category_btns:
		btn.pressed.connect(_on_category_selected.bind(btn.name))
	
	_load_recipes()
	_populate_recipe_list()

func _on_close() -> void:
	AudioManager.play_sfx(preload("res://resources/audio/sfx/ui_back.wav"))
	GameManager.change_state(GameManager.GameState.PLAYING)
	visible = false

func _on_station_changed(tab_idx: int) -> void:
	current_station = ["campfire", "workbench"][tab_idx]
	_populate_recipe_list()

func _on_category_selected(btn_name: String) -> void:
	current_category = btn_name.replace("Btn", "").to_lower()
	_populate_recipe_list()

func _load_recipes() -> void:
	var recipe_db = load("res://resources/data/crafting_recipes.tres")
	if recipe_db:
		recipes = []
		for recipe_id in recipe_db.recipes:
			recipes.append(recipe_db.recipes[recipe_id])

func _populate_recipe_list() -> void:
	# Clear existing
	for btn in recipe_buttons:
		btn.queue_free()
	recipe_buttons.clear()
	
	var unlocked = GameManager.crafted_items.keys() + ["spear_basic", "club_basic", "stone_basic", "trap_snare", "hide_basic", "healing_poultice", "stamina_brew"]
	
	for recipe in recipes:
		# Filter by station
		if recipe.get("station", "") != current_station:
			continue
		
		# Filter by category
		if current_category != "all" and recipe.get("category", "") != current_category:
			continue
		
		var btn = Button.new()
		btn.text = _get_recipe_display_name(recipe)
		btn.custom_minimum_size = Vector2(0, 40)
		btn.custom_font_sizes/font_size = 16
		btn.horizontal_alignment = 0
		btn.tooltip_text = _get_recipe_tooltip(recipe)
		
		var is_unlocked = recipe.get("unlocked_by_default", false) or recipe.get("result", "") in unlocked
		btn.disabled = not is_unlocked
		if not is_unlocked:
			btn.add_theme_color_override("font_color", Color(0.5, 0.4, 0.3, 1))
			btn.text += " [LOCKED]"
		
		btn.pressed.connect(_on_recipe_selected.bind(recipe))
		recipe_vbox.add_child(btn)
		recipe_buttons.append(btn)

func _get_recipe_display_name(recipe: Dictionary) -> String:
	var result = recipe.get("result", "")
	var names = {
		"spear_basic": "Fire-Hardened Spear",
		"spear_barbed": "Barbed Hunting Spear",
		"spear_long": "Longhaft Spear",
		"club_basic": "Volcanic Rock Club",
		"club_spiked": "Spiked War Club",
		"stone_basic": "Throwing Stones (x5)",
		"trap_snare": "Vine Snare Trap",
		"trap_pit": "Spiked Pit Trap",
		"hide_basic": "Cured Hide Armor",
		"hide_reinforced": "Reinforced Hide Armor",
		"hide_light": "Stalker's Hide Armor",
		"mammoth_hide": "Mammoth Plate Armor",
		"sabertooth_pelt": "Ember Sabertooth Armor",
		"wyrm_scale": "Lava Wyrm Scale Armor",
		"healing_poultice": "Healing Poultice (x3)",
		"strong_poultice": "Strong Poultice (x2)",
		"stamina_brew": "Stamina Brew (x3)",
		"fire_resist_tonic": "Fire Resist Tonic (x2)",
		"grappling_hook": "Grappling Hook",
		"climbing_claws": "Climbing Claws",
		"glider": "Glider",
		"campfire_improved": "Improved Campfire",
		"workbench": "Workbench",
		"signal_tower_part_1": "Tower Component: Base",
		"signal_tower_part_2": "Tower Component: Mid",
		"signal_tower_part_3": "Tower Component: Beacon"
	}
	return names.get(result, result.replace("_", " ").capitalize())

func _get_recipe_tooltip(recipe: Dictionary) -> String:
	var ingredients = recipe.get("ingredients", {})
	var lines = ["Ingredients:"]
	for item_id in ingredients:
		var have = GameManager.inventory.get(item_id, 0)
		var need = ingredients[item_id]
		var name = item_id.replace("_", " ").capitalize()
		lines.append("  %s: %d/%d" % [name, have, need])
	return "\n".join(lines)

func _on_recipe_selected(recipe: Dictionary) -> void:
	selected_recipe = recipe
	detail_name.text = _get_recipe_display_name(recipe)
	detail_desc.text = "Craft at %s" % recipe.get("station", "campfire").capitalize()
	
	# Clear ingredients
	for child in ingredients_list.get_children():
		child.queue_free()
	
	var ingredients = recipe.get("ingredients", {})
	var all_satisfied = true
	for item_id in ingredients:
		var have = GameManager.inventory.get(item_id, 0)
		var need = ingredients[item_id]
		var name = item_id.replace("_", " ").capitalize()
		
		var hbox = HBoxContainer.new()
		var lbl = Label.new()
		lbl.text = "%s: %d/%d" % [name, have, need]
		lbl.custom_font_sizes/font_size = 14
		if have < need:
			lbl.add_theme_color_override("font_color", Color(1, 0.4, 0.4))
			all_satisfied = false
		else:
			lbl.add_theme_color_override("font_color", Color(0.4, 1, 0.5))
		hbox.add_child(lbl)
		ingredients_list.add_child(hbox)
	
	var time = recipe.get("craft_time", 5.0)
	craft_time.text = "Craft time: %.1fs" % time
	
	craft_btn.disabled = not all_satisfied

func _on_craft() -> void:
	if not selected_recipe:
		return
	
	var result = CraftingSystem.craft_item(selected_recipe, GameManager.inventory)
	if result.success:
		AudioManager.play_sfx(preload("res://resources/audio/sfx/craft.wav"))
		SignalBus.item_crafted.emit(result.result, result.amount)
		GameManager.record_craft(result.result)
		GameManager.add_to_inventory(result.result, result.amount)
		SignalBus.hud_show_notification.emit("Crafted %s!" % _get_recipe_display_name(selected_recipe), 2.0, "success")
		
		# Refresh
		_populate_recipe_list()
		_on_recipe_selected(selected_recipe)
	else:
		AudioManager.play_sfx(preload("res://resources/audio/sfx/ui_error.wav"))
		SignalBus.hud_show_notification.emit("Cannot craft: missing ingredients", 2.0, "error")

func _on_visibility_changed() -> void:
	if visible:
		close_btn.grab_focus()
		InputManager.set_mouse_mode(InputManager.MOUSE_MODE_VISIBLE)
	else:
		InputManager.set_mouse_mode(InputManager.MOUSE_MODE_CAPTURED)