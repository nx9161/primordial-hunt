extends Resource

class_name WeaponData

@export var weapon_id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var weapon_type: String = ""  # spear, club, thrown, trap
@export var tier: int = 1
@export var base_damage: float = 10.0
@export var reach: float = 2.0
@export var attack_speed: float = 1.0
@export var stamina_cost_light: float = 10.0
@export var stamina_cost_heavy: float = 25.0
@export var charge_time: float = 1.5
@export var knockback: float = 2.0
@export var poise_damage: float = 10.0
@export var bleed_chance: float = 0.0
@export var stun_chance: float = 0.0
@export var burn_chance: float = 0.0
@export var crit_chance: float = 0.0
@export var durability: int = 100
@export var max_ammo: int = 0  # For thrown weapons
@export var crafting_cost: Dictionary = {}
@export var upgrades: Array[String] = []
@export var skills: Array[String] = []
@export var animation_set: String = ""

## Runtime state
var current_durability: int = 100
var current_ammo: int = 0
var level: int = 1

func _init(id: String = "", data: Dictionary = {}) -> void:
	weapon_id = id
	if data:
		display_name = data.get("display_name", "")
		description = data.get("description", "")
		weapon_type = data.get("type", "")
		tier = data.get("tier", 1)
		base_damage = data.get("damage", 10.0)
		reach = data.get("reach", 2.0)
		attack_speed = data.get("attack_speed", 1.0)
		stamina_cost_light = data.get("stamina_cost_light", 10.0)
		stamina_cost_heavy = data.get("stamina_cost_heavy", 25.0)
		charge_time = data.get("charge_time", 1.5)
		knockback = data.get("knockback", 2.0)
		poise_damage = data.get("poise_damage", 10.0)
		bleed_chance = data.get("bleed_chance", 0.0)
		stun_chance = data.get("stun_chance", 0.0)
		durability = data.get("durability", 100)
		max_ammo = data.get("max_ammo", 0)
		crafting_cost = data.get("crafting_cost", {})
		upgrades = data.get("upgrades", [])
		skills = data.get("skills", [])
		animation_set = data.get("animation_set", "")
	current_durability = durability
	current_ammo = max_ammo

func get_attack_data(attack_type: String, charge_level: float = 0.0) -> Dictionary:
	var damage_mult = 1.0
	var poise_mult = 1.0
	var reach_mult = 1.0
	var speed_mult = 1.0
	
	match attack_type:
		"light":
			damage_mult = 1.0
			poise_mult = 1.0
			speed_mult = 1.0
		"heavy":
			damage_mult = 1.8
			poise_mult = 2.0
			speed_mult = 0.6
		"charged":
			damage_mult = 1.0 + charge_level * 1.5
			poise_mult = 1.0 + charge_level * 2.5
			reach_mult = 1.0 + charge_level * 0.3
			speed_mult = 0.4
		"throw":
			damage_mult = 1.2
			poise_mult = 0.5
			speed_mult = 1.5
		_:
			pass
	
	return {
		"weapon_id": weapon_id,
		"weapon_type": weapon_type,
		"attack_type": attack_type,
		"damage": base_damage * damage_mult,
		"reach": reach * reach_mult,
		"poise_damage": poise_damage * poise_mult,
		"knockback": knockback,
		"bleed_chance": bleed_chance,
		"stun_chance": stun_chance,
		"burn_chance": burn_chance,
		"crit_chance": crit_chance,
		"speed_mult": speed_mult,
		"parriable": weapon_type != "trap",
		"blockable": weapon_type != "trap",
		"tell_time": 0.3 * speed_mult
	}

func use_durability(amount: int = 1) -> bool:
	current_durability = max(current_durability - amount, 0)
	return current_durability > 0

func use_ammo(amount: int = 1) -> bool:
	if max_ammo <= 0:
		return true  # Melee weapons don't use ammo
	current_ammo = max(current_ammo - amount, 0)
	return current_ammo > 0

func refill_ammo() -> void:
	current_ammo = max_ammo

func repair(amount: int = 100) -> void:
	current_durability = min(current_durability + amount, durability)

func is_broken() -> bool:
	return current_durability <= 0

func can_attack() -> bool:
	if is_broken():
		return false
	if max_ammo > 0 and current_ammo <= 0:
		return false
	return true