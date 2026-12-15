extends CharacterBody3D

class_name BeastBase

## Configuration (set per beast type)
@export var beast_id: String = ""
var beast_data: Resource = null
var current_health: float = 100.0
var max_health: float = 100.0
var current_stamina: float = 100.0
var max_stamina: float = 100.0
var current_state: int = 0
var is_enraged: bool = false
var behavior_type: int = 0

## Targeting
var target: Node = null
var last_known_target_pos: Vector3 = Vector3.ZERO
var alert_level: float = 0.0

## Combat
var attack_cooldown: float = 0.0
var stagger_timer: float = 0.0
var poise: float = 50.0
var max_poise: float = 50.0
var poise_regen_rate: float = 5.0

## Movement
var move_speed: float = 5.0
var turn_speed: float = 5.0
var current_attack: String = ""

## Tracking
var track_timer: float = 0.0
var track_interval: float = 2.0

## Components
@onready var mesh: MeshInstance3D = %MeshInstance3D
@onready var animation_player: AnimationPlayer = %AnimationPlayer
@onready var hitbox_area: Area3D = %HitboxArea
@onready var hurtbox_area: Area3D = %HurtboxArea
@onready var detection_area: Area3D = %DetectionArea
@onready var track_spawner: Node3D = %TrackSpawner
@onready var audio: AudioStreamPlayer3D = %Audio
@onready var particles: GPUParticles3D = %Particles

func _ready() -> void:
	detection_area.body_entered.connect(_on_target_entered)
	detection_area.body_exited.connect(_on_target_exited)
	hurtbox_area.area_entered.connect(_on_hurtbox_hit)
	SignalBus.beast_spawned.emit(self)

func initialize(beast_id_param: String, region: String) -> void:
	beast_id = beast_id_param
	var beast_db = load("res://resources/data/beast_data.tres")
	if beast_db and beast_id in beast_db.beasts:
		var data = beast_db.beasts[beast_id]
		max_health = data.get("health", 100.0)
		max_stamina = data.get("stamina", 100.0)
		move_speed = data.get("speed", 5.0)
		turn_speed = data.get("turn_speed", 5.0)
		poise = data.get("poise", 50.0)
		max_poise = poise
		behavior_type = _get_behavior_type(data.get("behaviors", []))
		current_health = max_health
		current_stamina = max_stamina
		_setup_mesh(data.get("size", "medium"))
		_load_animations(data.get("animations", []))

func _get_behavior_type(behaviors: Array) -> int:
	if "pack_hunt" in behaviors:
		return 2
	elif "ambush" in behaviors or "stalk" in behaviors:
		return 3
	elif "territorial" in behaviors:
		return 1
	elif "herd" in behaviors:
		return 5
	elif "apex" in behaviors or "magma_swim" in behaviors:
		return 6
	return 0

func _setup_mesh(size: String) -> void:
	var scales = {
		"small": Vector3(0.5, 0.5, 0.5),
		"medium": Vector3(1.0, 1.0, 1.0),
		"large": Vector3(1.5, 1.5, 1.5),
		"colossal": Vector3(4.0, 4.0, 4.0)
	}
	mesh.scale = scales.get(size, Vector3.ONE)

func _load_animations(anim_names: Array) -> void:
	for anim in anim_names:
		if not animation_player.has_animation(anim):
			var anim_lib = AnimationLibrary.new()
			anim_lib.add_animation(anim, Animation.new())
			animation_player.add_animation_library("", anim_lib)

func _physics_process(delta: float) -> void:
	if current_health <= 0.0:
		return
	_update_timers(delta)
	_update_ai(delta)
	_update_movement(delta)
	_update_tracks(delta)
	move_and_slide()

func _update_timers(delta: float) -> void:
	if attack_cooldown > 0.0:
		attack_cooldown -= delta
	if stagger_timer > 0.0:
		stagger_timer -= delta
		if stagger_timer <= 0.0:
			_set_state(0)
	if poise < max_poise:
		poise = min(poise + poise_regen_rate * delta, max_poise)

func _update_ai(delta: float) -> void:
	if stagger_timer > 0.0:
		return
	var context = {
		"health_ratio": current_health / max_health,
		"stamina_ratio": current_stamina / max_stamina,
		"target_distance": global_position.distance_to(target.global_position) if target else 100.0,
		"is_enraged": is_enraged,
		"pack_count": _count_pack_members(),
		"behavior_type": behavior_type
	}
	var new_state = BeastAI.get_next_state(current_state, context)
	if new_state != current_state:
		_set_state(new_state)
	_execute_state_behavior(delta)

func _execute_state_behavior(delta: float) -> void:
	match current_state:
		0: _behavior_idle(delta)
		1: _behavior_patrol(delta)
		2: _behavior_graze(delta)
		3: _behavior_sleep(delta)
		4: _behavior_alert(delta)
		5: _behavior_investigate(delta)
		6: _behavior_chase(delta)
		7: _behavior_attack(delta)
		8: _behavior_stagger(delta)
		9: _behavior_flee(delta)
		10: _behavior_eat(delta)
		11: _behavior_drink(delta)
		12: _behavior_enraged(delta)
		13: _behavior_death(delta)

func _behavior_idle(delta: float) -> void:
	velocity = Vector3.ZERO
	_play_animation("idle")

func _behavior_patrol(delta: float) -> void:
	velocity = Vector3.ZERO
	_play_animation("walk")

func _behavior_graze(delta: float) -> void:
	velocity = Vector3.ZERO
	_play_animation("graze")

func _behavior_sleep(delta: float) -> void:
	velocity = Vector3.ZERO
	_play_animation("sleep")

func _behavior_alert(delta: float) -> void:
	velocity = Vector3.ZERO
	_play_animation("alert")
	alert_level = min(alert_level + delta * 0.5, 1.0)

func _behavior_investigate(delta: float) -> void:
	if last_known_target_pos != Vector3.ZERO:
		var dir = (last_known_target_pos - global_position).normalized()
		dir.y = 0
		velocity = dir * move_speed * 0.5
		_turn_towards(last_known_target_pos, delta)
		_play_animation("walk")
	else:
		_set_state(0)

func _behavior_chase(delta: float) -> void:
	if target:
		var dir = (target.global_position - global_position).normalized()
		dir.y = 0
		velocity = dir * move_speed
		_turn_towards(target.global_position, delta)
		_play_animation("run")
	else:
		_set_state(4)

func _behavior_attack(delta: float) -> void:
	if not target or attack_cooldown > 0.0:
		return
	var beast_dict = {
		"attacks": ["bite", "charge", "pounce", "flank", "rend", "stomp", "trunk_sweep", "erupt", "drag", "magma_spray", "enraged_slam", "antler_gore"],
		"attack_weights": {}
	}
	var attack = BeastAI.select_attack(beast_dict, {
		"target_distance": global_position.distance_to(target.global_position),
		"health_ratio": current_health / max_health,
		"is_enraged": is_enraged
	})
	current_attack = attack
	var attack_data = beast_data.get_attack_data(attack)
	_turn_towards(target.global_position, delta * 2.0)
	var tell_anim = BeastAI.get_tell_animation(beast_id, attack)
	_play_animation(tell_anim)
	var tell_time = attack_data.get("tell_time", 0.5)
	var tween = create_tween()
	tween.tween_callback(Callable(self, "_execute_attack").bind(attack, attack_data)).set_delay(tell_time)
	attack_cooldown = attack_data.get("cooldown", 2.0)

func _execute_attack(attack: String, attack_data: Dictionary) -> void:
	if not is_instance_valid(target):
		return
	hitbox_area.monitoring = true
	var reach = attack_data.get("reach", 2.0)
	var hit_point = global_position + global_transform.basis.z * reach + Vector3(0, 1, 0)
	var hit_normal = -global_transform.basis.z
	var dist = global_position.distance_to(target.global_position)
	if dist <= reach + 1.0:
		if target.has_method("take_damage"):
			var result = target.take_damage(attack_data.get("damage", 10), hit_point, hit_normal, attack_data)
			CombatSystem.apply_hit_reaction(target, result, hit_point, hit_normal)
			CombatSystem.spawn_hit_effect("blood", hit_point, hit_normal)
			_play_hit_sound(hit_point)
	var tween = create_tween()
	tween.tween_callback(Callable(self, "_disable_hitbox")).set_delay(0.2)
	_play_animation(attack)

func _disable_hitbox() -> void:
	hitbox_area.monitoring = false

func _behavior_stagger(delta: float) -> void:
	velocity = Vector3.ZERO
	_play_animation("stagger")

func _behavior_flee(delta: float) -> void:
	var threats = _get_nearby_threats()
	var flee_dir = BeastAI.calculate_flee_direction(global_position, threats, {})
	velocity = flee_dir * move_speed * 1.5
	_turn_towards(global_position + flee_dir, delta)
	_play_animation("flee")

func _behavior_eat(delta: float) -> void:
	velocity = Vector3.ZERO
	_play_animation("eat")

func _behavior_drink(delta: float) -> void:
	velocity = Vector3.ZERO
	_play_animation("drink")

func _behavior_enraged(delta: float) -> void:
	if not is_enraged:
		_become_enraged()
	if target:
		_set_state(7)

func _behavior_death(delta: float) -> void:
	velocity = Vector3.ZERO

func _become_enraged() -> void:
	is_enraged = true
	var beast_db = load("res://resources/data/beast_data.tres")
	if beast_db and beast_id in beast_db.beasts:
		var data = beast_db.beasts[beast_id]
		var modifiers = data.get("enraged_modifiers", {})
		if "speed" in modifiers:
			move_speed *= modifiers["speed"]
		if "damage" in modifiers:
			pass
		if "poise" in modifiers:
			poise *= modifiers["poise"]
			max_poise = poise
	SignalBus.beast_enraged.emit(self)
	_play_animation("enraged")
	_play_hit_sound(global_position)

func _count_pack_members() -> int:
	var count = 0
	for body in detection_area.get_overlapping_bodies():
		if body != self and body.has_meta("beast_id") and body.get_meta("beast_id") == beast_id:
			count += 1
	return count

func _get_nearby_threats() -> Array[Vector3]:
	var threats = []
	for body in detection_area.get_overlapping_bodies():
		if body.is_in_group("player"):
			threats.append(body.global_position)
	return threats

func _turn_towards(target_pos: Vector3, delta: float) -> void:
	var dir = (target_pos - global_position).normalized()
	dir.y = 0
	if dir.length() > 0.01:
		var target_rot = atan2(dir.x, dir.z)
		rotation.y = MathUtils.lerp_angle(rotation.y, target_rot, turn_speed * delta)

func _set_state(new_state: int) -> void:
	var old_state = current_state
	current_state = new_state
	SignalBus.beast_state_changed.emit(self, _state_to_string(old_state), _state_to_string(new_state))

func _state_to_string(state: int) -> String:
	var states = ["IDLE", "PATROL", "GRAZE", "SLEEP", "ALERT", "INVESTIGATE", "CHASE", "ATTACK", "STAGGER", "FLEE", "EAT", "DRINK", "ENRAGED", "DEATH"]
	return states[state] if state < states.size() else "UNKNOWN"

func _play_animation(anim_name: String) -> void:
	if animation_player and animation_player.has_animation(anim_name):
		if animation_player.current_animation != anim_name:
			animation_player.play(anim_name)

func _on_target_entered(body: Node3D) -> void:
	if body.is_in_group("player") and not target:
		target = body
		last_known_target_pos = body.global_position
		_set_state(4)
		SignalBus.beast_alerted.emit(self, body)
		_play_hit_sound(global_position)

func _on_target_exited(body: Node3D) -> void:
	if body == target:
		last_known_target_pos = body.global_position
		target = null
		if current_state != 9 and current_state != 13:
			_set_state(5)

func _on_hurtbox_hit(area: Area3D) -> void:
	var attacker = area.get_parent()
	if attacker and attacker.has_method("get_attack_data"):
		var attack_data = attacker.get_attack_data()
		var damage = attack_data.get("damage", 10)
		var hit_point = area.global_position
		var hit_normal = -area.global_transform.basis.z
		take_damage(damage, hit_point, hit_normal, attack_data)

func take_damage(amount: float, hit_point: Vector3, hit_normal: Vector3, attack_data: Dictionary) -> Dictionary:
	var beast_db = load("res://resources/data/beast_data.tres")
	var weak_points = beast_db.beasts[beast_id].get("weak_points", []) if beast_db and beast_id in beast_db.beasts else []
	var hit_location = "body"
	var local_hit = to_local(hit_point)
	if local_hit.y > 1.5:
		hit_location = "head"
	elif local_hit.y < -0.5:
		hit_location = "leg"
	var is_weak = hit_location in weak_points
	var actual_damage = amount
	if is_weak:
		actual_damage *= 2.0
	var poise_damage = attack_data.get("poise_damage", amount * 0.5)
	poise -= poise_damage
	current_health = max(current_health - actual_damage, 0.0)
	if poise <= 0.0 and current_state != 8 and current_state != 13:
		stagger_timer = 2.0
		_set_state(8)
		SignalBus.beast_staggered.emit(self, 2.0)
		poise = max_poise * 0.5
	var enrage_threshold = 0.3
	if beast_db and beast_id in beast_db.beasts:
		enrage_threshold = beast_db.beasts[beast_id].get("enraged_threshold", 0.3)
	if not is_enraged and current_health / max_health <= enrage_threshold:
		_become_enraged()
	var escape_threshold = 0.15
	if beast_db and beast_id in beast_db.beasts:
		escape_threshold = beast_db.beasts[beast_id].get("escape_health_threshold", 0.15)
	if current_health / max_health <= escape_threshold and current_state != 9 and current_state != 13:
		_set_state(9)
		SignalBus.beast_fleeing.emit(self)
	particles.emitting = true
	particles.restart()
	CombatSystem.request_screen_shake(0.2, 0.1)
	CombatSystem.show_damage_indicator(global_position, actual_damage, false, is_weak)
	SignalBus.beast_damaged.emit(self, actual_damage, hit_point, attack_data.get("type", "physical"))
	if current_health <= 0.0:
		die()
	return {
		"damage_dealt": actual_damage,
		"current_health": current_health,
		"health_ratio": current_health / max_health,
		"is_weak_point": is_weak,
		"hit_location": hit_location
	}

func die() -> void:
	_set_state(13)
	_play_animation("death")
	set_collision_layer_value(1, false)
	set_collision_mask_value(1, false)
	hurtbox_area.monitoring = false
	detection_area.monitoring = false
	drop_loot()
	SignalBus.beast_killed.emit(self, target)
	var tween = create_tween()
	tween.tween_callback(Callable(self, "queue_free")).set_delay(5.0)

func drop_loot() -> void:
	var beast_db = load("res://resources/data/beast_data.tres")
	if beast_db and beast_id in beast_db.beasts:
		var loot_table = beast_db.beasts[beast_id].get("loot_table", [])
		for entry in loot_table:
			if randf() < entry.get("chance", 1.0):
				var amount = randi_range(entry.get("min", 1), entry.get("max", 1))
				var loot_pos = global_position + Vector3(randf_range(-1, 1), 1, randf_range(-1, 1))
				SignalBus.beast_loot_dropped.emit(self, loot_pos, [{"item": entry["item"], "amount": amount}])

func _update_tracks(delta: float) -> void:
	track_timer += delta
	if track_timer >= track_interval:
		track_timer = 0.0
		_spawn_track()
	if velocity.length() > 1.0:
		_spawn_footprint_track()

func _spawn_track() -> void:
	var track_types = ["footprint", "droppings", "broken_foliage"]
	var track_type = track_types[randi() % track_types.size()]
	var track_data = {
		"type": track_type,
		"position": global_position + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)),
		"beast_id": beast_id,
		"age_hours": 0.0,
		"data": {}
	}
	SignalBus.track_discovered.emit(track_type, track_data.position, beast_id, 0.0)

func _spawn_footprint_track() -> void:
	var track_data = {
		"type": "footprint",
		"position": global_position,
		"beast_id": beast_id,
		"age_hours": 0.0,
		"data": {}
	}
	SignalBus.track_discovered.emit("footprint", global_position, beast_id, 0.0)

func _update_movement(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 25.0 * delta
	else:
		velocity.y = 0.0

func _play_hit_sound(position: Vector3) -> void:
	# Placeholder for hit sound - audio files not yet created
	pass