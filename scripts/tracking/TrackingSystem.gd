extends RefCounted

class_name TrackingSystem

## Track types
enum TrackType {
	FOOTPRINT,
	DROPPINGS,
	BROKEN_FOLIAGE,
	BLOOD_TRAIL,
	CALL,
	SCENT,
	FEEDING_SITE,
	RESTING_SITE,
	TERRITORY_MARK
}

## Track freshness
enum Freshness {
	VERY_FRESH,    # < 1 hour
	FRESH,         # 1-3 hours
	RECENT,        # 3-6 hours
	OLD,           # 6-12 hours
	VERY_OLD       # > 12 hours
}

static func create_track(track_type: TrackType, position: Vector3, beast_id: String, age_hours: float = 0.0, data: Dictionary = {}) -> Dictionary:
	var freshness = _calculate_freshness(age_hours)
	var track_data = {
		"id": "track_%s_%d" % [beast_id, Time.get_ticks_msec()],
		"type": track_type,
		"position": position,
		"beast_id": beast_id,
		"age_hours": age_hours,
		"freshness": freshness,
		"timestamp": Time.get_unix_time_from_system(),
		"data": data,
		"visible": true,
		"highlighted": false
	}
	return track_data

static func _calculate_freshness(age_hours: float) -> Freshness:
	if age_hours < 1.0:
		return Freshness.VERY_FRESH
	elif age_hours < 3.0:
		return Freshness.FRESH
	elif age_hours < 6.0:
		return Freshness.RECENT
	elif age_hours < 12.0:
		return Freshness.OLD
	else:
		return Freshness.VERY_OLD

static func get_track_visibility(track: Dictionary, player_tracking_level: int, is_crouching: bool, is_using_tracking_vision: bool) -> bool:
	var base_visibility = track.visible
	if not base_visibility:
		return false
	
	var freshness = track.freshness
	var freshness_mod = 1.0
	match freshness:
		Freshness.VERY_FRESH: freshness_mod = 1.5
		Freshness.FRESH: freshness_mod = 1.2
		Freshness.RECENT: freshness_mod = 1.0
		Freshness.OLD: freshness_mod = 0.7
		Freshness.VERY_OLD: freshness_mod = 0.4
	
	var skill_mod = 1.0 + player_tracking_level * 0.15
	var crouch_mod = 1.2 if is_crouching else 1.0
	var vision_mod = 2.0 if is_using_tracking_vision else 1.0
	
	var total_visibility = freshness_mod * skill_mod * crouch_mod * vision_mod
	
	# Very old tracks need tracking vision or high skill
	if freshness == Freshness.VERY_OLD and not is_using_tracking_vision and player_tracking_level < 3:
		return false
	
	return randf() < min(total_visibility, 1.0)

static func get_track_description(track: Dictionary, beast_data: Dictionary) -> String:
	var track_type = track.type
	var beast_name = beast_data.get("display_name", "Unknown Beast")
	var age = track.age_hours
	var data = track.data
	
	var descriptions = {
		TrackType.FOOTPRINT: "%s tracks. %s" % [beast_name, data.get("description", "Fresh prints in the soil.")],
		TrackType.DROPPINGS: "%s droppings. %s" % [beast_name, data.get("description", "Recent leavings.")],
		TrackType.BROKEN_FOLIAGE: "Broken vegetation. %s" % [data.get("description", "Something large passed through here.")],
		TrackType.BLOOD_TRAIL: "Blood trail. %s" % [data.get("description", "Fresh blood - a wounded beast.")],
		TrackType.CALL: "Distant call heard. %s" % [data.get("description", "Echoes across the land.")],
		TrackType.SCENT: "Strong scent. %s" % [data.get("description", "Musky, wild odor.")],
		TrackType.FEEDING_SITE: "Feeding site. %s" % [data.get("description", "Remains of a meal.")],
		TrackType.RESTING_SITE: "Resting spot. %s" % [data.get("description", "Flattened grass, warm earth.")],
		TrackType.TERRITORY_MARK: "Territory marking. %s" % [data.get("description", "Clawed trees, scent posts.")]
	}
	
	var base_desc = descriptions.get(track_type, "Unknown sign.")
	
	# Add freshness info
	var freshness_text = {
		Freshness.VERY_FRESH: " (Moments old)",
		Freshness.FRESH: " (Less than an hour)",
		Freshness.RECENT: " (A few hours old)",
		Freshness.OLD: " (Half a day or more)",
		Freshness.VERY_OLD: " (Days old, faded)"
	}
	
	return base_desc + freshness_text.get(track.freshness, "")

static func get_track_color(track: Dictionary) -> Color:
	var freshness = track.freshness
	match freshness:
		Freshness.VERY_FRESH: return Color(0.2, 1.0, 0.3, 1.0)      # Bright green
		Freshness.FRESH: return Color(0.5, 1.0, 0.2, 0.9)           # Green
		Freshness.RECENT: return Color(1.0, 0.9, 0.2, 0.8)          # Yellow
		Freshness.OLD: return Color(1.0, 0.5, 0.1, 0.7)             # Orange
		Freshness.VERY_OLD: return Color(0.8, 0.4, 0.2, 0.5)        # Brown/faded
		_: return Color(1.0, 1.0, 1.0, 0.5)

static func get_track_size(track: Dictionary, beast_size: String) -> float:
	var base_size = 1.0
	match beast_size:
		"small": base_size = 0.5
		"medium": base_size = 1.0
		"large": base_size = 1.5
		"colossal": base_size = 3.0
	
	var freshness = track.freshness
	var size_mod = 1.0
	match freshness:
		Freshness.VERY_FRESH: size_mod = 1.2
		Freshness.FRESH: size_mod = 1.1
		Freshness.RECENT: size_mod = 1.0
		Freshness.OLD: size_mod = 0.9
		Freshness.VERY_OLD: size_mod = 0.7
	
	return base_size * size_mod

static func age_tracks(tracks: Array[Dictionary], delta_hours: float) -> void:
	for track in tracks:
		track.age_hours += delta_hours
		track.freshness = _calculate_freshness(track.age_hours)
		# Hide very old tracks
		if track.freshness == Freshness.VERY_OLD and track.age_hours > 24.0:
			track.visible = false

static func find_tracks_in_radius(tracks: Array[Dictionary], center: Vector3, radius: float) -> Array[Dictionary]:
	var found = []
	for track in tracks:
		if track.visible and center.distance_to(track.position) <= radius:
			found.append(track)
	return found

static func get_oldest_track(tracks: Array[Dictionary]) -> Dictionary:
	var oldest = null
	var max_age = -1.0
	for track in tracks:
		if track.visible and track.age_hours > max_age:
			max_age = track.age_hours
			oldest = track
	return oldest

static func get_freshest_track(tracks: Array[Dictionary]) -> Dictionary:
	var freshest = null
	var min_age = INF
	for track in tracks:
		if track.visible and track.age_hours < min_age:
			min_age = track.age_hours
			freshest = track
	return freshest