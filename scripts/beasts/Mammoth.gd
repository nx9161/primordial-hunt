extends "res://scripts/beasts/BeastBase.gd"

class_name Mammoth

func _ready() -> void:
	super._ready()
	initialize("mammoth", get_meta("region", ""))

func _execute_attack(attack: String, attack_data: Dictionary) -> void:
	super._execute_attack(attack, attack_data)
	
	# Mammoth-specific effects
	if attack == "stomp":
		# Area shockwave
		_create_shockwave()
	elif attack == "charge":
		# Dust cloud
		_create_dust_cloud()

func _create_shockwave() -> void:
	particles.emitting = true
	particles.restart()
	
	# Damage nearby enemies
	for body in detection_area.get_overlapping_bodies():
		if body != self and body.is_in_group("player"):
			var dist = global_position.distance_to(body.global_position)
			if dist <= 5.0:
				body.take_damage(30, body.global_position, (body.global_position - global_position).normalized(), {"type": "impact", "knockback": 8.0})

func _create_dust_cloud() -> void:
	# Visual effect
	var dust = %DustParticles
	if dust:
		dust.emitting = true
		dust.restart()

func _behavior_alert(delta: float) -> void:
	super._behavior_alert(delta)
	
	# Territorial - warn before attacking
	if alert_level > 0.7 and target:
		AudioManager.play_sfx_3d(preload("res://resources/audio/sfx/mammoth_trumpet.wav"), global_position)