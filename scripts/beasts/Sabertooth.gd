extends "res://scripts/beasts/BeastBase.gd"

class_name Sabertooth

func _ready() -> void:
	super._ready()
	initialize("sabertooth", get_meta("region", ""))

func _execute_attack(attack: String, attack_data: Dictionary) -> void:
	super._execute_attack(attack, attack_data)
	
	if attack == "pounce":
		# Ember trail
		_create_ember_trail()
	elif attack == "rend":
		# Multi-hit
		var tween = create_tween()
		for i in range(2):
			tween.tween_callback(Callable(self, "_execute_rend_hit").bind(attack_data)).set_delay((i + 1) * 0.3)

func _execute_rend_hit(attack_data: Dictionary) -> void:
	if target and is_instance_valid(target):
		var hit_point = global_position + global_transform.basis.z * 2.5 + Vector3(0, 1, 0)
		var hit_normal = -global_transform.basis.z
		if target.has_method("take_damage"):
			var result = target.take_damage(attack_data.get("damage", 15), hit_point, hit_normal, attack_data)
			CombatSystem.apply_hit_reaction(target, result, hit_point, hit_normal)

func _create_ember_trail() -> void:
	%EmberParticles.emitting = true
	%EmberParticles.restart()

func _behavior_investigate(delta: float) -> void:
	# Stalk silently
	super._behavior_investigate(delta)
	
	# Move more quietly when stalking
	if alert_level < 0.5:
		move_speed = 3.0  # Slower, quieter
	else:
		move_speed = 7.0

func _become_enraged() -> void:
	super._become_enraged()
	
	# Constant ember effect
	%EmberParticles.emitting = true
	%EmberParticles.one_shot = false