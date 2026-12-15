extends Node

static var instance: TrackingManager

var TrackClass: Script = preload("res://scripts/tracking/Track.gd")

var active_tracks: Array[Node] = []
var track_pool: Array[Node] = []
var max_tracks: int = 200

var _tracking_system: RefCounted

func _ready() -> void:
	instance = self
	_tracking_system = load("res://scripts/tracking/TrackingSystem.gd").new()
	_preload_track_pool()
	SignalBus.track_discovered.connect(_on_track_discovered)
	SignalBus.tracking_mode_toggled.connect(_on_tracking_toggled)

func _preload_track_pool() -> void:
	for i in range(20):
		var track = _create_track_node()
		track.name = "TrackPool_%d" % i
		add_child(track)
		track.visible = false
		track_pool.append(track)

func _create_track_node() -> Node:
	var track = TrackClass.new()
	track.name = "Track"
	return track

func _on_track_discovered(track_type: int, position: Vector3, beast_id: String, age_hours: float) -> void:
	var track = _get_track_from_pool()
	if not track:
		if active_tracks.size() > 0:
			track = active_tracks[0]
			active_tracks.remove_at(0)
		else:
			return
	
	track.global_position = position
	track.initialize({
		"type": track_type,
		"position": position,
		"beast_id": beast_id,
		"age_hours": age_hours,
		"freshness": _tracking_system._calculate_freshness(age_hours),
		"data": {}
	})
	
	track.visible = true
	active_tracks.append(track)
	
	if active_tracks.size() > max_tracks:
		var oldest = active_tracks[0]
		active_tracks.remove_at(0)
		_return_track_to_pool(oldest)

func _get_track_from_pool() -> Node:
	if track_pool.size() > 0:
		return track_pool.pop_back()
	return null

func _return_track_to_pool(track: Node) -> void:
	track.visible = false
	track.global_position = Vector3.ZERO
	track_pool.append(track)

func _on_tracking_toggled(enabled: bool) -> void:
	for track in active_tracks:
		if is_instance_valid(track):
			var highlight = track.get_node_or_null("Highlight")
			if highlight:
				highlight.visible = enabled and (track.get("highlighted") or false)

func get_tracks_in_radius(position: Vector3, radius: float) -> Array[Node]:
	var result = []
	for track in active_tracks:
		if is_instance_valid(track) and track.visible:
			if position.distance_to(track.global_position) <= radius:
				result.append(track)
	return result

func get_tracks_for_beast(beast_id: String) -> Array[Node]:
	var result = []
	for track in active_tracks:
		if is_instance_valid(track) and track.visible and track.get("beast_id") == beast_id:
			result.append(track)
	return result

func clear_tracks() -> void:
	for track in active_tracks:
		if is_instance_valid(track):
			_return_track_to_pool(track)
	active_tracks.clear()