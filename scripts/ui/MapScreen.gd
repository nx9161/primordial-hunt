extends Control

class_name MapScreen

@onready var region_tabs: TabBar = %RegionTabs
@onready var map_texture: TextureRect = %MapTexture
@onready var markers_layer: Control = %MarkersLayer
@onready var close_btn: Button = %CloseBtn

var region_data: Dictionary = {}
var current_region: String = "jungle_ravines"
var markers: Dictionary = {}

func _ready() -> void:
	close_btn.pressed.connect(_on_close)
	region_tabs.tab_changed.connect(_on_region_changed)
	
	var region_db = load("res://resources/data/region_data.tres")
	if region_db:
		region_data = region_db.regions
	
	_load_region_map()
	_spawn_markers()

func _on_close() -> void:
	AudioManager.play_sfx(preload("res://resources/audio/sfx/ui_back.wav"))
	GameManager.change_state(GameManager.GameState.PLAYING)
	visible = false

func _on_region_changed(tab_idx: int) -> void:
	var regions = ["jungle_ravines", "black_sand_coast", "steaming_springs", "lava_fields", "high_caldera_paths", "signal_tower"]
	if tab_idx < regions.size():
		current_region = regions[tab_idx]
		_load_region_map()
		_spawn_markers()

func _load_region_map() -> void:
	# TODO: Load actual map texture for region
	# For now, use a placeholder
	map_texture.texture = null
	map_texture.color = Color(0.1, 0.08, 0.12, 1)

func _spawn_markers() -> void:
	# Clear existing markers
	for child in markers_layer.get_children():
		child.queue_free()
	markers.clear()
	
	var region = region_data.get(current_region, {})
	if not region:
		return
	
	var map_size = map_texture.get_rect().size
	if map_size == Vector2.ZERO:
		map_size = Vector2(800, 600)
	
	# Campfires
	for campfire in region.get("campfire_locations", []):
		_add_marker(campfire, "campfire", Color(1, 0.6, 0.2), map_size)
	
	# Fast travel
	for ft in region.get("fast_travel_points", []):
		_add_marker(ft, "fast_travel", Color(0.3, 1, 0.5), map_size)
	
	# Landmarks
	for landmark in region.get("landmarks", []):
		_add_marker(landmark, "landmark", Color(0.8, 0.8, 0.8), map_size)
	
	# Player position
	if GameManager.current_region == current_region:
		var player = get_tree().root.get_node("Main/Player")
		if player:
			_add_marker("player", "player", Color(1, 1, 0.3), map_size, player.global_position)

func _add_marker(id: String, type: String, color: Color, map_size: Vector2, world_pos: Vector3 = Vector3.ZERO) -> void:
	var marker = TextureRect.new()
	marker.custom_minimum_size = Vector2(16, 16)
	marker.stretch_mode = 1
	
	# Create a simple colored circle as texture
	var img = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for x in range(16):
		for y in range(16):
			var dx = x - 7.5
			var dy = y - 7.5
			if dx*dx + dy*dy < 49:
				img.set_pixel(x, y, color)
	var tex = ImageTexture.create_from_image(img)
	marker.texture = tex
	
	# Position on map (simplified - would need world-to-map conversion)
	var pos = _world_to_map(world_pos, map_size) if world_pos != Vector3.ZERO else Vector2(randf_range(100, 700), randf_range(100, 500))
	marker.position = pos - Vector2(8, 8)
	
	markers_layer.add_child(marker)
	markers[id] = marker

func _world_to_map(world_pos: Vector3, map_size: Vector2) -> Vector2:
	# Simplified conversion - would need actual region bounds
	return Vector2(
		(world_pos.x + 500) / 1000.0 * map_size.x,
		(world_pos.z + 500) / 1000.0 * map_size.y
	)

func _on_visibility_changed() -> void:
	if visible:
		close_btn.grab_focus()
		InputManager.set_mouse_mode(InputManager.MOUSE_MODE_VISIBLE)
	else:
		InputManager.set_mouse_mode(InputManager.MOUSE_MODE_CAPTURED)