extends Control

class_name SettingsMenu

@onready var master_vol: HSlider = %MasterVol
@onready var master_label: Label = %MasterLabel
@onready var music_vol: HSlider = %MusicVol
@onready var music_label: Label = %MusicLabel
@onready var sfx_vol: HSlider = %SFXVol
@onready var sfx_label: Label = %SFXLabel
@onready var sensitivity: HSlider = %Sensitivity
@onready var sensitivity_label: Label = %SensitivityLabel
@onready var invert_y: CheckBox = %InvertY
@onready var vibration: CheckBox = %Vibration
@onready var remap_btn: Button = %RemapBtn
@onready var fullscreen: CheckBox = %Fullscreen
@onready var vsync: CheckBox = %VSync
@onready var fps_limit: OptionButton = %FPSLimit
@onready var quality: OptionButton = %Quality
@onready var difficulty: OptionButton = %Difficulty
@onready var auto_save: CheckBox = %AutoSave
@onready var show_damage: CheckBox = %ShowDamageNumbers
@onready var show_tracking: CheckBox = %ShowTrackingHints
@onready var high_contrast: CheckBox = %HighContrast
@onready var large_text: CheckBox = %LargeText
@onready var color_blind: OptionButton = %ColorBlind
@onready var subtitle_size: HSlider = %SubtitleSize
@onready var reduce_motion: CheckBox = %ReduceMotion
@onready var auto_target: CheckBox = %AutoTarget
@onready var defaults_btn: Button = %DefaultsBtn
@onready var apply_btn: Button = %ApplyBtn
@onready var back_btn: Button = %BackBtn
@onready var tab_bar: TabBar = %TabBar

func _ready() -> void:
	master_vol.value_changed.connect(_on_master_vol_changed)
	music_vol.value_changed.connect(_on_music_vol_changed)
	sfx_vol.value_changed.connect(_on_sfx_vol_changed)
	sensitivity.value_changed.connect(_on_sensitivity_changed)
	invert_y.toggled.connect(_on_invert_y_toggled)
	vibration.toggled.connect(_on_vibration_toggled)
	remap_btn.pressed.connect(_on_remap)
	fullscreen.toggled.connect(_on_fullscreen_toggled)
	vsync.toggled.connect(_on_vsync_toggled)
	fps_limit.item_selected.connect(_on_fps_limit_changed)
	quality.item_selected.connect(_on_quality_changed)
	difficulty.item_selected.connect(_on_difficulty_changed)
	auto_save.toggled.connect(_on_auto_save_toggled)
	show_damage.toggled.connect(_on_show_damage_toggled)
	show_tracking.toggled.connect(_on_show_tracking_toggled)
	high_contrast.toggled.connect(_on_high_contrast_toggled)
	large_text.toggled.connect(_on_large_text_toggled)
	color_blind.item_selected.connect(_on_color_blind_changed)
	subtitle_size.value_changed.connect(_on_subtitle_size_changed)
	reduce_motion.toggled.connect(_on_reduce_motion_toggled)
	auto_target.toggled.connect(_on_auto_target_toggled)
	defaults_btn.pressed.connect(_on_defaults)
	apply_btn.pressed.connect(_on_apply)
	back_btn.pressed.connect(_on_back)
	tab_bar.tab_changed.connect(_on_tab_changed)
	
	_load_settings()

func _load_settings() -> void:
	master_vol.value = GameManager.master_volume
	music_vol.value = GameManager.music_volume
	sfx_vol.value = GameManager.sfx_volume
	sensitivity.value = GameManager.camera_sensitivity
	invert_y.button_pressed = GameManager.invert_y
	vibration.button_pressed = GameManager.vibration_enabled
	
	_update_labels()

func _update_labels() -> void:
	master_label.text = "Master Volume: %d%%" % int(GameManager.master_volume * 100)
	music_label.text = "Music Volume: %d%%" % int(GameManager.music_volume * 100)
	sfx_label.text = "SFX Volume: %d%%" % int(GameManager.sfx_volume * 100)
	sensitivity_label.text = "Camera Sensitivity: %.2f" % GameManager.camera_sensitivity

func _on_master_vol_changed(value: float) -> void:
	GameManager.master_volume = value
	GameManager.apply_settings()
	master_label.text = "Master Volume: %d%%" % int(value * 100)

func _on_music_vol_changed(value: float) -> void:
	GameManager.music_volume = value
	GameManager.apply_settings()
	music_label.text = "Music Volume: %d%%" % int(value * 100)

func _on_sfx_vol_changed(value: float) -> void:
	GameManager.sfx_volume = value
	GameManager.apply_settings()
	sfx_label.text = "SFX Volume: %d%%" % int(value * 100)

func _on_sensitivity_changed(value: float) -> void:
	GameManager.camera_sensitivity = value
	sensitivity_label.text = "Camera Sensitivity: %.2f" % value

func _on_invert_y_toggled(pressed: bool) -> void:
	GameManager.invert_y = pressed

func _on_vibration_toggled(pressed: bool) -> void:
	GameManager.vibration_enabled = pressed

func _on_remap() -> void:
	# TODO: Open control remapping screen
	SignalBus.hud_show_notification.emit("Control remapping coming soon", 2.0, "info")

func _on_fullscreen_toggled(pressed: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if pressed else DisplayServer.WINDOW_MODE_WINDOWED)

func _on_vsync_toggled(pressed: bool) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if pressed else DisplayServer.VSYNC_DISABLED)

func _on_fps_limit_changed(idx: int) -> void:
	var limits = [30, 60, 120, 144, 0]
	Engine.max_fps = limits[idx]

func _on_quality_changed(idx: int) -> void:
	# TODO: Apply quality settings
	pass

func _on_difficulty_changed(idx: int) -> void:
	# TODO: Apply difficulty
	pass

func _on_auto_save_toggled(pressed: bool) -> void:
	# TODO: Save preference
	pass

func _on_show_damage_toggled(pressed: bool) -> void:
	# TODO: Save preference
	pass

func _on_show_tracking_toggled(pressed: bool) -> void:
	# TODO: Save preference
	pass

func _on_high_contrast_toggled(pressed: bool) -> void:
	GameManager.accessibility_mode = pressed
	# TODO: Apply high contrast theme

func _on_large_text_toggled(pressed: bool) -> void:
	# TODO: Apply large text scaling
	pass

func _on_color_blind_changed(idx: int) -> void:
	# TODO: Apply color blind shader
	pass

func _on_subtitle_size_changed(value: float) -> void:
	# TODO: Apply subtitle scaling
	pass

func _on_reduce_motion_toggled(pressed: bool) -> void:
	# TODO: Reduce screen shake
	pass

func _on_auto_target_toggled(pressed: bool) -> void:
	# TODO: Enable auto-target assist
	pass

func _on_defaults() -> void:
	GameManager.master_volume = 1.0
	GameManager.music_volume = 0.8
	GameManager.sfx_volume = 1.0
	GameManager.camera_sensitivity = 1.0
	GameManager.invert_y = false
	GameManager.vibration_enabled = true
	GameManager.accessibility_mode = false
	_load_settings()
	GameManager.apply_settings()

func _on_apply() -> void:
	GameManager.save_settings()
	GameManager.apply_settings()
	SignalBus.hud_show_notification.emit("Settings applied", 2.0, "success")

func _on_back() -> void:
	AudioManager.play_sfx(preload("res://resources/audio/sfx/ui_back.wav"))
	visible = false
	if GameManager.current_state == GameManager.GameState.PAUSED:
		get_parent().get_node("PauseMenu").visible = true
	else:
		get_parent().get_node("TitleScreen").visible = true

func _on_tab_changed(tab_idx: int) -> void:
	# TabContainer handles this automatically
	pass