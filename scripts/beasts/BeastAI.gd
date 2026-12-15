extends RefCounted

class_name BeastAI

## Beast states
enum BeastState {
	IDLE,
	PATROL,
	GRAZE,
	SLEEP,
	ALERT,
	INVESTIGATE,
	CHASE,
	ATTACK,
	STAGGER,
	FLEE,
	EAT,
	DRINK,
	ENRAGED,
	DEATH
}

## Behavior types
enum BehaviorType {
	PASSIVE,
	TERRITORIAL,
	PACK_HUNTER,
	AMBUSH,
	STALKER,
	HERD,
	APEX
}

## State transition weights (state -> {next_state: weight})
static var state_transitions: Dictionary = {
	BeastState.IDLE: {BeastState.PATROL: 0.3, BeastState.GRAZE: 0.3, BeastState.SLEEP: 0.2, BeastState.ALERT: 0.2},
	BeastState.PATROL: {BeastState.IDLE: 0.4, BeastState.INVESTIGATE: 0.3, BeastState.ALERT: 0.2, BeastState.CHASE: 0.1},
	BeastState.GRAZE: {BeastState.IDLE: 0.5, BeastState.ALERT: 0.3, BeastState.FLEE: 0.2},
	BeastState.SLEEP: {BeastState.IDLE: 0.6, BeastState.ALERT: 0.4},
	BeastState.ALERT: {BeastState.INVESTIGATE: 0.4, BeastState.CHASE: 0.3, BeastState.FLEE: 0.2, BeastState.ATTACK: 0.1},
	BeastState.INVESTIGATE: {BeastState.IDLE: 0.4, BeastState.ALERT: 0.3, BeastState.CHASE: 0.2, BeastState.ATTACK: 0.1},
	BeastState.CHASE: {BeastState.ATTACK: 0.5, BeastState.FLEE: 0.2, BeastState.ALERT: 0.2, BeastState.IDLE: 0.1},
	BeastState.ATTACK: {BeastState.CHASE: 0.4, BeastState.STAGGER: 0.2, BeastState.FLEE: 0.1, BeastState.ENRAGED: 0.1, BeastState.IDLE: 0.2},
	BeastState.STAGGER: {BeastState.IDLE: 0.5, BeastState.FLEE: 0.2, BeastState.ENRAGED: 0.2, BeastState.ATTACK: 0.1},
	BeastState.FLEE: {BeastState.IDLE: 0.6, BeastState.ALERT: 0.4},
	BeastState.ENRAGED: {BeastState.ATTACK: 0.6, BeastState.CHASE: 0.3, BeastState.FLEE: 0.1},
	BeastState.EAT: {BeastState.IDLE: 0.7, BeastState.ALERT: 0.3},
	BeastState.DRINK: {BeastState.IDLE: 0.7, BeastState.ALERT: 0.3}
}

static func get_next_state(current_state: BeastState, context: Dictionary) -> BeastState:
	var transitions = state_transitions.get(current_state, {})
	if transitions.is_empty():
		return current_state
	
	var modified_weights = transitions.duplicate(true)
	
	var health_ratio = context.get("health_ratio", 1.0)
	if health_ratio < 0.3:
		modified_weights[BeastState.FLEE] = modified_weights.get(BeastState.FLEE, 0.0) + 0.5
		modified_weights[BeastState.ENRAGED] = modified_weights.get(BeastState.ENRAGED, 0.0) + 0.3
	elif health_ratio < 0.6:
		modified_weights[BeastState.ENRAGED] = modified_weights.get(BeastState.ENRAGED, 0.0) + 0.2
	
	var target_distance = context.get("target_distance", 100.0)
	if target_distance < 3.0:
		modified_weights[BeastState.ATTACK] = modified_weights.get(BeastState.ATTACK, 0.0) + 0.4
	elif target_distance < 10.0:
		modified_weights[BeastState.CHASE] = modified_weights.get(BeastState.CHASE, 0.0) + 0.3
	
	var stamina_ratio = context.get("stamina_ratio", 1.0)
	if stamina_ratio < 0.3:
		modified_weights[BeastState.IDLE] = modified_weights.get(BeastState.IDLE, 0.0) + 0.3
		modified_weights[BeastState.FLEE] = modified_weights.get(BeastState.FLEE, 0.0) + 0.2
	
	var pack_count = context.get("pack_count", 0)
	if pack_count > 2:
		modified_weights[BeastState.CHASE] = modified_weights.get(BeastState.CHASE, 0.0) + 0.2
		modified_weights[BeastState.ATTACK] = modified_weights.get(BeastState.ATTACK, 0.0) + 0.2
	elif pack_count == 0 and context.get("behavior_type") == BehaviorType.PACK_HUNTER:
		modified_weights[BeastState.FLEE] = modified_weights.get(BeastState.FLEE, 0.0) + 0.4
	
	if context.get("is_enraged", false):
		modified_weights[BeastState.ENRAGED] = modified_weights.get(BeastState.ENRAGED, 0.0) + 1.0
	
	var total_weight = 0.0
	for weight in modified_weights.values():
		total_weight += weight
	
	var roll = randf() * total_weight
	var accum = 0.0
	for state in modified_weights:
		accum += modified_weights[state]
		if roll <= accum:
			return state
	
	return current_state

static func select_attack(beast_data: Dictionary, context: Dictionary) -> String:
	var attacks = beast_data.get("attacks", ["bite"])
	var weights = beast_data.get("attack_weights", {})
	
	if weights.is_empty():
		for attack in attacks:
			weights[attack] = 1.0
	
	var target_distance = context.get("target_distance", 5.0)
	var health_ratio = context.get("health_ratio", 1.0)
	var is_enraged = context.get("is_enraged", false)
	
	if target_distance > 5.0 and "charge" in attacks:
		weights["charge"] = weights.get("charge", 1.0) * 2.0
	if target_distance < 2.0 and "bite" in attacks:
		weights["bite"] = weights.get("bite", 1.0) * 1.5
	if is_enraged and "enraged_slam" in attacks:
		weights["enraged_slam"] = weights.get("enraged_slam", 1.0) * 3.0
	
	var total = 0.0
	for w in weights.values():
		total += w
	var roll = randf() * total
	var accum = 0.0
	for attack in weights:
		accum += weights[attack]
		if roll <= accum:
			return attack
	
	return attacks[0]

static func calculate_flee_direction(beast_position: Vector3, threat_positions: Array[Vector3], terrain_data: Dictionary) -> Vector3:
	var avg_threat = Vector3.ZERO
	for pos in threat_positions:
		avg_threat += (beast_position - pos).normalized()
	if threat_positions.size() > 0:
		avg_threat = avg_threat / threat_positions.size()
	
	var flee_dir = (avg_threat + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))).normalized()
	return flee_dir

static func get_tell_animation(beast_id: String, action: String) -> String:
	var tells = {
		"raptor": {
			"idle": "idle",
			"alert": "alert",
			"charge": "charge_tell",
			"bite": "bite_tell",
			"pounce": "pounce_tell",
			"flee": "flee_tell"
		},
		"mammoth": {
			"idle": "idle",
			"alert": "alert",
			"charge": "charge_tell",
			"trunk_sweep": "trunk_sweep_tell",
			"stomp": "stomp_tell",
			"enraged": "enraged_tell"
		},
		"sabertooth": {
			"idle": "idle",
			"stalk": "stalk",
			"alert": "alert",
			"pounce": "pounce_tell",
			"rend": "rend_tell",
			"enraged": "enraged_tell",
			"flee": "flee_tell"
		},
		"lava_wyrm": {
			"idle": "idle",
			"alert": "alert",
			"erupt": "erupt_tell",
			"bite": "bite_tell",
			"drag": "drag_tell",
			"enraged": "enraged_tell"
		},
		"ashen_stag": {
			"idle": "idle",
			"alert": "alert",
			"flee": "flee_tell",
			"charge": "charge_tell",
			"stomp": "stomp_tell",
			"enraged": "enraged_tell"
		}
	}
	
	return tells.get(beast_id, {}).get(action, "idle")