extends Node

static var instance: AudioManager

## Audio buses - use default Godot bus indices
const BUS_MASTER = 0
const BUS_MUSIC = 1
const BUS_SFX = 2
const BUS_AMBIENT = 3
const BUS_VOICE = 4

## Audio players
var _music_player: AudioStreamPlayer = null
var _ambient_player: AudioStreamPlayer = null
var _sfx_players: Array[AudioStreamPlayer3D] = []
var _sfx_pool_size: int = 16
var _sfx_pool_index: int = 0

## Volume multipliers (0.0 to 1.0)
var _master_volume: float = 1.0
var _music_volume: float = 0.8
var _sfx_volume: float = 1.0
var _ambient_volume: float = 0.6

## Current music
var _current_music: String = ""
var _music_fade_tween: Tween = null

func _ready() -> void:
	instance = self
	_ensure_buses()
	_setup_sfx_pool()
	_apply_volumes()

func _ensure_buses() -> void:
	# Add missing buses if they don't exist
	var bus_count = AudioServer.get_bus_count()
	var bus_names = ["Master", "Music", "SFX", "Ambient", "Voice"]
	for i in range(bus_names.size()):
		if i >= bus_count:
			AudioServer.add_bus()
		AudioServer.set_bus_name(i, bus_names[i])

func _enter_tree() -> void:
	# Ensure buses exist before other autoloads try to use them
	_ensure_buses()

func _setup_sfx_pool() -> void:
	for i in range(_sfx_pool_size):
		var player = AudioStreamPlayer3D.new()
		player.bus = "SFX"
		add_child(player)
		_sfx_players.append(player)

func _apply_volumes() -> void:
	AudioServer.set_bus_volume_db(BUS_MASTER, linear_to_db(_master_volume))
	AudioServer.set_bus_volume_db(BUS_MUSIC, linear_to_db(_music_volume))
	AudioServer.set_bus_volume_db(BUS_SFX, linear_to_db(_sfx_volume))
	AudioServer.set_bus_volume_db(BUS_AMBIENT, linear_to_db(_ambient_volume))

func linear_to_db(linear: float) -> float:
	if linear <= 0.0:
		return -80.0
	return 20.0 * (log(linear) / log(10.0))

## Music
func play_music(stream: AudioStream, fade_time: float = 2.0, loop: bool = true) -> void:
	if _music_player == null:
		_music_player = AudioStreamPlayer.new()
		_music_player.bus = "Music"
		add_child(_music_player)
	
	if _music_fade_tween:
		_music_fade_tween.kill()
		_music_fade_tween = null
	
	if _music_player.playing and _current_music == stream.resource_path:
		return
	
	_current_music = stream.resource_path
	_music_player.stream = stream
	_music_player.volume_scale = 1.0
	_music_player.play()
	
	if fade_time > 0.0:
		_music_player.volume_scale = 0.0
		_music_fade_tween = create_tween()
		_music_fade_tween.tween_property(_music_player, "volume_scale", 1.0, fade_time).set_trans(Tween.TRANS_LINEAR)

func stop_music(fade_time: float = 2.0) -> void:
	if _music_player and _music_player.playing:
		if _music_fade_tween:
			_music_fade_tween.kill()
		if fade_time > 0.0:
			_music_fade_tween = create_tween()
			_music_fade_tween.tween_property(_music_player, "volume_scale", 0.0, fade_time).set_trans(Tween.TRANS_LINEAR)
			_music_fade_tween.finished.connect(_on_music_fade_finished)
		else:
			_music_player.stop()

func _on_music_fade_finished() -> void:
	if _music_player:
		_music_player.stop()

func set_music_volume(volume: float) -> void:
	_music_volume = clamp(volume, 0.0, 1.0)
	AudioServer.set_bus_volume_db(BUS_MUSIC, linear_to_db(_music_volume))

## Ambient
func play_ambient(stream: AudioStream, fade_time: float = 3.0, loop: bool = true) -> void:
	if _ambient_player == null:
		_ambient_player = AudioStreamPlayer.new()
		_ambient_player.bus = "Ambient"
		add_child(_ambient_player)
	
	if _ambient_player.playing and _ambient_player.stream == stream:
		return
	
	_ambient_player.stream = stream
	_ambient_player.play()

func stop_ambient(fade_time: float = 3.0) -> void:
	if _ambient_player and _ambient_player.playing:
		if fade_time > 0.0:
			var tween = create_tween()
			tween.tween_property(_ambient_player, "volume_scale", 0.0, fade_time).set_trans(Tween.TRANS_LINEAR)
			tween.finished.connect(_on_ambient_fade_finished)
		else:
			_ambient_player.stop()

func _on_ambient_fade_finished() -> void:
	if _ambient_player:
		_ambient_player.stop()

## SFX (2D)
func play_sfx(stream: AudioStream, volume: float = 1.0, pitch: float = 1.0) -> void:
	var player = AudioStreamPlayer.new()
	player.bus = "SFX"
	player.stream = stream
	player.volume_scale = volume * _sfx_volume
	player.pitch_scale = pitch
	player.play()
	add_child(player)
	player.finished.connect(player.queue_free.bind())

## SFX (3D)
func play_sfx_3d(stream: AudioStream, position: Vector3, volume: float = 1.0, pitch: float = 1.0, max_distance: float = 50.0) -> void:
	var player = _sfx_players[_sfx_pool_index]
	_sfx_pool_index = (_sfx_pool_index + 1) % _sfx_pool_size
	
	player.global_position = position
	player.stream = stream
	player.volume_scale = volume * _sfx_volume
	player.pitch_scale = pitch
	player.max_distance = max_distance
	player.attenuation_model = 1
	player.play()

## Volume setters (called by GameManager)
func set_master_volume(volume: float) -> void:
	_master_volume = clamp(volume, 0.0, 1.0)
	_apply_volumes()

func set_sfx_volume(volume: float) -> void:
	_sfx_volume = clamp(volume, 0.0, 1.0)
	_apply_volumes()

func set_ambient_volume(volume: float) -> void:
	_ambient_volume = clamp(volume, 0.0, 1.0)
	_apply_volumes()

## Utility
func get_master_volume() -> float:
	return _master_volume

func get_music_volume() -> float:
	return _music_volume

func get_sfx_volume() -> float:
	return _sfx_volume

func get_ambient_volume() -> float:
	return _ambient_volume