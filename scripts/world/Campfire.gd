extends StaticBody3D

class_name Campfire

@export var is_lit: bool = false
@export var fuel: float = 100.0
@export var max_fuel: float = 100.0
@export var fuel_consumption_rate: float = 0.5  # per second
@export var heal_radius: float = 5.0
@export var heal_rate: float = 10.0  # per second

@onready var fire_particles: GPUParticles3D = %FireParticles
@onready var light: OmniLight3D = %Light
@onready var interaction_area: Area3D = %InteractionArea
@onready var cooking_area: Area3D = %CookingArea
@onready var audio: AudioStreamPlayer3D = %Audio

var region: String = ""
var campfire_name: String = ""
var players_in_range: Array[Node] = []
var cooking_items: Array[Dictionary] = []

func _ready() -> void:
	region = get_meta("region", "")
	campfire_name = name
	
	interaction_area.body_entered.connect(_on_body_entered)
	interaction_area.body_exited.connect(_on_body_exited)
	cooking_area.body_entered.connect(_on_cooking_entered)
	cooking_area.body_exited.connect(_on_cooking_exited)
	
	set_lit(is_lit)

func _process(delta: float) -> void:
	if is_lit:
		fuel = max(fuel - fuel_consumption_rate * delta, 0.0)
		if fuel <= 0.0:
			extinguish()
			return
		
		_heal_nearby_players(delta)
		_process_cooking(delta)

func _heal_nearby_players(delta: float) -> void:
	for player in players_in_range:
		if is_instance_valid(player) and player.has_method("heal"):
			player.heal(heal_rate * delta)

func _process_cooking(delta: float) -> void:
	for item in cooking_items:
		item.cook_progress += delta * 10.0  # 10% per second
		if item.cook_progress >= 100.0:
			_finish_cooking(item)

func _finish_cooking(item: Dictionary) -> void:
	# Convert raw meat to cooked meat
	var raw_item = item.item_id
	var cooked_map = {
		"raptor_meat": "cooked_raptor_meat",
		"mammoth_meat": "cooked_mammoth_meat",
		"sabertooth_meat": "cooked_sabertooth_meat",
		"stag_meat": "cooked_stag_meat",
		"wyrm_meat": "cooked_wyrm_meat"
	}
	
	if raw_item in cooked_map:
		var player = item.player
		if is_instance_valid(player) and player.has_method("add_to_inventory"):
			player.add_to_inventory(cooked_map[raw_item], item.amount)
			player.remove_from_inventory(raw_item, item.amount)
			SignalBus.hud_show_notification.emit("%s cooked!" % cooked_map[raw_item].replace("_", " ").capitalize(), 2.0, "success")
	
	cooking_items.erase(item)

func set_lit(lit: bool) -> void:
	is_lit = lit
	fire_particles.emitting = lit
	light.visible = lit
	cooking_area.monitoring = lit
	
	if lit:
		audio.play()
		SignalBus.campfire_lit.emit(global_position)
	else:
		audio.stop()
		SignalBus.campfire_extinguished.emit(global_position)

func add_fuel(amount: float) -> void:
	fuel = min(fuel + amount, max_fuel)
	if not is_lit and fuel > 0:
		set_lit(true)

func extinguish() -> void:
	set_lit(false)

func can_craft() -> bool:
	return is_lit

func get_crafting_station_type() -> String:
	return "campfire"

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		players_in_range.append(body)
		SignalBus.hud_show_interaction_prompt.emit("[E] Campfire%s" % ["", " (Lit)"][int(is_lit)])

func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		players_in_range.erase(body)
		SignalBus.hud_hide_interaction_prompt.emit()

func _on_cooking_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		# Track raw meat in player inventory for cooking
		pass

func _on_cooking_exited(body: Node3D) -> void:
	pass

func interact(player: Node) -> void:
	if not is_lit:
		if player.has_item("fat", 1) or player.has_item("wood_shaft", 2):
			player.remove_from_inventory("fat", 1)
			add_fuel(30.0)
			SignalBus.hud_show_notification.emit("Campfire lit!", 2.0, "success")
		else:
			SignalBus.hud_show_notification.emit("Need fat or wood to light", 2.0, "warning")
	else:
		# Open crafting menu
		GameManager.change_state(GameManager.GameState.CRAFTING)
		get_tree().root.get_node("Main/UI/CraftingMenu").visible = true