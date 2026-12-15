extends RefCounted

class_name CraftingSystem

## Crafting stations
enum StationType {
	CAMPFIRE,
	WORKBENCH
}

## Recipe categories
enum RecipeCategory {
	WEAPON,
	ARMOR_SET,
	AMMO,
	TRAP,
	CONSUMABLE,
	TOOL,
	UPGRADE,
	STRUCTURE,
	QUEST
}

static func can_craft(recipe: Dictionary, inventory: Dictionary, station_type: StationType, unlocked_recipes: Array[String]) -> Dictionary:
	var recipe_id = recipe.get("result", "")
	
	# Check if unlocked
	if not recipe.get("unlocked_by_default", false) and recipe_id not in unlocked_recipes:
		return {"can_craft": false, "reason": "Recipe not unlocked"}
	
	# Check station
	var required_station = recipe.get("station", "campfire")
	var has_station = false
	match required_station:
		"campfire": has_station = station_type == StationType.CAMPFIRE
		"workbench": has_station = station_type == StationType.WORKBENCH
		_: has_station = true
	
	if not has_station:
		return {"can_craft": false, "reason": "Requires %s" % required_station}
	
	# Check ingredients
	var ingredients = recipe.get("ingredients", {})
	var missing = []
	for item_id in ingredients:
		var required = ingredients[item_id]
		var have = inventory.get(item_id, 0)
		if have < required:
			missing.append({"item": item_id, "required": required, "have": have})
	
	if missing.size() > 0:
		return {"can_craft": false, "reason": "Missing ingredients", "missing": missing}
	
	return {"can_craft": true, "craft_time": recipe.get("craft_time", 5.0)}

static func craft_item(recipe: Dictionary, inventory: Dictionary) -> Dictionary:
	var result_id = recipe.get("result", "")
	var amount = recipe.get("amount", 1)
	var ingredients = recipe.get("ingredients", {})
	
	# Consume ingredients
	for item_id in ingredients:
		var required = ingredients[item_id]
		inventory[item_id] -= required
		if inventory[item_id] <= 0:
			inventory.erase(item_id)
	
	# Add result
	inventory[result_id] = inventory.get(result_id, 0) + amount
	
	return {
		"success": true,
		"result": result_id,
		"amount": amount,
		"craft_time": recipe.get("craft_time", 5.0),
		"category": recipe.get("category", "unknown")
	}

static func get_recipe_info(recipe: Dictionary, inventory: Dictionary, unlocked_recipes: Array[String]) -> Dictionary:
	var recipe_id = recipe.get("result", "")
	var ingredients = recipe.get("ingredients", {})
	
	var ingredient_info = []
	for item_id in ingredients:
		var required = ingredients[item_id]
		var have = inventory.get(item_id, 0)
		ingredient_info.append({
			"item": item_id,
			"required": required,
			"have": have,
			"satisfied": have >= required
		})
	
	var is_unlocked = recipe.get("unlocked_by_default", false) or recipe_id in unlocked_recipes
	var unlock_condition = recipe.get("unlock_condition", "")
	
	return {
		"id": recipe_id,
		"name": _get_display_name(recipe_id),
		"category": recipe.get("category", ""),
		"station": recipe.get("station", "campfire"),
		"craft_time": recipe.get("craft_time", 5.0),
		"ingredients": ingredient_info,
		"is_unlocked": is_unlocked,
		"unlock_condition": unlock_condition,
		"amount": recipe.get("amount", 1)
	}

static func _get_display_name(item_id: String) -> String:
	# Map item IDs to display names
	var names = {
		"spear_basic": "Fire-Hardened Spear",
		"spear_barbed": "Barbed Hunting Spear",
		"spear_long": "Longhaft Spear",
		"club_basic": "Volcanic Rock Club",
		"club_spiked": "Spiked War Club",
		"stone_basic": "Throwing Stones",
		"trap_snare": "Vine Snare Trap",
		"trap_pit": "Spiked Pit Trap",
		"hide_basic": "Cured Hide Armor",
		"hide_reinforced": "Reinforced Hide Armor",
		"hide_light": "Stalker's Hide Armor",
		"mammoth_hide": "Mammoth Plate Armor",
		"sabertooth_pelt": "Ember Sabertooth Armor",
		"wyrm_scale": "Lava Wyrm Scale Armor",
		"healing_poultice": "Healing Poultice",
		"strong_poultice": "Strong Poultice",
		"stamina_brew": "Stamina Brew",
		"fire_resist_tonic": "Fire Resist Tonic",
		"grappling_hook": "Grappling Hook",
		"climbing_claws": "Climbing Claws",
		"glider": "Glider",
		"campfire_improved": "Improved Campfire",
		"workbench": "Workbench",
		"signal_tower_part_1": "Tower Component: Base",
		"signal_tower_part_2": "Tower Component: Mid",
		"signal_tower_part_3": "Tower Component: Beacon"
	}
	return names.get(item_id, item_id.replace("_", " ").capitalize())

static func get_recipes_by_category(recipes: Array[Dictionary], category: RecipeCategory, unlocked_only: bool = false, unlocked_recipes: Array[String] = []) -> Array[Dictionary]:
	var filtered = []
	var category_str = _category_to_string(category)
	
	for recipe in recipes:
		if recipe.get("category", "") == category_str:
			if unlocked_only and not recipe.get("unlocked_by_default", false) and recipe.get("result", "") not in unlocked_recipes:
				continue
			filtered.append(recipe)
	
	return filtered

static func _category_to_string(category: RecipeCategory) -> String:
	match category:
		RecipeCategory.WEAPON: return "weapon"
		RecipeCategory.ARMOR_SET: return "armor_set"
		RecipeCategory.AMMO: return "ammo"
		RecipeCategory.TRAP: return "trap"
		RecipeCategory.CONSUMABLE: return "consumable"
		RecipeCategory.TOOL: return "tool"
		RecipeCategory.UPGRADE: return "upgrade"
		RecipeCategory.STRUCTURE: return "structure"
		RecipeCategory.QUEST: return "quest"
		_: return ""

static func get_crafting_xp(recipe: Dictionary) -> int:
	var base_xp = 10
	var tier = 1
	# Estimate tier from result
	var result = recipe.get("result", "")
	if "tier" in result or result in ["mammoth_hide", "sabertooth_pelt", "wyrm_scale"]:
		tier = 3
	elif "reinforced" in result or "light" in result or "spiked" in result or "long" in result:
		tier = 2
	
	return base_xp * tier

static func check_unlock_condition(condition: String, game_state: Dictionary) -> bool:
	if condition.is_empty():
		return true
	
	# Parse condition
	# Format: "hunt_raptor_3", "discover_caldera", "craft_poultice_10", etc.
	var parts = condition.split("_")
	if parts.size() < 2:
		return false
	
	var action = parts[0]
	var target = parts[1]
	var count = 1
	if parts.size() > 2:
		count = parts[2].to_int()
	
	match action:
		"hunt":
			var hunted = game_state.get("hunted_beasts", {})
			return hunted.get(target, 0) >= count
		"discover":
			var discovered = game_state.get("discovered_regions", [])
			return target in discovered
		"craft":
			var crafted = game_state.get("crafted_items", {})
			return crafted.get(target, 0) >= count
		"reach":
			var reached = game_state.get("reached_locations", [])
			return target in reached
		"complete":
			var completed = game_state.get("completed_quests", [])
			return target in completed
	
	return false