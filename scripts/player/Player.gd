extends CharacterBody3D

class_name Player

## Movement
@export var walk_speed: float = 3.5
@export var run_speed: float = 6.0
@export var sprint_speed: float = 9.0
@export var crouch_speed: float = 1.5
@export var acceleration: float = 15.0
@export var air_acceleration: float = 8.0
@export var jump_velocity: float = 5.5
@export var gravity: float = 25.0
@export var coyote_time: float = 0.1
@export var jump_buffer_time: float = 0.1

## Combat
@export var dodge_distance: float = 4.0
@export var dodge_duration: float = 0.4
@export var dodge_iframes: float = 0.3
@export var dodge_stamina_cost: float = 20.0
@export var light_attack_stamina: float = 10.0
@export var heavy_attack_stamina: float = 25.0
@export var block_stamina_cost: float = 5.0

## Components
@onready var camera_pivot: Node3D = %CameraPivot
@onready var player_camera: Node3D = %PlayerCamera
@onready var weapon_holder: Node3D = %WeaponHolder
@onready var hitbox_area: Area3D = %HitboxArea
@onready var hurtbox_area: Area3D = %HurtboxArea
@onready var animation_player: AnimationPlayer = %AnimationPlayer
@onready var footstep_emitter: Node3D = %FootstepEmitter
@onready var landing_emitter: Node3D = %LandingEmitter

## State
var current_weapon: String = "spear_basic"
var weapon_resource: Resource = null
var is_dodging: bool = false
var is_attacking: bool = false
var is_blocking: bool = false
var is_crouching: bool = false
var is_sprinting: bool = false
var is_locked_on: bool = false
var lock_on_target: Node = null
var dodge_direction: Vector3 = Vector3.ZERO
var dodge_timer: float = 0.0
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var attack_queue: String = ""
var last_grounded: bool = true
var tracking_vision_active: bool = false

## Targeting
var nearby_beasts: Array[Node] = []
var lock_on_range: float = 15.0
var lock_on_angle: float = 60.0  # degrees

## Input cache
var move_input: Vector2 = Vector2.ZERO
var camera_input: Vector2 = Vector2.ZERO

func _ready() -> void:
	_setup_weapon()
	_setup_signals()
	_load_player_data()
	SignalBus.player_spawned.emit(self)

func _setup_weapon() -> void:
	# Load weapon data
	var weapon_db = load("res://resources/data/weapon_data.tres")
	if weapon_db and current_weapon in weapon_db.weapons:
		var wd = weapon_db.weapons[current_weapon]
		weapon_resource = Weapon.new(current_weapon, wd)
		# TODO: Instantiate weapon visual

func _setup_signals() -> void:
	hitbox_area.area_entered.connect(_on_hitbox_area_entered)
	hurtbox_area.area_entered.connect(_on_hurtbox_area_entered)
	SignalBus.game_state_changed.connect(_on_game_state_changed)

func _load_player_data() -> void:
	# Load from GameManager
	pass

func _physics_process(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		velocity = Vector3.ZERO
		return
	
	_process_input()
	_process_movement(delta)
	_process_combat(delta)
	_process_timers(delta)
	_move_and_slide()

func _process_input() -> void:
	move_input = InputManager.get_move_vector()
	camera_input = InputManager.get_camera_orbit_delta()
	is_sprinting = InputManager.is_action_pressed(InputManager.ACTION_SPRINT)
	is_crouching = InputManager.is_action_pressed(InputManager.ACTION_CROUCH)
	
	# Dodge
	if InputManager.is_action_just_pressed(InputManager.ACTION_DODGE) and not is_dodging and not is_attacking:
		_start_dodge()
	
	# Light attack
	if InputManager.is_action_just_pressed(InputManager.ACTION_LIGHT_ATTACK) and not is_dodging:
		_queue_attack("light")
	
	# Heavy attack
	if InputManager.is_action_just_pressed(InputManager.ACTION_HEAVY_ATTACK) and not is_dodging:
		_queue_attack("heavy")
	
	# Throw
	if InputManager.is_action_just_pressed(InputManager.ACTION_THROW) and not is_dodging and not is_attacking:
		_queue_attack("throw")
	
	# Lock on
	if InputManager.is_action_just_pressed(InputManager.ACTION_LOCK_ON):
		_toggle_lock_on()
	
	# Quick heal
	if InputManager.is_action_just_pressed(InputManager.ACTION_QUICK_HEAL):
		_use_quick_heal()
	
	# Radial menu
	if InputManager.is_action_just_pressed(InputManager.ACTION_RADIAL_MENU):
		SignalBus.radial_menu_open.emit(_get_radial_menu_data())
	
	# Tracking vision
	if InputManager.is_action_just_pressed(InputManager.ACTION_CROUCH):
		tracking_vision_active = not tracking_vision_active
		SignalBus.tracking_mode_toggled.emit(tracking_vision_active)

func _process_movement(delta: float) -> void:
	if is_dodging:
		_process_dodge(delta)
		return
	
	var wish_dir = _get_wish_direction()
	var target_speed = _get_target_speed()
	
	if is_locked_on and lock_on_target:
		_face_target(lock_on_target.global_position)
	
	if wish_dir.length() > 0.1:
		var accel = acceleration if is_on_floor() else air_acceleration
		velocity.x = Mathf.lerp(velocity.x, wish_dir.x * target_speed, accel * delta)
		velocity.z = Mathf.lerp(velocity.z, wish_dir.z * target_speed, accel * delta)
	else:
		var drag = 20.0 if is_on_floor() else 5.0
		velocity.x = Mathf.lerp(velocity.x, 0.0, drag * delta)
		velocity.z = Mathf.lerp(velocity.z, 0.0, drag * delta)
	
	# Gravity
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
		coyote_timer = coyote_time
	
	# Jump
	if jump_buffer_timer > 0.0 and coyote_timer > 0.0:
		velocity.y = jump_velocity
		jump_buffer_timer = 0.0
		coyote_timer = 0.0
		_play_animation("jump")
		AudioManager.play_sfx_3d(preload("res://resources/audio/sfx/jump.wav"), global_position)
	
	# Update animation
	_update_movement_animation()

func _process_dodge(delta: float) -> void:
	dodge_timer -= delta
	velocity = dodge_direction * (dodge_distance / dodge_duration)
	
	if dodge_timer <= 0.0:
		is_dodging = false
		dodge_direction = Vector3.ZERO
		velocity = Vector3(velocity.x, velocity.y, velocity.z)  # Keep Y velocity

func _process_combat(delta: float) -> void:
	if is_attacking:
		# Attack animation handles hitbox enabling/disabling via animation events
		pass
	
	# Block
	is_blocking = InputManager.is_action_pressed("block") and weapon_resource and weapon_resource.weapon_type != "thrown"

func _process_timers(delta: float) -> void:
	if coyote_timer > 0.0:
		coyote_timer -= delta
	if jump_buffer_timer > 0.0:
		jump_buffer_timer -= delta

func _get_wish_direction() -> Vector3:
	var forward = -camera_pivot.global_transform.basis.z
	forward.y = 0
	forward = forward.normalized()
	var right = camera_pivot.global_transform.basis.x
	right.y = 0
	right = right.normalized()
	
	return (forward * move_input.y + right * move_input.x).normalized()

func _get_target_speed() -> float:
	if is_crouching:
		return crouch_speed
	elif is_sprinting and move_input.y > 0.5:
		return sprint_speed
	elif move_input.length() > 0.1:
		return run_speed
	return walk_speed

func _face_target(target_pos: Vector3) -> void:
	var dir = (target_pos - global_position).normalized()
	dir.y = 0
	if dir.length() > 0.1:
		var target_rot = Mathf.atan2(dir.x, dir.z)
		rotation.y = Mathf.lerp_angle(rotation.y, target_rot, 10.0 * (1.0/60.0))

func _start_dodge() -> void:
	if not GameManager.consume_stamina(dodge_stamina_cost):
		return
	
	is_dodging = true
	dodge_timer = dodge_duration
	
	var wish_dir = _get_wish_direction()
	if wish_dir.length() > 0.1:
		dodge_direction = wish_dir
	else:
		dodge_direction = -global_transform.basis.z
	
	# Invincibility frames
	hurtbox_area.monitoring = false
	var tween = create_tween()
	tween.tween_callback(Callable(self, "_end_dodge_iframes").bind(true)).set_delay(dodge_iframes)
	
	_play_animation("dodge")
	AudioManager.play_sfx_3d(preload("res://resources/audio/sfx/dodge.wav"), global_position)
	SignalBus.dodge_performed.emit(dodge_direction)

func _end_dodge_iframes(enable: bool) -> void:
	hurtbox_area.monitoring = enable

func _queue_attack(attack_type: String) -> void:
	if not weapon_resource or not weapon_resource.can_attack():
		return
	
	if attack_type == "light" and not GameManager.consume_stamina(light_attack_stamina):
		return
	if attack_type == "heavy" and not GameManager.consume_stamina(heavy_attack_stamina):
		return
	
	if is_attacking:
		attack_queue = attack_type
		return
	
	_start_attack(attack_type)

func _start_attack(attack_type: String) -> void:
	is_attacking = true
	attack_queue = ""
	
	var attack_data = weapon_resource.get_attack_data(attack_type)
	
	# Enable hitbox after tell time
	var tell_time = attack_data.get("tell_time", 0.3)
	hitbox_area.monitoring = true
	
	var anim_name = "%s_%s" % [weapon_resource.animation_set, attack_type]
	_play_animation(anim_name)
	
	# Schedule hitbox disable
	var tween = create_tween()
	tween.tween_callback(Callable(self, "_end_attack").bind(attack_data)).set_delay(tell_time + 0.2)
	
	AudioManager.play_sfx_3d(preload("res://resources/audio/sfx/swing_%s.wav" % weapon_resource.weapon_type), global_position)
	SignalBus.attack_started.emit(weapon_resource.weapon_type, 0.0)
	SignalBus.weapon_swung.emit(weapon_resource.weapon_type)

func _end_attack(attack_data: Dictionary) -> void:
	hitbox_area.monitoring = false
	is_attacking = false
	
	if attack_queue != "":
		var next_attack = attack_queue
		attack_queue = ""
		_start_attack(next_attack)

func _toggle_lock_on() -> void:
	if is_locked_on:
		is_locked_on = false
		lock_on_target = null
		SignalBus.hud_show_notification.emit("Lock-on disabled", 1.5, "info")
	else:
		var target = _find_lock_on_target()
		if target:
			is_locked_on = true
			lock_on_target = target
			SignalBus.hud_show_notification.emit("Locked on to %s" % target.get("beast_name", "beast"), 1.5, "info")
		else:
			SignalBus.hud_show_notification.emit("No target in range", 1.5, "warning")

func _find_lock_on_target() -> Node:
	var best_target = null
	var best_score = -1.0
	
	for beast in nearby_beasts:
		if not is_instance_valid(beast):
			continue
		var dist = global_position.distance_to(beast.global_position)
		if dist > lock_on_range:
			continue
		
		var dir_to_beast = (beast.global_position - global_position).normalized()
		var forward = -global_transform.basis.z
		forward.y = 0
		forward = forward.normalized()
		var angle = Mathf.rad_to_deg(acos(clamp(dir_to_beast.dot(forward), -1.0, 1.0)))
		
		if angle > lock_on_angle:
			continue
		
		var score = (lock_on_range - dist) / lock_on_range + (lock_on_angle - angle) / lock_on_angle
		if score > best_score:
			best_score = score
			best_target = beast
	
	return best_target

func _use_quick_heal() -> void:
	if GameManager.quick_heal_count > 0:
		GameManager.quick_heal_count -= 1
		GameManager.heal_player(40.0)
		SignalBus.hud_show_notification.emit("Used healing poultice", 2.0, "success")
		AudioManager.play_sfx_3d(preload("res://resources/audio/sfx/heal.wav"), global_position)
		_play_animation("heal")
	else:
		SignalBus.hud_show_notification.emit("No healing poultices!", 1.5, "warning")

func _get_radial_menu_data() -> Array[Dictionary]:
	var slots = []
	# Weapon slot
	slots.append({"slot": "weapon", "name": "Weapon", "icon": "weapon", "action": "weapon_wheel"})
	# Tool slot
	slots.append({"slot": "tool", "name": "Tools", "icon": "tool", "action": "tool_wheel"})
	# Consumable slot
	slots.append({"slot": "consumable", "name": "Consumables", "icon": "potion", "action": "consumable_wheel"})
	# Map slot
	slots.append({"slot": "map", "name": "Map", "icon": "map", "action": "open_map"})
	return slots

func _update_movement_animation() -> void:
	if not is_on_floor():
		if velocity.y > 0:
			_play_animation("jump")
		else:
			_play_animation("fall")
		return
	
	if is_dodging:
		return
	
	var speed = Vector2(velocity.x, velocity.z).length()
	
	if speed < 0.5:
		_play_animation("idle")
	elif is_crouching:
		_play_animation("crouch_walk")
	elif is_sprinting and move_input.y > 0.5:
		_play_animation("sprint")
	elif speed > run_speed * 0.7:
		_play_animation("run")
	else:
		_play_animation("walk")

func _play_animation(anim_name: String) -> void:
	if animation_player and animation_player.has_animation(anim_name):
		if animation_player.current_animation != anim_name:
			animation_player.play(anim_name)

func _on_hitbox_area_entered(area: Area3D) -> void:
	if not is_attacking:
		return
	
	var beast = area.get_parent()
	if beast and beast.has_method("take_damage"):
		var attack_data = weapon_resource.get_attack_data("light")  # Simplified
		var hit_point = global_position + global_transform.basis.z * weapon_resource.reach
		var hit_normal = -global_transform.basis.z
		
		var result = beast.take_damage(attack_data.get("damage", 10), hit_point, hit_normal, attack_data)
		
		CombatSystem.apply_hit_reaction(beast, result, hit_point, hit_normal)
		CombatSystem.request_screen_shake(0.3, 0.15)
		CombatSystem.request_hit_pause(0.05)
		CombatSystem.show_damage_indicator(beast.global_position, result.get("damage_dealt", 0), result.get("is_critical", false), result.get("hit_weak_point", false))
		CombatSystem.spawn_hit_effect("blood", hit_point, hit_normal)
		
		AudioManager.play_sfx_3d(preload("res://resources/audio/sfx/hit_%s.wav" % attack_data.get("type", "physical")), hit_point)
		SignalBus.attack_hit.emit(beast, result.get("damage_dealt", 0), hit_point, hit_normal, attack_data.get("type", "physical"))

func _on_hurtbox_area_entered(area: Area3D) -> void:
	if is_dodging and dodge_timer > dodge_iframes:
		return  # Invincibility frames
	
	var attacker = area.get_parent()
	if attacker and attacker.has_method("get_attack_data"):
		var attack_data = attacker.get_attack_data()
		var damage = attack_data.get("damage", 10)
		var knockback = attack_data.get("knockback", 0)
		
		GameManager.damage_player(damage)
		
		if knockback > 0:
			var dir = (global_position - attacker.global_position).normalized()
			velocity = dir * knockback
			velocity.y = 5.0
		
		CombatSystem.request_screen_shake(0.5, 0.2)
		CombatSystem.request_hit_pause(0.08)
		SignalBus.player_damaged.emit(damage, attacker)

func _on_game_state_changed(new_state: int) -> void:
	if new_state != GameManager.GameState.PLAYING:
		velocity = Vector3.ZERO
		is_attacking = false
		is_dodging = false
		hitbox_area.monitoring = false

func die() -> void:
	_play_animation("death")
	SignalBus.player_died.emit()
	GameManager.change_state(GameManager.GameState.GAME_OVER)

func respawn(position: Vector3) -> void:
	global_position = position
	GameManager.player_health = GameManager.player_max_health
	GameManager.player_stamina = GameManager.player_max_stamina
	SignalBus.player_respawned.emit(position)
	GameManager.change_state(GameManager.GameState.PLAYING)

func add_beast_to_nearby(beast: Node) -> void:
	if beast not in nearby_beasts:
		nearby_beasts.append(beast)

func remove_beast_from_nearby(beast: Node) -> void:
	nearby_beasts.erase(beast)
	if lock_on_target == beast:
		_toggle_lock_on()