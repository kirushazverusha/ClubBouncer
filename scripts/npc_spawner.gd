extends Node

signal npc_spawned(npc: Node3D)

const NPC_SCENE = preload("res://scenes/npc.tscn")

var queue_npcs: Array[Node3D] = []
var _spawn_timer: float = 0.0
var _toilet_timer: float = 0.0

func _ready() -> void:
	call_deferred("_spawn_npc")

func _process(delta: float) -> void:
	_spawn_timer += delta
	if _spawn_timer >= 7.0 and queue_npcs.size() < 4:
		_spawn_npc()
	_toilet_timer += delta
	if _toilet_timer >= 25.0:
		_toilet_timer = 0.0
		_send_to_toilet()

func _send_to_toilet() -> void:
	# Сначала гость, потом кабинка под его пол: девушки — только Ж, мужчины — только М
	var candidate: Node3D = null
	for node in get_parent().get_children():
		if is_instance_valid(node) and node.has_method("go_to_toilet") and not node.in_toilet and node.state == node.State.DANCING:
			candidate = node
			break
	if candidate == null:
		return
	var free_stall: Node = null
	for s in get_tree().get_nodes_in_group("toilet_stall"):
		if not s.is_occupied and (s.get_stall_pos().z < 6.5) == candidate.is_female:
			free_stall = s
			break
	if free_stall == null:
		return
	free_stall.reserve(candidate)
	candidate.go_to_toilet(free_stall)
	print("[SPAWN] Гость отправлен в туалет")

func _spawn_npc() -> void:
	var npc: Node3D = NPC_SCENE.instantiate()
	get_parent().add_child(npc)
	npc.global_position = Vector3(3.2, 1.5, -16.0)
	_spawn_timer = 0.0
	npc.left_queue.connect(_on_left_queue)
	queue_npcs.append(npc)
	print("[SPAWN] Новый гость на улице, всего в очереди: ", queue_npcs.size())
	_update_queue_positions()
	npc_spawned.emit(npc)

func _update_queue_positions() -> void:
	for i in queue_npcs.size():
		var npc: Node3D = queue_npcs[i]
		if "is_inside_vestibule" in npc and npc.is_inside_vestibule:
			continue
		npc.queue_target = Vector3(3.2, 1, -5.8 - i * 1.6)

func _on_left_queue(npc: Node3D) -> void:
	queue_npcs.erase(npc)
	_update_queue_positions()

func get_free_tambour_slot() -> Vector3:
	# Левая панель занята любым гостем в тамбуре (TAMBOUR или is_inside_vestibule) — идём на правую
	for node in get_parent().get_children():
		if is_instance_valid(node) and "tambour_slot" in node and (node.state == node.State.TAMBOUR or node.is_inside_vestibule):
			if node.tambour_slot.x < 0.0:
				return Vector3(0.85, 1.0, -1.0)
	return Vector3(-0.85, 1.0, -1.0)

func count_tambour_npcs() -> int:
	# Считаем и тех, кто ещё идёт с улицы в тамбур (state TAMBOUR), иначе пропускает лишних
	var count := 0
	for node in get_parent().get_children():
		if is_instance_valid(node) and "tambour_slot" in node and (node.state == node.State.TAMBOUR or (node.is_inside_vestibule and node.state != 3 and node.state != 4)):
			count += 1
	return count

func get_target_npc(ray: RayCast3D) -> Node3D:
	var hit: Object = ray.get_collider()
	if hit != null and hit.has_method("react_to_voice"):
		return hit as Node3D

	var player: Node3D = get_parent().get_node_or_null("Player")
	var pz: float = player.global_position.z if player != null else -1.0

	if pz >= -4.0 and pz <= 2.0:
		for node in get_parent().get_children():
			if is_instance_valid(node) and "is_inside_vestibule" in node and node.is_inside_vestibule and node.state != 3 and node.state != 4:
				return node as Node3D
		return null

	if pz < -4.0 and not queue_npcs.is_empty() and is_instance_valid(queue_npcs[0]):
		return queue_npcs[0]
	return null
