extends "res://scripts/beasts/BeastBase.gd"

class_name Raptor

func _ready() -> void:
	super._ready()
	initialize("raptor", get_meta("region", ""))

func _execute_attack(attack: String, attack_data: Dictionary) -> void:
	super._execute_attack(attack, attack_data)
	
	# Raptor-specific: chance to pounce again
	if attack == "pounce" and randf() < 0.3 and current_stamina > 30:
		current_stamina -= 30
		var tween = create_tween()
		tween.tween_callback(Callable(self, "_execute_attack").bind("pounce", attack_data)).set_delay(0.5)

func _behavior_chase(delta: float) -> void:
	# Flanking behavior
	super._behavior_chase(delta)
	
	if target and randf() < 0.02:
		# Try to flank
		var flank_pos = target.global_position + (target.global_transform.basis.x * randf_range(-3, 3))
		flank_pos.y = global_position.y
		_turn_towards(flank_pos, delta)