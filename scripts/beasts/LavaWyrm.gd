extends "res://scripts/beasts/BeastBase.gd"

class_name LavaWyrm

func _ready() -> void:
	super._ready()
	initialize("lava_wyrm", get_meta("region", ""))

func _execute_attack(attack: String, attack_data: Dictionary) -> void:
	super._execute_attack(attack, attack_data)
	
	if attack == "erupt":
		_create_eruption_zone()
	elif attack == "magma_spray":
		_spray_magma_projectiles(attack_data)
	elif attack == "drag":
		_attempt_drag()

func _create_eruption_zone() -> void:
	# Large area denial
	%MagmaParticles.emitting = true
	%MagmaParticles.restart()
	
	# Damage in radius
	for body in detection_area.get_overlapping_bodies():
		if body != self and body.is_in_group("player"):
			var dist = global_position.distance_to(body.global_position)
			if dist <= 8.0:
				body.take_damage(50, body.global_position, (body.global_position - global_position).normalized(), {"type": "fire", "burn_chance": 0.8, "knockback": 10.0})

func _spray_magma_projectiles(attack_data: Dictionary) -> void:
	# Spawn multiple magma projectiles
	for i in range(5):
		var angle = (i / 5.0) * TAU + randf_range(-0.2, 0.2)
		var dir = Vector3(cos(angle), 0, sin(angle))
		
		# Would spawn projectile - simplified for now
		var tween = create_tween()
		tween.tween_callback(Callable(self, "_spawn_magma_projectile").bind(dir, attack_data)).set_delay(i * 0.1)

func _spawn_magma_projectile(dir: Vector3, attack_data: Dictionary) -> void:
	# Simplified: just check raycast
	var space = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 2, 0), global_position + Vector3(0, 2, 0) + dir * 15.0, 1)
	query.exclude = [get_rid()]
	var result = space.intersect_ray(query)
	
	if result and result.collider.is_in_group("player"):
		result.collider.take_damage(attack_data.get("damage", 30), result.position, -dir, attack_data)

func _attempt_drag() -> void:
	if target and is_instance_valid(target):
		var dist = global_position.distance_to(target.global_position)
		if dist <= 12.0:
			# Pull target
			var dir = (global_position - target.global_position).normalized()
			target.velocity = dir * 20.0
			target.velocity.y = 5.0
			
			AudioManager.play_sfx_3d(preload("res://resources/audio/sfx/wyrm_drag.wav"), global_position)

func _behavior_chase(delta: float) -> void:
	# Wyrm swims through magma - can move through lava
	super._behavior_chase(delta)
	
	# Erupt from ground
	if target and randf() < 0.01:
		_set_state(7)  # ATTACK -> erupt