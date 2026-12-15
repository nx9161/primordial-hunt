extends Node

static var instance: InputManager

## Mouse modes
const MOUSE_MODE_VISIBLE = 0
const MOUSE_MODE_CAPTURED = 1
const MOUSE_MODE_CONFINED = 2
const MOUSE_MODE_HIDDEN = 3

## Input action names
const ACTION_MOVE_LEFT = "move_left"
const ACTION_MOVE_RIGHT = "move_right"
const ACTION_MOVE_FORWARD = "move_forward"
const ACTION_MOVE_BACKWARD = "move_backward"
const ACTION_DODGE = "dodge"
const ACTION_LIGHT_ATTACK = "light_attack"
const ACTION_HEAVY_ATTACK = "heavy_attack"
const ACTION_THROW = "throw"
const ACTION_LOCK_ON = "lock_on"
const ACTION_CROUCH = "crouch"
const ACTION_INTERACT = "interact"
const ACTION_QUICK_HEAL = "quick_heal"
const ACTION_RADIAL_MENU = "radial_menu"
const ACTION_PAUSE = "pause"
const ACTION_CAMERA_ORBIT = "camera_orbit"
const ACTION_SPRINT = "sprint"

## Current input state
var move_vector: Vector2 = Vector2.ZERO
var camera_orbit_delta: Vector2 = Vector2.ZERO
var is_sprinting: bool = false
var is_crouching: bool = false

## Action pressed states
var _action_pressed: Dictionary = {}
var _action_just_pressed: Dictionary = {}
var _action_just_released: Dictionary = {}

## Mouse tracking
var _last_mouse_pos: Vector2 = Vector2.ZERO
var _mouse_relative: Vector2 = Vector2.ZERO

func _ready() -> void:
	instance = self
	_ensure_input_actions()
	var actions = [
		ACTION_MOVE_LEFT, ACTION_MOVE_RIGHT, ACTION_MOVE_FORWARD, ACTION_MOVE_BACKWARD,
		ACTION_DODGE, ACTION_LIGHT_ATTACK, ACTION_HEAVY_ATTACK, ACTION_THROW,
		ACTION_LOCK_ON, ACTION_CROUCH, ACTION_INTERACT, ACTION_QUICK_HEAL,
		ACTION_RADIAL_MENU, ACTION_PAUSE, ACTION_CAMERA_ORBIT, ACTION_SPRINT
	]
	for action in actions:
		_action_pressed[action] = false
		_action_just_pressed[action] = false
		_action_just_released[action] = false
	_last_mouse_pos = get_viewport().get_mouse_position()

func _ensure_input_actions() -> void:
	# Keyboard mappings
	var		key_mappings = {
		"move_left": KEY_A,
		"move_right": KEY_D,
		"move_forward": KEY_W,
		"move_backward": KEY_S,
		"dodge": KEY_SPACE,
		"light_attack": MOUSE_BUTTON_LEFT,
		"heavy_attack": MOUSE_BUTTON_RIGHT,
		"throw": KEY_Q,
		"lock_on": KEY_SHIFT,
		"crouch": KEY_CTRL,
		"interact": KEY_E,
		"quick_heal": KEY_F,
		"radial_menu": KEY_T,
		"pause": KEY_ESCAPE,
		"sprint": KEY_SHIFT,
	}
	
	for action_name in key_mappings:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		var key_code = key_mappings[action_name]
		var event = InputEventKey.new()
		event.keycode = key_code
		InputMap.action_add_event(action_name, event)
	
	# Gamepad mappings (buttons/axes are harder to add programmatically without knowing the exact format)
	# These will be configured in the editor or via project.godot
	
	# Camera orbit actions (right stick)
	for action in ["camera_orbit", "camera_orbit_right", "camera_orbit_left", "camera_orbit_down", "camera_orbit_up"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	
	# Zoom actions
	for action in ["camera_zoom_in", "camera_zoom_out"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	
	# Block action
	if not InputMap.has_action("block"):
		InputMap.add_action("block")

func _process(delta: float) -> void:
	_update_input_state()
	_calculate_move_vector()
	_calculate_camera_orbit()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var current_pos = get_viewport().get_mouse_position()
		_mouse_relative = current_pos - _last_mouse_pos
		_last_mouse_pos = current_pos

func _update_input_state() -> void:
	var actions = _action_pressed.keys()
	for action in actions:
		var pressed = Input.is_action_pressed(action)
		_action_just_pressed[action] = pressed and not _action_pressed[action]
		_action_just_released[action] = not pressed and _action_pressed[action]
		_action_pressed[action] = pressed

func _calculate_move_vector() -> void:
	var x = 0.0
	var y = 0.0
	if Input.get_action_strength(ACTION_MOVE_RIGHT) > 0:
		x += 1.0
	if Input.get_action_strength(ACTION_MOVE_LEFT) > 0:
		x -= 1.0
	if Input.get_action_strength(ACTION_MOVE_BACKWARD) > 0:
		y += 1.0
	if Input.get_action_strength(ACTION_MOVE_FORWARD) > 0:
		y -= 1.0
	move_vector = Vector2(x, y).limit_length(1.0)
	is_sprinting = Input.is_action_pressed(ACTION_SPRINT) and move_vector.length() > 0.1
	is_crouching = Input.is_action_pressed(ACTION_CROUCH)

func _calculate_camera_orbit() -> void:
	camera_orbit_delta = Vector2.ZERO
	if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		if _mouse_relative.length() > 0.1:
			camera_orbit_delta = _mouse_relative * GameManager.camera_sensitivity * 0.005
		_mouse_relative = Vector2.ZERO
	var rx = Input.get_action_strength("camera_orbit_right") - Input.get_action_strength("camera_orbit_left")
	var ry = Input.get_action_strength("camera_orbit_down") - Input.get_action_strength("camera_orbit_up")
	if abs(rx) > 0.2 or abs(ry) > 0.2:
		var mult = GameManager.camera_sensitivity * 3.0
		if GameManager.invert_y:
			ry = -ry
		camera_orbit_delta += Vector2(rx, ry) * mult

func get_move_vector() -> Vector2:
	return move_vector

func get_camera_orbit_delta() -> Vector2:
	var delta = camera_orbit_delta
	camera_orbit_delta = Vector2.ZERO
	return delta

func is_action_just_pressed(action: String) -> bool:
	return _action_just_pressed.get(action, false)

func is_action_just_released(action: String) -> bool:
	return _action_just_released.get(action, false)

func is_action_pressed(action: String) -> bool:
	return _action_pressed.get(action, false)

func set_mouse_mode(mode: int) -> void:
	Input.mouse_mode = mode

func get_mouse_mode() -> int:
	return Input.mouse_mode

func remap_action(action: String, new_event: InputEvent) -> bool:
	var actions = InputMap.get_actions()
	var found = false
	for a in actions:
		if a == action:
			found = true
			break
	if found:
		InputMap.action_erase_events(action)
		InputMap.action_add_event(action, new_event)
		return true
	return false

func get_action_events(action: String) -> Array[InputEvent]:
	return []

func reset_to_defaults() -> void:
	pass