extends RefCounted

class_name ProgressionManager

## Skill tree nodes
const SKILLS = {
	"tracking": {
		"name": "Tracker's Eye",
		"description": "Improve track detection and information.",
		"max_level": 5,
		"costs": [1, 2, 3, 4, 5],
		"effects": [
			"Tracks visible 20% further",
			"Track freshness visible",
			"Beast type identifiable from tracks",
			"Track age precise to 30 minutes",
			"Predict beast movement from tracks"
		],
		"requirements": {}
	},
	"stealth": {
		"name": "Silent Stalker",
		"description": "Move unseen, strike unheard.",
		"max_level": 5,
		"costs": [1, 2, 3, 4, 5],
		"effects": [
			"Crouch movement 20% faster",
			"Reduced detection range 25%",
			"Silent dodge rolls",
			"Backstab damage +50%",
			"Near-invisible in tall grass"
		],
		"requirements": {}
	},
	"combat": {
		"name": "Hunter's Prowess",
		"description": "Master the art of the hunt.",
		"max_level": 5,
		"costs": [1, 2, 3, 4, 5],
		"effects": [
			"Light attack speed +10%",
			"Heavy attack poise damage +20%",
			"Perfect dodge window +50ms",
			"Charge attacks 25% faster",
			"Critical hit chance +5%"
		],
		"requirements": {}
	},
	"survival": {
		"name": "Islander's Resilience",
		"description": "Endure the island's hardships.",
		"max_level": 5,
		"costs": [1, 2, 3, 4, 5],
		"effects": [
			"Health +20, Stamina +15",
			"Hunger decays 20% slower",
			"Healing items 25% more effective",
			"Fire/heat resistance +15%",
			"Immunity to environmental hazards"
		],
		"requirements": {}
	},
	"crafting": {
		"name": "Artisan's Touch",
		"description": "Craft superior gear from meager scraps.",
		"max_level": 5,
		"costs": [1, 2, 3, 4, 5],
		"effects": [
			"Crafting time -15%",
			"Material cost -10%",
			"Repair efficiency +50%",
			"Chance for bonus output 10%",
			"Unlock masterwork variants"
		],
		"requirements": {}
	},
	"traversal": {
		"name": "Pathfinder",
		"description": "No peak unconquered, no depth unreached.",
		"max_level": 5,
		"costs": [1, 2, 3, 4, 5],
		"effects": [
			"Climbing speed +20%",
			"Fall damage -30%",
			"Stamina cost for sprint -15%",
			"Glider handling improved",
			"Grappling hook range doubled"
		],
		"requirements": {"tool": "grappling_hook"}
	}
}

static func get_skill_info(skill_id: String) -> Dictionary:
	return SKILLS.get(skill_id, {})

static func get_all_skills() -> Array[String]:
	return SKILLS.keys()

static func can_unlock_skill(skill_id: String, current_skills: Dictionary, skill_points: int) -> Dictionary:
	var skill = SKILLS.get(skill_id)
	if not skill:
		return {"can_unlock": false, "reason": "Unknown skill"}
	
	var current_level = current_skills.get(skill_id, 0)
	if current_level >= skill.max_level:
		return {"can_unlock": false, "reason": "Max level reached"}
	
	var next_cost = skill.costs[current_level]
	if skill_points < next_cost:
		return {"can_unlock": false, "reason": "Not enough skill points", "cost": next_cost}
	
	# Check requirements
	var reqs = skill.requirements
	if "tool" in reqs:
		var tools = current_skills.get("tools_unlocked", [])
		if reqs["tool"] not in tools:
			return {"can_unlock": false, "reason": "Requires %s" % reqs["tool"]}
	
	return {"can_unlock": true, "cost": next_cost, "next_level": current_level + 1}

static func unlock_skill(skill_id: String, current_skills: Dictionary, skill_points: int) -> Dictionary:
	var check = can_unlock_skill(skill_id, current_skills, skill_points)
	if not check.can_unlock:
		return {"success": false, "reason": check.reason}
	
	var new_skills = current_skills.duplicate(true)
	var new_level = check.next_level
	new_skills[skill_id] = new_level
	var new_points = skill_points - check.cost
	
	return {"success": true, "skills": new_skills, "skill_points": new_points, "new_level": new_level}

static func get_skill_effect(skill_id: String, level: int) -> String:
	var skill = SKILLS.get(skill_id)
	if not skill or level <= 0 or level > skill.max_level:
		return ""
	return skill.effects[level - 1]

static func calculate_xp_for_level(level: int) -> int:
	# Exponential curve: 100, 250, 500, 1000, 2000, 4000...
	return int(100 * pow(2, level - 1) * (1 + (level - 1) * 0.5))

static func get_level_from_xp(total_xp: int) -> int:
	var level = 1
	var xp_needed = 100
	var remaining_xp = total_xp
	
	while remaining_xp >= xp_needed:
		remaining_xp -= xp_needed
		level += 1
		xp_needed = calculate_xp_for_level(level)
	
	return level

static func get_xp_for_next_level(current_level: int) -> int:
	return calculate_xp_for_level(current_level)

static func award_xp(current_xp: int, amount: int) -> Dictionary:
	var new_xp = current_xp + amount
	var old_level = get_level_from_xp(current_xp)
	var new_level = get_level_from_xp(new_xp)
	var leveled_up = new_level > old_level
	var skill_points_gained = (new_level - old_level) * 2  # 2 points per level
	
	return {
		"new_xp": new_xp,
		"old_level": old_level,
		"new_level": new_level,
		"leveled_up": leveled_up,
		"skill_points_gained": skill_points_gained,
		"xp_to_next": get_xp_for_next_level(new_level) - (new_xp - _calc_total_xp(new_level))
	}

static func check_region_unlock(region_id: String, game_state: Dictionary) -> bool:
	var region_data = load("res://resources/data/region_data.tres")
	var region = region_data.regions.get(region_id, {})
	var requirements = region.get("unlock_requirements", {})
	
	for req_type in requirements:
		var req_value = requirements[req_type]
		match req_type:
			"discover":
				if req_value not in game_state.get("discovered_regions", []):
					return false
			"craft":
				if req_value not in game_state.get("crafted_items", {}):
					return false
			"hunt":
				if game_state.get("hunted_beasts", {}).get(req_value, 0) < 1:
					return false
			"reach":
				if req_value not in game_state.get("reached_locations", []):
					return false
	
	return true

static func get_next_objectives(game_state: Dictionary) -> Array[Dictionary]:
	var objectives = []
	var tower_progress = game_state.get("signal_tower_progress", 0.0)
	var discovered = game_state.get("discovered_regions", [])
	
	if tower_progress < 1.0:
		objectives.append({
			"id": "repair_tower",
			"title": "Repair the Signal Tower",
			"description": "Gather components to restore the ancient beacon",
			"progress": tower_progress,
			"type": "main"
		})
	
	if "jungle_ravines" not in discovered:
		objectives.append({
			"id": "explore_jungle",
			"title": "Explore the Jungle Ravines",
			"description": "Find your bearings and establish a camp",
			"progress": 0.0,
			"type": "exploration"
		})
	
	# Add hunt objectives for undiscovered beasts
	var hunted = game_state.get("hunted_beasts", {})
	var beast_data = load("res://resources/data/beast_data.tres")
	for beast_id in beast_data.beasts:
		if beast_id not in hunted:
			var beast = beast_data.beasts[beast_id]
			objectives.append({
				"id": "hunt_%s" % beast_id,
				"title": "Hunt the %s" % beast.display_name,
				"description": beast.description,
				"progress": 0.0,
				"type": "hunt",
				"beast_id": beast_id
			})
	
	return objectives

static func _calc_total_xp(max_level: int) -> int:
	var total = 0
	for i in range(1, max_level + 1):
		total += calculate_xp_for_level(i)
	return total