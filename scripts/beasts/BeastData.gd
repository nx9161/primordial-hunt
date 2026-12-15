extends Resource

class_name BeastData

@export var beast_id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var tier: int = 1
@export var base_health: float = 100.0
@export var base_stamina: float = 100.0
@export var speed: float = 5.0
@export var turn_speed: float = 5.0
@export var base_damage: float = 10.0
@export var poise: float = 50.0
@export var weak_points: Array[String] = []
@export var resistances: Dictionary = {}
@export var behaviors: Array[String] = []
@export var tells: Dictionary = {}
@export var enraged_threshold: float = 0.3
@export var enraged_modifiers: Dictionary = {}
@export var escape_health_threshold: float = 0.15
@export var loot_table: Array[Dictionary] = []
@export var tracking_signs: Array[Dictionary] = []
@export var animations: Array[String] = []
@export var size: String = "medium"
@export var mass: float = 100.0
@export var behavior_type: int = 0  # BeastAI.BehaviorType

## Runtime
var current_health: float = 100.0
var current_stamina: float = 100.0
var is_enraged: bool = false
var current_state: int = 0  # BeastAI.BeastState

func _init(id: String = "", data: Dictionary = {}) -> void:
	beast_id = id
	if data:
		display_name = data.get("display_name", "")
		description = data.get("description", "")
		tier = data.get("tier", 1)
		base_health = data.get("health", 100.0)
		base_stamina = data.get("stamina", 100.0)
		speed = data.get("speed", 5.0)
		turn_speed = data.get("turn_speed", 5.0)
		base_damage = data.get("damage", 10.0)
		poise = data.get("poise", 50.0)
		weak_points = data.get("weak_points", [])
		resistances = data.get("resistances", {})
		behaviors = data.get("behaviors", [])
		tells = data.get("tells", {})
		enraged_threshold = data.get("enraged_threshold", 0.3)
		enraged_modifiers = data.get("enraged_modifiers", {})
		escape_health_threshold = data.get("escape_health_threshold", 0.15)
		loot_table = data.get("loot_table", [])
		tracking_signs = data.get("tracking_signs", [])
		animations = data.get("animations", [])
		size = data.get("size", "medium")
		mass = data.get("mass", 100.0)
	
	current_health = base_health
	current_stamina = base_stamina

func get_health_ratio() -> float:
	return current_health / base_health

func get_stamina_ratio() -> float:
	return current_stamina / base_stamina

func take_damage(amount: float, hit_location: String = "") -> Dictionary:
	var actual_damage = amount
	
	# Weak point check
	if hit_location in weak_points:
		actual_damage *= 2.0
	
	current_health = max(current_health - actual_damage, 0.0)
	
	# Check enrage
	if not is_enraged and get_health_ratio() <= enraged_threshold:
		become_enraged()
	
	# Check flee
	var should_flee = current_health <= base_health * escape_health_threshold
	
	return {
		"damage_dealt": actual_damage,
		"current_health": current_health,
		"health_ratio": get_health_ratio(),
		"is_enraged": is_enraged,
		"should_flee": should_flee,
		"is_dead": current_health <= 0.0,
		"hit_weak_point": hit_location in weak_points
	}

func become_enraged() -> void:
	is_enraged = true
	# Apply enraged modifiers
	if "speed" in enraged_modifiers:
		speed *= enraged_modifiers["speed"]
	if "damage" in enraged_modifiers:
		base_damage *= enraged_modifiers["damage"]
	if "poise" in enraged_modifiers:
		poise *= enraged_modifiers["poise"]

func generate_loot() -> Array[Dictionary]:
	var loot = []
	for entry in loot_table:
		if randf() < entry.get("chance", 1.0):
			var amount = randi_range(entry.get("min", 1), entry.get("max", 1))
			loot.append({"item": entry["item"], "amount": amount})
	return loot

func get_tracking_signs() -> Array[Dictionary]:
	return tracking_signs.duplicate(true)

func get_attack_data(attack_name: String) -> Dictionary:
	# Return attack-specific data from beast definition
	var attacks = {
		"raptor": {
			"bite": {"damage": 15, "reach": 2.0, "poise_damage": 10, "tell_time": 0.4, "type": "pierce"},
			"pounce": {"damage": 25, "reach": 4.0, "poise_damage": 20, "tell_time": 0.6, "type": "impact", "knockback": 5.0},
			"flank": {"damage": 18, "reach": 2.5, "poise_damage": 12, "tell_time": 0.3, "type": "slash", "bleed_chance": 0.3}
		},
		"mammoth": {
			"charge": {"damage": 60, "reach": 6.0, "poise_damage": 80, "tell_time": 1.0, "type": "impact", "knockback": 15.0},
			"trunk_sweep": {"damage": 40, "reach": 5.0, "poise_damage": 50, "tell_time": 0.7, "type": "impact", "knockback": 10.0, "arc": 120},
			"stomp": {"damage": 50, "reach": 3.0, "poise_damage": 60, "tell_time": 0.8, "type": "impact", "knockback": 8.0, "area": 4.0}
		},
		"sabertooth": {
			"pounce": {"damage": 45, "reach": 5.0, "poise_damage": 40, "tell_time": 0.5, "type": "impact", "knockback": 8.0},
			"rend": {"damage": 35, "reach": 2.5, "poise_damage": 25, "tell_time": 0.4, "type": "slash", "bleed_chance": 0.5, "hits": 3},
			"ambush": {"damage": 55, "reach": 6.0, "poise_damage": 50, "tell_time": 0.3, "type": "pierce", "crit_chance": 0.4}
		},
		"lava_wyrm": {
			"erupt": {"damage": 80, "reach": 8.0, "poise_damage": 100, "tell_time": 1.5, "type": "fire", "knockback": 12.0, "area": 6.0},
			"bite": {"damage": 70, "reach": 4.0, "poise_damage": 60, "tell_time": 0.6, "type": "pierce", "burn_chance": 0.6},
			"drag": {"damage": 40, "reach": 10.0, "poise_damage": 80, "tell_time": 0.8, "type": "impact", "pull": true},
			"magma_spray": {"damage": 30, "reach": 12.0, "poise_damage": 20, "tell_time": 0.5, "type": "fire", "burn_chance": 0.8, "projectiles": 5}
		},
		"ashen_stag": {
			"charge": {"damage": 25, "reach": 4.0, "poise_damage": 30, "tell_time": 0.5, "type": "impact", "knockback": 6.0},
			"stomp": {"damage": 20, "reach": 2.0, "poise_damage": 25, "tell_time": 0.4, "type": "impact", "area": 3.0},
			"antler_gore": {"damage": 30, "reach": 3.0, "poise_damage": 35, "tell_time": 0.4, "type": "pierce", "bleed_chance": 0.4}
		}
	}
	
	return attacks.get(beast_id, {}).get(attack_name, {"damage": base_damage, "reach": 2.0, "poise_damage": 10, "tell_time": 0.5, "type": "physical"})