extends Node

const Authority = preload("res://scripts/game_authority.gd")
@onready var commands: Authority = $"../GameAuthority"
const QueueManager = preload("res://scripts/queue_manager.gd")
@onready var line: QueueManager = $"../QueueManager"
@onready var player: Node3D = $"../Player"
var _voice_cooldown: float = 0.0

func _ready() -> void:
	$"../CaptureStreamToText".transcribed_msg.connect(_on_transcribed)

func _active(node: Node) -> bool:
	return is_instance_valid(node) and node.is_inside_tree() and not node.is_queued_for_deletion()

func _process(delta: float) -> void:
	_voice_cooldown -= delta


func _on_transcribed(is_complete: bool, new_text: String) -> void:
	if not is_complete or _voice_cooldown > 0.0 or not $"../ShiftManager".active or not player.can_interact():
		return
	var clean: String = new_text.strip_edges()
	if clean == "":
		return
	var target: Node3D = get_target_npc(player.ray)
	if not is_instance_valid(target) or target.is_queued_for_deletion():
		return
	commands.submit(Authority.Action.VOICE, target, clean)
	_voice_cooldown = 1.2

func get_target_npc(ray: RayCast3D) -> Node3D:
	var hit: Object = ray.get_collider()
	if is_instance_valid(hit) and hit is Node3D and _active(hit) and hit.has_method("react_to_voice"):
		if hit.has_method("can_respond") and not hit.can_respond():
			return null
		return hit

	var pz: float = player.global_position.z if player != null else -1.0

	if pz >= -4.0 and pz <= 2.0:
		for node: Node in get_parent().get_children():
			if node is Node3D and _active(node) and "is_inside_vestibule" in node and node.is_inside_vestibule and node.can_respond():
				return node
		return null

	if pz < -4.0 and not line.waiting.is_empty() and _active(line.waiting[0]):
		return line.waiting[0]
	return null
