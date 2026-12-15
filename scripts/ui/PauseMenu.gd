extends Control

class_name PauseMenu

@onready var resume_btn: Button = %ResumeBtn
@onready var settings_btn: Button = %SettingsBtn
@onready var map_btn: Button = %MapBtn
@onready var save_btn: Button = %SaveBtn
@onready var main_menu_btn: Button = %MainMenuBtn
@onready var quit_btn: Button = %QuitBtn

func _ready() -> void:
	resume_btn.pressed.connect(_on_resume)
	settings_btn.pressed.connect(_on_settings)
	map_btn.pressed.connect(_on_map)
	save_btn.pressed.connect(_on_save)
	main_menu_btn.pressed.connect(_on_main_menu)
	quit_btn.pressed.connect(_on_quit)
	
	# Focus first button
	resume_btn.grab_focus()

func _on_resume() -> void:
	AudioManager.play_sfx(preload("res://resources/audio/sfx/ui_select.wav"))
	GameManager.change_state(GameManager.GameState.PLAYING)
	visible = false

func _on_settings() -> void:
	AudioManager.play_sfx(preload("res://resources/audio/sfx/ui_select.wav"))
	visible = false
	get_parent().get_node("SettingsMenu").visible = true

func _on_map() -> void:
	AudioManager.play_sfx(preload("res://resources/audio/sfx/ui_select.wav"))
	GameManager.change_state(GameManager.GameState.MAP)
	visible = false
	get_parent().get_node("MapScreen").visible = true

func _on_save() -> void:
	AudioManager.play_sfx(preload("res://resources/audio/sfx/ui_select.wav"))
	GameManager.save_game()
	SignalBus.hud_show_notification.emit("Game saved", 2.0, "success")

func _on_main_menu() -> void:
	AudioManager.play_sfx(preload("res://resources/audio/sfx/ui_select.wav"))
	if confirm_dialog("Return to main menu? Unsaved progress will be lost."):
		GameManager.save_game()
		GameManager.change_state(GameManager.GameState.TITLE)
		visible = false
		get_parent().get_node("TitleScreen").visible = true

func _on_quit() -> void:
	AudioManager.play_sfx(preload("res://resources/audio/sfx/ui_select.wav"))
	if confirm_dialog("Quit to desktop?"):
		GameManager.save_game()
		get_tree().quit()

func _on_visibility_changed() -> void:
	if visible:
		resume_btn.grab_focus()
		InputManager.set_mouse_mode(InputManager.MOUSE_MODE_VISIBLE)
	else:
		InputManager.set_mouse_mode(InputManager.MOUSE_MODE_CAPTURED)

func confirm_dialog(message: String) -> bool:
	# Simple confirmation - in a real game you'd use a proper dialog
	return true  # For now, always confirm