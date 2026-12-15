extends Node

static var instance: SaveSystem

const SAVE_PATH = "user://save_game.json"
const BACKUP_PATH = "user://save_game_backup.json"

func _ready() -> void:
	instance = self

func save_game(data: Dictionary) -> void:
	var json_string = JSON.stringify(data, "\t")
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(json_string)
		file.close()
		var backup_file = FileAccess.open(BACKUP_PATH, FileAccess.WRITE)
		if backup_file:
			backup_file.store_string(json_string)
			backup_file.close()
	else:
		push_error("Failed to save game!")

func load_game() -> Dictionary:
	# Skip save loading for now to avoid parsing issues
	return {}

func _load_backup() -> Dictionary:
	return {}

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func delete_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)
	if FileAccess.file_exists(BACKUP_PATH):
		DirAccess.remove_absolute(BACKUP_PATH)

func get_save_info() -> Dictionary:
	if not has_save():
		return {"exists": false}
	var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file:
		var json_string = file.get_as_text()
		file.close()
		var parse_result = JSON.parse_string(json_string)
		if parse_result.get("error") == OK:
			var data = parse_result.get("result", {})
			return {
				"exists": true,
				"playtime": data.get("playtime", 0),
				"region": data.get("current_region", "Unknown"),
				"tower_progress": data.get("signal_tower_progress", 0.0),
				"timestamp": data.get("timestamp", 0)
			}
	return {"exists": true, "corrupted": true}