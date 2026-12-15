extends Camera3D

class_name PlayerCamera

## Camera settings
@export var orbit_distance_min: float = 1.5
@export var orbit_distance_max: float = 6.0
@export var orbit_distance_default: float = 2.5
@export var orbit_speed: float = 0.005
@export var orbit_smoothing: float = 10.0
@export var vertical_limit_min: float = -80.0  # degrees
@export var vertical_limit_max: float = 80.0
@export var collision_radius: float = 0.2
@export var collision_smoothing: float = 15.0

## Shake
@export var shake_intensity: float = 0.0
@export var shake_duration: float = 0.0
@export var shake_frequency: float = 20.0
var _shake_timer: float = 0.0
var _shake_offset: Vector3 = Vector3.ZERO

## Hit pause
var _hit_pause_timer: float = 0.0

## References
@onready var pivot: Node3D = get_parent()

## State
var current_distance: float = 2.5
var target_distance: float = 2.5
var yaw: float = 0.0
var pitch: float = 0.0
var target_yaw: float = 0.0
var target_pitch: float = 0.0

func _ready() -> void:
	current_distance = orbit_distance_default
	target_distance = orbit_distance_default
	yaw = pivot.rotation.y
	pitch = rotation.x
	target_yaw = yaw
	target_pitch = pitch
	
	# Make this camera current
	make_current()
	
	SignalBus.screen_shake_requested.connect(_on_screen_shake)
	SignalBus.hit_pause_requested.connect(_on_hit_pause)

func _process(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.PLAYING:
		return
	
	_process_shake(delta)
	_process_hit_pause(delta)
	
	if _hit_pause_timer > 0.0:
		return
	
	_process_orbit(delta)
	_process_collision(delta)
	_process_smoothing(delta)

func _process_orbit(delta: float) -> void:
	var input_delta = InputManager.get_camera_orbit_delta()
	
	if input_delta.length() > 0.01:
		target_yaw -= input_delta.x * orbit_speed * 1000.0
		target_pitch -= input_delta.y * orbit_speed * 1000.0 * (1.0 if not GameManager.invert_y else -1.0)
		target_pitch = clamp(target_pitch, deg_to_rad(vertical_limit_min), deg_to_rad(vertical_limit_max))
	
	# Zoom with scroll wheel (handled in InputManager via custom action)
	var scroll = Input.get_action_strength("camera_zoom_in") - Input.get_action_strength("camera_zoom_out")
	if scroll != 0.0:
		target_distance = clamp(target_distance - scroll * 0.5, orbit_distance_min, orbit_distance_max)

func _process_collision(delta: float) -> void:
	var pivot_pos = pivot.global_position
	var cam_dir = -global_transform.basis.z
	var ray_length = current_distance
	
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(pivot_pos, pivot_pos + cam_dir * ray_length, 1)
	query.collision_mask = 1  # World geometry
	query.exclude = [get_parent().get_parent().get_rid()]  # Exclude player
	
	var result = space_state.intersect_ray(query)
	if result:
		var hit_dist = (result.position - pivot_pos).length()
		target_distance = min(target_distance, hit_dist - 0.1)

func _process_smoothing(delta: float) -> void:
	# Smooth orbit angles
	yaw = lerp_angle(yaw, target_yaw, orbit_smoothing * delta)
	pitch = lerp_angle(pitch, target_pitch, orbit_smoothing * delta)
	
	pivot.rotation.y = yaw
	rotation.x = pitch
	
	# Smooth distance
	current_distance = lerp(current_distance, target_distance, collision_smoothing * delta)
	position.z = current_distance

func _process_shake(delta: float) -> void:
	if _shake_timer > 0.0:
		_shake_timer -= delta
		var t = 1.0 - _shake_timer / shake_duration
		var damped_intensity = shake_intensity * (1.0 - t)
		var angle = _shake_timer * shake_frequency * TAU
		_shake_offset = Vector3(
			sin(angle) * damped_intensity,
			cos(angle * 1.3) * damped_intensity,
			sin(angle * 0.7) * damped_intensity
		)
		global_position += _shake_offset
	else:
		_shake_offset = Vector3.ZERO

func _process_hit_pause(delta: float) -> void:
	if _hit_pause_timer > 0.0:
		_hit_pause_timer -= delta
		if _hit_pause_timer <= 0.0:
			Engine.time_scale = 1.0

func _on_screen_shake(intensity: float, duration: float, frequency: float) -> void:
	shake_intensity = intensity
	shake_duration = duration
	shake_frequency = frequency
	_shake_timer = duration

func _on_hit_pause(duration: float) -> void:
	_hit_pause_timer = duration
	Engine.time_scale = 0.01

func set_lock_on_target(target: Node) -> void:
	if target:
		# Smoothly rotate towards target
		var dir = (target.global_position - pivot.global_position).normalized()
		var target_yaw_new = atan2(dir.x, dir.z)
		var target_pitch_new = asin(clamp(dir.y, -1.0, 1.0))
		
		target_yaw = MathUtils.lerp_angle(target_yaw, target_yaw_new, 5.0 * (1.0/60.0))
		target_pitch = clamp(target_pitch_new, deg_to_rad(vertical_limit_min), deg_to_rad(vertical_limit_max))