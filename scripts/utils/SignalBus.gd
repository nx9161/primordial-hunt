extends Node

static var instance: SignalBus

## Game flow signals
signal game_started
signal game_paused
signal game_resumed
signal game_over
signal return_to_title

## Player signals
signal player_spawned(player: Node3D)
signal player_damaged(amount: float, source: Node)
signal player_healed(amount: float)
signal player_stamina_changed(current: float, max: float)
signal player_hunger_changed(current: float, max: float)
signal player_died
signal player_respawned(position: Vector3)

## Combat signals
signal attack_started(weapon_type: String, charge_level: float)
signal attack_hit(target: Node, damage: float, hit_point: Vector3, hit_normal: Vector3, attack_type: String)
signal attack_blocked(target: Node, damage: float)
signal attack_parried(attacker: Node, defender: Node)
signal dodge_performed(direction: Vector3)
signal weapon_swung(weapon_type: String)

## Beast signals
signal beast_spawned(beast: Node)
signal beast_state_changed(beast: Node, old_state: String, new_state: String)
signal beast_alerted(beast: Node, target: Node)
signal beast_enraged(beast: Node)
signal beast_fleeing(beast: Node)
signal beast_staggered(beast: Node, duration: float)
signal beast_damaged(beast: Node, amount: float, hit_point: Vector3, attack_type: String)
signal beast_killed(beast: Node, killer: Node)
signal beast_loot_dropped(beast: Node, position: Vector3, loot: Array[Dictionary])

## Tracking signals
signal track_discovered(track_type: int, position: Vector3, beast_id: String, age: float)
signal track_lost(track_type: int, position: Vector3)
signal tracking_mode_toggled(enabled: bool)
signal clue_found(clue_type: String, position: Vector3, data: Dictionary)

## Crafting/Progression signals
signal item_crafted(item_id: String, amount: int)
signal weapon_upgraded(weapon_id: String, new_level: int)
signal armor_upgraded(armor_id: String, new_level: int)
signal recipe_unlocked(recipe_id: String)
signal region_discovered(region_name: String)
signal tower_progress_changed(progress: float)
signal fast_travel_unlocked(location_id: String)

## UI signals
signal hud_update_health(current: float, max: float)
signal hud_update_stamina(current: float, max: float)
signal hud_update_hunger(current: float, max: float)
signal hud_show_notification(message: String, duration: float, type: String)
signal hud_show_tutorial_step(step_id: String)
signal hud_hide_tutorial_step(step_id: String)
signal radial_menu_open(slot_data: Array[Dictionary])
signal radial_menu_close
signal crafting_menu_open
signal crafting_menu_close
signal map_open
signal map_close
signal pause_menu_open
signal pause_menu_close
signal settings_changed(category: String)
signal hud_show_interaction_prompt(message: String)
signal hud_hide_interaction_prompt
signal screen_shake_requested(intensity: float, duration: float, frequency: float)
signal hit_pause_requested(duration: float)
signal damage_indicator_requested(position: Vector3, damage: float, is_critical: bool, is_weak_point: bool)
signal hit_effect_requested(effect_type: String, position: Vector3, normal: Vector3, scale: float)

## World signals
signal region_entered(region_name: String)
signal region_exited(region_name: String)
signal weather_changed(weather_type: String, intensity: float)
signal time_of_day_changed(hour: float)
signal campfire_lit(position: Vector3)
signal campfire_extinguished(position: Vector3)
signal shortcut_unlocked(shortcut_id: String)

## System signals
signal save_requested
signal load_requested
signal accessibility_toggled(enabled: bool)
signal photo_mode_toggled(enabled: bool)

## Input signals
signal input_action_remapped(action: String, new_event: InputEvent)
signal input_preset_loaded(preset_name: String)

func _ready() -> void:
	instance = self