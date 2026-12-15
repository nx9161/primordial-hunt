extends Node3D

class_name Track

var visual: MeshInstance3D
var highlight: MeshInstance3D
var interaction_area: Area3D

var track_data: Dictionary = {}
var beast_id: String = ""
var track_type: int = 0
var age_hours: float = 0.0
var freshness: int = 0
var discovered: bool = false
var highlighted: bool = false

func _ready() -> void:
	_create_nodes()
	interaction_area.body_entered.connect(_on_body_entered)
	interaction_area.body_exited.connect(_on_body_exited)

func _create_nodes() -> void:
	# Visual mesh
	visual = MeshInstance3D.new()
	visual.name = "Visual"
	visual.visible = false
	add_child(visual)
	
	# Highlight mesh
	highlight = MeshInstance3D.new()
	highlight.name = "Highlight"
	highlight.visible = false
	add_child(highlight)
	
	# Interaction area
	interaction_area = Area3D.new()
	interaction_area.name = "InteractionArea"
	interaction_area.monitoring = true
	interaction_area.monitorable = false
	interaction_area.collision_layer = 3
	interaction_area.collision_mask = 1
	
	var shape = CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = 0.8
	interaction_area.add_child(shape)
	
	add_child(interaction_area)

func initialize(data: Dictionary) -> void:
	track_data = data
	beast_id = data.get("beast_id", "")
	track_type = data.get("type", 0)
	age_hours = data.get("age_hours", 0.0)
	freshness = data.get("freshness", 0)
	
	global_position = data.get("position", Vector3.ZERO)
	
	_setup_visual()
	
	# Auto-hide after 24 hours
	var timer = Timer.new()
	timer.wait_time = (24.0 - age_hours) * 3600.0  # Convert to seconds (scaled)
	timer.one_shot = true
	timer.timeout.connect(queue_free)
	add_child(timer)
	timer.start()

func _setup_visual() -> void:
	# Set up visual based on track type and freshness
	var colors = {
		0: Color(0.2, 1.0, 0.3),    # VERY_FRESH - green
		1: Color(0.5, 1.0, 0.2),    # FRESH - light green
		2: Color(1.0, 0.9, 0.2),    # RECENT - yellow
		3: Color(1.0, 0.5, 0.1),    # OLD - orange
		4: Color(0.8, 0.4, 0.2)     # VERY_OLD - brown
	}
	
	var color = colors.get(freshness, Color(1, 1, 1))
	
	# Create a simple decal-like mesh
	var size = _get_track_size()
	var mesh = QuadMesh.new()
	mesh.size = Vector2(size, size)
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = 1  # Alpha
	mat.cull_mode = 2  # Disabled (double-sided)
	mat.flags_unshaded = true
	
	visual.mesh = mesh
	visual.material_override = mat
	visual.rotation.x = -PI / 2
	visual.visible = true
	
	# Highlight mesh (slightly larger)
	var highlight_mesh = QuadMesh.new()
	highlight_mesh.size = Vector2(size * 1.3, size * 1.3)
	var highlight_mat = StandardMaterial3D.new()
	highlight_mat.albedo_color = Color(1, 1, 0.3, 0.5)
	highlight_mat.transparency = 1
	highlight_mat.cull_mode = 2
	highlight_mat.flags_unshaded = true
	highlight_mat.render_priority = 1
	
	highlight.mesh = highlight_mesh
	highlight.material_override = highlight_mat
	highlight.rotation.x = -PI / 2
	highlight.position.y = 0.01

func _get_track_size() -> float:
	var base_sizes = {
		0: 0.5,   # footprint
		1: 0.8,   # droppings
		2: 1.5,   # broken_foliage
		3: 0.4,   # blood_trail
		4: 2.0,   # call (large radius)
		5: 1.0,   # scent
		6: 2.0,   # feeding_site
		7: 1.5,   # resting_site
		8: 1.0    # territory_mark
	}
	
	var base = base_sizes.get(track_type, 0.5)
	
	# Size modifier by freshness
	var freshness_mult = [1.2, 1.1, 1.0, 0.9, 0.7]
	return base * freshness_mult[freshness]

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		if not discovered:
			discovered = true
			_signal_discovered()
		
		highlighted = true
		highlight.visible = true
		
		# Show track info
		var beast_db = load("res://resources/data/beast_data.tres")
		if beast_db and beast_id in beast_db.beasts:
			var desc = TrackingSystem.get_track_description(track_data, beast_db.beasts[beast_id])
			SignalBus.hud_show_notification.emit(desc, 4.0, "info")

func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		highlighted = false
		highlight.visible = false

func _signal_discovered() -> void:
	# Emit clue found signal
	var clue_types = ["footprint", "droppings", "broken_foliage", "blood_trail", "call", "scent", "feeding_site", "resting_site", "territory_mark"]
	var clue_type = clue_types[track_type] if track_type < clue_types.size() else "unknown"
	SignalBus.clue_found.emit(clue_type, global_position, track_data)

func update_freshness(new_age_hours: float) -> void:
	age_hours = new_age_hours
	var new_freshness = TrackingSystem._calculate_freshness(age_hours)
	if new_freshness != freshness:
		freshness = new_freshness
		_setup_visual()