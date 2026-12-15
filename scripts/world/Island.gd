extends Node3D

class_name Island

@onready var regions: Node3D = %Regions
@onready var beasts_node: Node3D = %Beasts
@onready var campfires_node: Node3D = %Campfires
@onready var resource_nodes_node: Node3D = %ResourceNodes
@onready var global_light: DirectionalLight3D = %GlobalLight
@onready var environment: WorldEnvironment = %Environment

var region_data: Dictionary = {}
var current_region: String = "jungle_ravines"
var active_beasts: Array[Node] = []
var campfires: Dictionary = {}
var time_of_day: float = 12.0  # 0-24
var day_duration: float = 1200.0  # 20 minutes real time = 24 hours game time
var weather: String = "clear"
var weather_intensity: float = 0.0

func _ready() -> void:
	var region_db = load("res://resources/data/region_data.tres")
	if region_db:
		region_data = region_db.regions
	
	_load_region_geometry()
	_spawn_campfires()
	_spawn_resource_nodes()
	_spawn_initial_beasts()
	
	SignalBus.region_entered.connect(_on_region_entered)
	SignalBus.region_exited.connect(_on_region_exited)
	SignalBus.time_of_day_changed.connect(_on_time_changed)
	SignalBus.weather_changed.connect(_on_weather_changed)
	SignalBus.campfire_lit.connect(_on_campfire_lit)
	SignalBus.beast_killed.connect(_on_beast_killed)

func _process(delta: float) -> void:
	_update_time_of_day(delta)
	_update_weather(delta)
	_update_lighting()
	_update_beasts(delta)

func _load_region_geometry() -> void:
	# TODO: Load actual terrain meshes for each region
	# For now, create placeholder collision boxes
	for region_id in region_data:
		var region_node = regions.get_node_or_null(region_id)
		if not region_node:
			region_node = Node3D.new()
			region_node.name = region_id
			regions.add_child(region_node)
		
		# Add collision shape for region bounds
		var region_info = region_data[region_id]
		# Simplified: just mark region as loaded
		region_node.set_meta("region_data", region_info)

func _spawn_campfires() -> void:
	for region_id in region_data:
		var region = region_data[region_id]
		for campfire_name in region.get("campfire_locations", []):
			var campfire_scene = load("res://scenes/world/Campfire.tscn")
			if campfire_scene:
				var campfire = campfire_scene.instantiate()
				campfire.name = campfire_name
				campfire.set_meta("region", region_id)
				campfires_node.add_child(campfire)
				campfires["%s/%s" % [region_id, campfire_name]] = campfire
				
				# Position based on name (placeholder)
				campfire.global_position = _get_campfire_position(region_id, campfire_name)

func _get_campfire_position(region_id: String, campfire_name: String) -> Vector3:
	# Placeholder positions
	var positions = {
		"jungle_ravines": {
			"crash_site": Vector3(0, 0, 0),
			"ravine_overlook": Vector3(200, 10, -150),
			"hidden_cave_1": Vector3(-100, 5, 100)
		},
		"black_sand_coast": {
			"shipwreck": Vector3(500, 0, 0),
			"obsidian_cliffs": Vector3(600, 20, -100),
			"hidden_cave_2": Vector3(400, 10, 150)
		},
		"steaming_springs": {
			"mineral_terraces": Vector3(-200, 15, 300),
			"hidden_cave_3": Vector3(-300, 10, 400)
		},
		"lava_fields": {
			"cooling_crust_bridge": Vector3(800, 30, 100),
			"hidden_cave_4": Vector3(700, 25, -50)
		},
		"high_caldera_paths": {
			"final_campfire": Vector3(0, 500, 0),
			"ancient_shrine": Vector3(50, 510, -50)
		}
	}
	return positions.get(region_id, {}).get(campfire_name, Vector3.ZERO)

func _spawn_resource_nodes() -> void:
	for region_id in region_data:
		var region = region_data[region_id]
		for resource_type in region.get("resources", {}):
			var resource_info = region.resources[resource_type]
			var node_count = int(resource_info.get("nodes", 5) * resource_info.get("abundance", 0.5))
			
			for i in range(node_count):
				var node_scene = load("res://scenes/world/ResourceNode.tscn")
				if node_scene:
					var node = node_scene.instantiate()
					node.name = "%s_%d" % [resource_type, i]
					node.set_meta("resource_type", resource_type)
					node.set_meta("region", region_id)
					resource_nodes_node.add_child(node)
					
					# Random position within region bounds
					node.global_position = _get_random_resource_position(region_id)

func _get_random_resource_position(region_id: String) -> Vector3:
	# Placeholder - would use actual region bounds
	var centers = {
		"jungle_ravines": Vector3(0, 0, 0),
		"black_sand_coast": Vector3(500, 0, 0),
		"steaming_springs": Vector3(-200, 15, 300),
		"lava_fields": Vector3(800, 30, 100),
		"high_caldera_paths": Vector3(0, 500, 0)
	}
	var center = centers.get(region_id, Vector3.ZERO)
	return center + Vector3(randf_range(-300, 300), 0, randf_range(-300, 300))

func _spawn_initial_beasts() -> void:
	for region_id in region_data:
		var region = region_data[region_id]
		for beast_id in region.get("beast_populations", {}):
			var pop = region.beast_populations[beast_id]
			var count = pop.get("count", 1)
			
			for i in range(count):
				call_deferred("_spawn_beast", beast_id, region_id, i)

func _spawn_beast(beast_id: String, region_id: String, index: int) -> void:
	var beast_scene = load("res://scenes/beasts/%s.tscn" % beast_id)
	if not beast_scene:
		beast_scene = load("res://scenes/beasts/BeastBase.tscn")
	
	if beast_scene:
		var beast = beast_scene.instantiate()
		beast.name = "%s_%d" % [beast_id, index]
		beast.set_meta("beast_id", beast_id)
		beast.set_meta("region", region_id)
		beasts_node.add_child(beast)
		active_beasts.append(beast)
		
		# Position in region
		var pos = _get_random_beast_position(region_id)
		beast.global_position = pos
		
		# Initialize beast
		if beast.has_method("initialize"):
			beast.initialize(beast_id, region_id)

func _get_random_beast_position(region_id: String) -> Vector3:
	var centers = {
		"jungle_ravines": Vector3(0, 0, 0),
		"black_sand_coast": Vector3(500, 0, 0),
		"steaming_springs": Vector3(-200, 15, 300),
		"lava_fields": Vector3(800, 30, 100),
		"high_caldera_paths": Vector3(0, 500, 0)
	}
	var center = centers.get(region_id, Vector3.ZERO)
	return center + Vector3(randf_range(-400, 400), 0, randf_range(-400, 400))

func _update_time_of_day(delta: float) -> void:
	time_of_day += (24.0 / day_duration) * delta
	if time_of_day >= 24.0:
		time_of_day -= 24.0
	SignalBus.time_of_day_changed.emit(time_of_day)

func _update_weather(delta: float) -> void:
	# Simple weather system
	if randf() < 0.0001 * delta:
		_change_weather()

func _change_weather() -> void:
	var region = region_data.get(current_region, {})
	var weathers = region.get("weather", ["clear"])
	weather = weathers[randi() % weathers.size()]
	weather_intensity = randf_range(0.3, 1.0)
	SignalBus.weather_changed.emit(weather, weather_intensity)

func _update_lighting() -> void:
	# Sun position based on time
	var sun_lat = MathUtils.remap(MathUtils.wrap(time_of_day - 6.0, 0.0, 24.0), 0.0, 24.0, -0.5, 0.5)
	var sun_lon = MathUtils.remap(MathUtils.wrap(time_of_day - 6.0, 0.0, 24.0), 0.0, 24.0, -1.0, 1.0)
	
	# Update sky
	var sky = environment.background_sky
	if sky:
		sky.sun_latitude = sun_lat
		sky.sun_longitude = sun_lon
	
	# Update light
	global_light.rotation.x = -sun_lat * PI
	global_light.rotation.y = sun_lon * PI
	
	# Light intensity based on time
	var intensity = 1.0
	if time_of_day < 5.0 or time_of_day > 21.0:
		intensity = 0.1
	elif time_of_day < 7.0:
		intensity = MathUtils.remap(time_of_day, 5.0, 7.0, 0.1, 1.0)
	elif time_of_day > 19.0:
		intensity = MathUtils.remap(time_of_day, 19.0, 21.0, 1.0, 0.1)
	
	global_light.light_energy = 4.0 * intensity
	global_light.light_color = Color(1.0, 0.95, 0.8).lerp(Color(0.2, 0.2, 0.4), 1.0 - intensity)

func _update_beasts(delta: float) -> void:
	# Clean up dead beasts
	var alive_beasts = []
	for beast in active_beasts:
		if is_instance_valid(beast):
			alive_beasts.append(beast)
	active_beasts = alive_beasts
	
	# Spawn new beasts if needed (simplified)
	if active_beasts.size() < 10 and randf() < 0.001 * delta:
		var region_ids = region_data.keys()
		var region_id = region_ids[randi() % region_ids.size()]
		var region = region_data[region_id]
		var beast_ids = region.get("beast_populations", {}).keys()
		if beast_ids.size() > 0:
			var beast_id = beast_ids[randi() % beast_ids.size()]
			_spawn_beast(beast_id, region_id, active_beasts.size())

func _on_region_entered(region_name: String) -> void:
	current_region = region_name
	GameManager.current_region = region_name
	GameManager.discover_region(region_name)
	
	# Show region name
	SignalBus.hud_show_notification.emit("Entered %s" % region_data.get(region_name, {}).get("display_name", region_name), 3.0, "info")

func _on_region_exited(region_name: String) -> void:
	pass

func _on_time_changed(hour: float) -> void:
	pass

func _on_weather_changed(weather_type: String, intensity: float) -> void:
	# Apply weather effects
	pass

func _on_campfire_lit(position: Vector3) -> void:
	GameManager.campfire_position = position
	SignalBus.hud_show_notification.emit("Campfire lit. Fast travel available.", 3.0, "success")

func _on_beast_killed(beast: Node, killer: Node) -> void:
	if beast in active_beasts:
		active_beasts.erase(beast)
	
	var beast_id = beast.get_meta("beast_id", "")
	if beast_id:
		GameManager.record_hunt(beast_id)
	
	# Check for tower progress
	_check_tower_progress(beast_id)

func _check_tower_progress(beast_id: String) -> void:
	# Major beasts advance tower progress
	var major_beasts = ["mammoth", "sabertooth", "lava_wyrm"]
	if beast_id in major_beasts:
		GameManager.update_tower_progress(0.15)