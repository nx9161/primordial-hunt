extends "res://scripts/beasts/BeastBase.gd"

class_name AshenStag

func _ready() -> void:
	super._ready()
	initialize("ashen_stag", get_meta("region", ""))

func _execute_attack(attack: String, attack_data: Dictionary) -> void:
	super._execute_attack(attack, attack_data)
	
	if attack == "charge" and is_enraged:
		# Fire antlers
		_create_fire_trail()

func _create_fire_trail() -> void:
	particles.emitting = true
	particles.restart()
	
	# Leave fire trail
	var tween = create_tween()
	for i in range(5):
		tween.tween_callback(_spawn_fire_patch).set_delay(i * 0.2)

func _spawn_fire_patch() -> void:
	# Would spawn fire hazard - simplified
	pass

func _behavior_flee(delta: float) -> void:
	# Herd flees together
	super._behavior_flee(delta)
	
	# Signal herd
	for body in detection_area.get_overlapping_bodies():
		if body != self and body.has_meta("beast_id") and body.get_meta("beast_id") == "ashen_stag":
			if body.has_method("_signal_herd_flee"):
				body._signal_herd_flee()

func _signal_herd_flee() -> void:
	if current_state != 9:  # Not already fleeing
		_set_state(9)
		SignalBus.beast_fleeing.emit(self)

func _become_enraged() -> void:
	super._become_enraged()
	
	# Antlers ignite
	particles.emitting = true
	particles.one_shot = false