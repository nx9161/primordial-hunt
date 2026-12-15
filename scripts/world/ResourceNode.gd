extends RigidBody3D

class_name ResourceNode

@onready var mesh: MeshInstance3D = %MeshInstance3D
@onready var interaction_area: Area3D = %InteractionArea
@onready var particles: GPUParticles3D = %Particles

var resource_type: String = ""
var region: String = ""
var amount: int = 1
var respawn_time: float = 300.0  # 5 minutes
var harvested: bool = false

func _ready() -> void:
	resource_type = get_meta("resource_type", "")
	region = get_meta("region", "")
	
	interaction_area.body_entered.connect(_on_body_entered)
	interaction_area.body_exited.connect(_on_body_exited)
	
	_setup_visual()

func _setup_visual() -> void:
	# Set mesh based on resource type
	var meshes = {
		"wood_shaft": "res://resources/models/wood_log.glb",
		"vine_cord": "res://resources/models/vine.glb",
		"volcanic_rock": "res://resources/models/rock.glb",
		"obsidian_shard": "res://resources/models/obsidian.glb",
		"basalt_head": "res://resources/models/basalt.glb",
		"medicinal_herb": "res://resources/models/herb.glb",
		"clean_water": "res://resources/models/water_pool.glb",
		"fat": "res://resources/models/fat.glb",
		"rawhide": "res://resources/models/hide.glb",
		"stimulant_root": "res://resources/models/root.glb",
		"honey": "res://resources/models/honey.glb",
		"obsidian_dust": "res://resources/models/dust.glb",
		"magma_gland": "res://resources/models/gland.glb",
		"obsidian_chunk": "res://resources/models/obsidian_chunk.glb"
	}
	
	if resource_type in meshes:
		# TODO: Load actual mesh
		pass

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		SignalBus.hud_show_interaction_prompt.emit("[E] Gather %s" % resource_type.replace("_", " ").capitalize())

func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		SignalBus.hud_hide_interaction_prompt.emit()

func interact(player: Node) -> void:
	if harvested:
		SignalBus.hud_show_notification.emit("Already harvested", 1.5, "warning")
		return
	
	harvested = true
	particles.emitting = true
	particles.restart()
	
	# Give resources
	var give_amount = amount
	player.add_to_inventory(resource_type, give_amount)
	SignalBus.hud_show_notification.emit("Gathered %s x%d" % [resource_type.replace("_", " ").capitalize(), give_amount], 2.0, "success")
	AudioManager.play_sfx_3d(preload("res://resources/audio/sfx/gather.wav"), global_position)
	
	# Hide and schedule respawn
	mesh.visible = false
	interaction_area.monitoring = false
	collision_layer = 0
	
	var timer = Timer.new()
	timer.wait_time = respawn_time
	timer.one_shot = true
	timer.timeout.connect(_on_respawn)
	add_child(timer)
	timer.start()

func _on_respawn() -> void:
	harvested = false
	mesh.visible = true
	interaction_area.monitoring = true
	collision_layer = 1