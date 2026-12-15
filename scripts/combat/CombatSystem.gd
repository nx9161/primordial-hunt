extends RefCounted

class_name CombatSystem

## Hitbox/Hurtbox system
static func create_hitbox(owner: Node, shape: Shape3D, transform: Transform3D, layer: int = 1, mask: int = 2) -> Area3D:
	var hitbox = Area3D.new()
	hitbox.name = "Hitbox"
	var collision = CollisionShape3D.new()
	collision.shape = shape
	collision.transform = transform
	hitbox.add_child(collision)
	hitbox.collision_layer = layer
	hitbox.collision_mask = mask
	hitbox.monitorable = false
	hitbox.monitoring = true
	owner.add_child(hitbox)
	return hitbox

static func create_hurtbox(owner: Node, shape: Shape3D, transform: Transform3D, layer: int = 2, mask: int = 1) -> Area3D:
	var hurtbox = Area3D.new()
	hurtbox.name = "Hurtbox"
	var collision = CollisionShape3D.new()
	collision.shape = shape
	collision.transform = transform
	hurtbox.add_child(collision)
	hurtbox.collision_layer = layer
	hurtbox.collision_mask = mask
	hurtbox.monitorable = true
	hurtbox.monitoring = false
	owner.add_child(hurtbox)
	return hurtbox

## Damage calculation
static func calculate_damage(base_damage: float, attacker_stats: Dictionary, defender_stats: Dictionary, hit_location: String, attack_type: String) -> Dictionary:
	var damage = base_damage
	var is_critical = false
	var is_weak_point = false
	var poise_damage = 0
	var status_effects = []
	
	# Attacker modifiers
	damage *= attacker_stats.get("damage_multiplier", 1.0)
	damage += attacker_stats.get("flat_damage", 0)
	
	# Weak point multiplier
	var weak_points = defender_stats.get("weak_points", [])
	if hit_location in weak_points:
		is_weak_point = true
		damage *= 2.0
	
	# Critical chance
	var crit_chance = attacker_stats.get("crit_chance", 0.0)
	if randf() < crit_chance:
		is_critical = true
		damage *= 1.5
	
	# Defender resistances
	var resistances = defender_stats.get("resistances", {})
	var resist_type = _get_resistance_type(attack_type)
	if resist_type in resistances:
		damage *= resistances[resist_type]
	
	# Armor reduction
	var armor = defender_stats.get("armor", 0)
	damage = max(damage - armor, damage * 0.1)  # Minimum 10% damage
	
	# Poise damage
	poise_damage = attacker_stats.get("poise_damage", damage * 0.5)
	
	# Status effects
	if randf() < attacker_stats.get("bleed_chance", 0.0):
		status_effects.append({"type": "bleed", "damage_per_sec": damage * 0.1, "duration": 8.0})
	if randf() < attacker_stats.get("stun_chance", 0.0):
		status_effects.append({"type": "stun", "duration": 1.5})
	if randf() < attacker_stats.get("burn_chance", 0.0):
		status_effects.append({"type": "burn", "damage_per_sec": damage * 0.15, "duration": 5.0})
	
	return {
		"damage": max(damage, 1.0),
		"is_critical": is_critical,
		"is_weak_point": is_weak_point,
		"poise_damage": poise_damage,
		"status_effects": status_effects,
		"knockback": attacker_stats.get("knockback", 0.0)
	}

static func _get_resistance_type(attack_type: String) -> String:
	match attack_type:
		"fire", "magma", "burn": return "fire"
		"bleed", "rend": return "bleed"
		"impact", "blunt", "club", "stomp": return "impact"
		"pierce", "thrust", "bite": return "pierce"
		_: return "physical"

## Hit reaction
static func apply_hit_reaction(target: Node, hit_data: Dictionary, hit_point: Vector3, hit_normal: Vector3) -> void:
	if not target.has_method("_on_hit"):
		return
	
	var knockback = hit_data.get("knockback", 0.0)
	var poise_damage = hit_data.get("poise_damage", 0.0)
	var is_weak_point = hit_data.get("is_weak_point", false)
	var is_critical = hit_data.get("is_critical", false)
	
	target._on_hit(hit_data, hit_point, hit_normal, knockback, poise_damage, is_weak_point, is_critical)

## Screen shake
static func request_screen_shake(intensity: float, duration: float = 0.3, frequency: float = 20.0) -> void:
	SignalBus.emit_signal("screen_shake_requested", intensity, duration, frequency)

## Hit pause (hit stop)
static func request_hit_pause(duration: float = 0.05) -> void:
	SignalBus.emit_signal("hit_pause_requested", duration)

## Directional damage indicator
static func show_damage_indicator(source_position: Vector3, damage: float, is_critical: bool = false, is_weak_point: bool = false) -> void:
	SignalBus.emit_signal("damage_indicator_requested", source_position, damage, is_critical, is_weak_point)

## Blood/particle effects
static func spawn_hit_effect(effect_type: String, position: Vector3, normal: Vector3, scale: float = 1.0) -> void:
	SignalBus.emit_signal("hit_effect_requested", effect_type, position, normal, scale)

## Parry/block check
static func check_parry(attacker: Node, defender: Node, attack_data: Dictionary) -> bool:
	if not defender.has_method("can_parry") or not defender.can_parry():
		return false
	
	var parry_window = defender.get_parry_window()
	var attack_tell_time = attack_data.get("tell_time", 0.0)
	
	# Simplified: if defender is in parry state and attack is parriable
	if attack_data.get("parriable", true) and defender.is_parrying():
		var timing = abs(defender.get_parry_timer() - attack_tell_time)
		if timing < parry_window:
			SignalBus.emit_signal("attack_parried", attacker, defender)
			return true
	return false

static func check_block(attacker: Node, defender: Node, attack_data: Dictionary) -> bool:
	if not defender.has_method("can_block") or not defender.can_block():
		return false
	
	if defender.is_blocking() and attack_data.get("blockable", true):
		var block_strength = defender.get_block_strength()
		var attack_poise = attack_data.get("poise_damage", 0)
		
		if block_strength >= attack_poise:
			SignalBus.emit_signal("attack_blocked", defender, attack_data.get("damage", 0))
			return true
		else:
			# Guard break
			defender.guard_break()
	return false