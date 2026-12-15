extends CanvasLayer

class_name HUD

@onready var health_bar: TextureProgressBar = %HealthBG
@onready var health_text: Label = %HealthText
@onready var stamina_bar: TextureProgressBar = %StaminaBG
@onready var stamina_text: Label = %StaminaText
@onready var hunger_bar: TextureProgressBar = %HungerBG
@onready var hunger_text: Label = %HungerText
@onready var weapon_name: Label = %WeaponName
@onready var weapon_durability: TextureProgressBar = %WeaponDurability
@onready var heal_count: Label = %HealCount
@onready var ammo_slot: HBoxContainer = %AmmoSlot
@onready var ammo_count: Label = %AmmoCount
@onready var objective_text: Label = %ObjectiveText
@onready var interaction_prompt: Label = %InteractionPrompt
@onready var notifications: VBoxContainer = %Notifications
@onready var lock_on_indicator: Control = %LockOnIndicator
@onready var lock_on_ring: TextureRect = %LockOnRing
@onready var tracking_overlay: ColorRect = %TrackingVisionOverlay

func _ready() -> void:
	SignalBus.hud_update_health.connect(_on_health_changed)
	SignalBus.hud_update_stamina.connect(_on_stamina_changed)
	SignalBus.hud_update_hunger.connect(_on_hunger_changed)
	SignalBus.hud_show_notification.connect(_show_notification)
	SignalBus.hud_show_tutorial_step.connect(_show_tutorial_step)
	SignalBus.hud_hide_tutorial_step.connect(_hide_tutorial_step)
	SignalBus.radial_menu_open.connect(_on_radial_menu_open)
	SignalBus.radial_menu_close.connect(_on_radial_menu_close)
	
	# Initialize
	_on_health_changed(GameManager.player_health, GameManager.player_max_health)
	_on_stamina_changed(GameManager.player_stamina, GameManager.player_max_stamina)
	_on_hunger_changed(GameManager.player_hunger, GameManager.player_max_hunger)
	_update_weapon_display()

func _on_health_changed(current: float, max: float) -> void:
	health_bar.max_value = max
	health_bar.value = current
	health_text.text = "%d/%d" % [int(current), int(max)]
	
	# Color coding
	if current / max < 0.25:
		health_bar.tint_progress = Color(1, 0.3, 0.3)
	elif current / max < 0.5:
		health_bar.tint_progress = Color(1, 0.7, 0.2)
	else:
		health_bar.tint_progress = Color(0.3, 1, 0.4)

func _on_stamina_changed(current: float, max: float) -> void:
	stamina_bar.max_value = max
	stamina_bar.value = current
	stamina_text.text = "%d/%d" % [int(current), int(max)]

func _on_hunger_changed(current: float, max: float) -> void:
	hunger_bar.max_value = max
	hunger_bar.value = current
	hunger_text.text = "%d/%d" % [int(current), int(max)]
	
	if current / max < 0.2:
		hunger_bar.tint_progress = Color(1, 0.3, 0.3)
	elif current / max < 0.5:
		hunger_bar.tint_progress = Color(1, 0.7, 0.2)
	else:
		hunger_bar.tint_progress = Color(0.4, 0.8, 0.3)

func _update_weapon_display() -> void:
	var weapon_db = load("res://resources/data/weapon_data.tres")
	if weapon_db and GameManager.equipped_weapon in weapon_db.weapons:
		var wd = weapon_db.weapons[GameManager.equipped_weapon]
		weapon_name.text = wd.get("display_name", GameManager.equipped_weapon)
		
		# Check if ranged weapon
		var is_ranged = wd.get("type", "") == "thrown"
		ammo_slot.visible = is_ranged
		if is_ranged:
			# TODO: Get current ammo from weapon resource
			ammo_count.text = "10"
		
		# Durability
		# TODO: Get from weapon resource
		weapon_durability.value = 100

func _show_notification(message: String, duration: float, type: String) -> void:
	var notif = Label.new()
	notif.text = message
	notif.horizontal_alignment = 1
	notif.custom_font_sizes.font_size = 16
	notif.autowrap_mode = 2
	
	match type:
		"success": notif.add_theme_color_override("font_color", Color(0.3, 1, 0.4))
		"warning": notif.add_theme_color_override("font_color", Color(1, 0.7, 0.2))
		"error": notif.add_theme_color_override("font_color", Color(1, 0.3, 0.3))
		_: notif.add_theme_color_override("font_color", Color(1, 0.95, 0.8))
	
	notifications.add_child(notif)
	
	# Animate in
	notif.modulate.a = 0.0
	var tween = notif.create_tween()
	tween.tween_property(notif, "modulate:a", 1.0, 0.2).set_trans(Tween.TRANS_QUAD)
	
	# Auto remove
	var remove_tween = notif.create_tween()
	remove_tween.tween_callback(Callable(notif, "queue_free")).set_delay(duration)
	remove_tween.tween_property(notif, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_delay(duration - 0.3)

func _show_tutorial_step(step_id: String) -> void:
	# Show contextual tutorial prompt
	var tutorial_data = {
		"move": "Use [WASD] or [L-Stick] to move",
		"camera": "Move [Mouse] or [R-Stick] to look around",
		"dodge": "Press [Space] / [A] to dodge",
		"light_attack": "Click [LMB] / [X] for light attack",
		"heavy_attack": "Click [RMB] / [Y] for heavy attack",
		"throw": "Press [Q] / [B] to throw",
		"lock_on": "Press [Shift] / [L3] to lock on",
		"crouch": "Hold [Ctrl] / [L-Stick Click] to crouch/track",
		"interact": "Press [E] / [R-Stick Click] to interact",
		"heal": "Press [F] / [LB] for quick heal",
		"radial": "Hold [T] / [RB] for radial menu"
	}
	
	if step_id in tutorial_data:
		interaction_prompt.text = tutorial_data[step_id]
		interaction_prompt.visible = true
		interaction_prompt.modulate.a = 0.0
		var tween = interaction_prompt.create_tween()
		tween.tween_property(interaction_prompt, "modulate:a", 0.9, 0.3)

func _hide_tutorial_step(step_id: String) -> void:
	var tween = interaction_prompt.create_tween()
	tween.tween_property(interaction_prompt, "modulate:a", 0.0, 0.3)
	tween.tween_callback(Callable(self, "_hide_prompt")).set_delay(0.3)

func _hide_prompt() -> void:
	interaction_prompt.visible = false

func _on_radial_menu_open(slot_data: Array[Dictionary]) -> void:
	# TODO: Instantiate radial menu UI
	pass

func _on_radial_menu_close() -> void:
	# TODO: Close radial menu UI
	pass

func show_interaction_prompt(text: String) -> void:
	interaction_prompt.text = text
	interaction_prompt.visible = true
	interaction_prompt.modulate.a = 0.0
	var tween = interaction_prompt.create_tween()
	tween.tween_property(interaction_prompt, "modulate:a", 0.9, 0.2)

func hide_interaction_prompt() -> void:
	var tween = interaction_prompt.create_tween()
	tween.tween_property(interaction_prompt, "modulate:a", 0.0, 0.2)
	tween.tween_callback(Callable(self, "_hide_prompt")).set_delay(0.2)

func set_objective(text: String, show: bool = true) -> void:
	objective_text.text = text
	objective_text.visible = show
	if show:
		objective_text.modulate.a = 0.0
		var tween = objective_text.create_tween()
		tween.tween_property(objective_text, "modulate:a", 1.0, 0.5)

func set_lock_on_visible(visible: bool) -> void:
	lock_on_indicator.visible = visible
	if visible:
		# Pulse animation
		var tween = lock_on_ring.create_tween()
		tween.set_loops()
		tween.tween_property(lock_on_ring, "scale", Vector2(1.2, 1.2), 0.8).set_trans(Tween.TRANS_SINE)
		tween.tween_property(lock_on_ring, "scale", Vector2(1.0, 1.0), 0.8).set_trans(Tween.TRANS_SINE)
	else:
		lock_on_ring.scale = Vector2(1.0, 1.0)

func set_tracking_vision(active: bool) -> void:
	tracking_overlay.visible = active
	if active:
		tracking_overlay.modulate.a = 0.0
		var tween = tracking_overlay.create_tween()
		tween.tween_property(tracking_overlay, "modulate:a", 0.15, 0.5)
	else:
		var tween = tracking_overlay.create_tween()
		tween.tween_property(tracking_overlay, "modulate:a", 0.0, 0.5)
		tween.tween_callback(Callable(self, "_hide_tracking")).set_delay(0.5)

func _hide_tracking() -> void:
	if not tracking_overlay.visible:
		tracking_overlay.modulate.a = 0.0