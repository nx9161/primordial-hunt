extends Control

class_name Tutorial

@onready var close_btn: Button = %CloseBtn
@onready var kbm_grid: GridContainer = %KBMGrid
@onready var gp_grid: GridContainer = %GPGrid

func _ready() -> void:
	close_btn.pressed.connect(_on_close)
	_populate_controls()

func _on_close() -> void:
	AudioManager.play_sfx(preload("res://resources/audio/sfx/ui_back.wav"))
	GameManager.change_state(GameManager.GameState.PLAYING)
	visible = false

func _populate_controls() -> void:
	var kbm_controls = [
		["Move", "W / A / S / D"],
		["Camera", "Mouse"],
		["Sprint", "Left Shift"],
		["Dodge", "Space"],
		["Light Attack", "Left Click"],
		["Heavy Attack", "Right Click"],
		["Throw", "Q"],
		["Lock On", "Left Shift (tap)"],
		["Crouch / Track", "Left Ctrl"],
		["Interact", "E"],
		["Quick Heal", "F"],
		["Radial Menu", "T (hold)"],
		["Pause", "Escape"],
		["Map", "M"],
		["Inventory", "I"],
		["Crafting", "C"]
	]
	
	var gp_controls = [
		["Move", "Left Stick"],
		["Camera", "Right Stick"],
		["Sprint", "Left Stick Click"],
		["Dodge", "A / Cross"],
		["Light Attack", "X / Square"],
		["Heavy Attack", "Y / Triangle"],
		["Throw", "B / Circle"],
		["Lock On", "L3 / L3"],
		["Crouch / Track", "L3 / L3 (hold)"],
		["Interact", "R3 / R3"],
		["Quick Heal", "LB / L1"],
		["Radial Menu", "RB / R1 (hold)"],
		["Pause", "Start / Options"],
		["Map", "D-Pad Up"],
		["Inventory", "D-Pad Right"],
		["Crafting", "D-Pad Left"]
	]
	
	# Clear and populate KBM grid
	for child in kbm_grid.get_children():
		child.queue_free()
	
	for control in kbm_controls:
		var name_lbl = Label.new()
		name_lbl.text = control[0]
		name_lbl.custom_font_sizes.font_size = 14
		name_lbl.add_theme_color_override("font_color", Color(0.9, 0.8, 0.7, 1))
		kbm_grid.add_child(name_lbl)
		
		var key_lbl = Label.new()
		key_lbl.text = control[1]
		key_lbl.custom_font_sizes.font_size = 14
		key_lbl.horizontal_alignment = 2
		key_lbl.add_theme_color_override("font_color", Color(0.7, 0.9, 1, 1))
		kbm_grid.add_child(key_lbl)
	
	# Clear and populate Gamepad grid
	for child in gp_grid.get_children():
		child.queue_free()
	
	for control in gp_controls:
		var name_lbl = Label.new()
		name_lbl.text = control[0]
		name_lbl.custom_font_sizes.font_size = 14
		name_lbl.add_theme_color_override("font_color", Color(0.9, 0.8, 0.7, 1))
		gp_grid.add_child(name_lbl)
		
		var key_lbl = Label.new()
		key_lbl.text = control[1]
		key_lbl.custom_font_sizes.font_size = 14
		key_lbl.horizontal_alignment = 2
		key_lbl.add_theme_color_override("font_color", Color(0.7, 0.9, 1, 1))
		gp_grid.add_child(key_lbl)

func _on_visibility_changed() -> void:
	if visible:
		close_btn.grab_focus()
		InputManager.set_mouse_mode(InputManager.MOUSE_MODE_VISIBLE)
	else:
		InputManager.set_mouse_mode(InputManager.MOUSE_MODE_CAPTURED)