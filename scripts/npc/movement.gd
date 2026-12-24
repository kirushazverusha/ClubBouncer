extends RefCounted

var guest: RigidBody3D

func _init(body: RigidBody3D) -> void:
	guest = body

const State = preload("res://scripts/npc/state_machine.gd").State

func _auto_door(group: String, door_pos: Vector3) -> bool:
	if guest.global_position.z >= door_pos.z:
		return false
	var door: Node = guest.get_tree().get_first_node_in_group(group)
	if door == null:
		return false
	var dist: float = Vector2(guest.global_position.x - door_pos.x, guest.global_position.z - door_pos.z).length()
	if dist > 1.5:
		guest._bolted_complained = false
		return false
	if door.is_bolted:
		if not guest._bolted_complained:
			guest._bolted_complained = true
			guest.speak(ClubData.BOLTED_LINE)
		return true
	guest._bolted_complained = false
	door.open()
	return false

func _go_backyard() -> void:
	# К бочке или лавочке во дворе
	var spot: Vector3 = Vector3(-2.2, 1.0, 23.8) if randf() < 0.5 else Vector3(2.8, 1.0, 24.4)
	spot += Vector3(randf_range(-0.5, 0.5), 0.0, randf_range(-0.5, 0.5))
	guest._yard_path.assign([Vector3(3.6, 1.0, 19.3), Vector3(3.6, 1.0, 21.2), spot])
	guest._yard_timer = randf_range(12.0, 15.0)
	guest._yard_chat_timer = randf_range(1.0, 3.0)
	guest._set_state(State.BACKYARD)
	print("[NPC] Пошёл покурить на задний двор | Позиция: ", guest.global_position)

func _backyard_count() -> int:
	var count: int = 0
	for node: Node in guest.get_tree().get_nodes_in_group("npc"):
		if node != guest and is_instance_valid(node) and not node.is_queued_for_deletion() and node.state == node.State.BACKYARD:
			count += 1
	return count

# Дверь двора открывается с обеих сторон, поэтому без проверки z как в _auto_door
func _auto_door_back() -> void:
	var door: Node = guest.get_tree().get_first_node_in_group("door_backyard")
	if door != null and not door.is_bolted and guest.global_position.distance_to(Vector3(3.6, 1.0, 20.0)) < 1.8:
		door.open()

func _walk_to_toilet() -> void:
	if not is_instance_valid(guest._toilet_stall):
		guest._set_state(State.DANCING)
		return
	var sp: Vector3 = guest._toilet_stall.get_stall_pos()
	guest._toilet_women = sp.z < 6.5
	var dz: float = 4.0 if guest._toilet_women else 8.75
	var d1: Node = guest.get_tree().get_first_node_in_group("door_w" if guest._toilet_women else "door_m")
	if d1 != null and d1.is_bolted:
		guest._toilet_stall.release()
		guest._toilet_stall = null
		guest._set_state(State.DANCING)
		return
	_open_toilet_doors()
	# Радиус прибытия 0.75м — гость сразу телепортируется в центр кабинки, не трётся о косяк
	if guest.global_position.distance_to(sp) < 0.75:
		guest._toilet_stall.on_guest_arrived(guest)
		return
	var wp: Vector3 = sp
	if guest.global_position.x < 5.0:
		wp = Vector3(5.3, 1.0, dz)
	elif guest.global_position.x < 6.8:
		wp = Vector3(7.0, 1.0, dz)
	_move_to(wp, 2.2)

func _open_toilet_doors() -> void:
	var dz: float = 4.0 if guest._toilet_women else 8.75
	_auto_door_x("door_w" if guest._toilet_women else "door_m", Vector3(6.0, 1.0, dz))

# То же, что _auto_door, но для боковых дверей вдоль X (открывает при подходе)
func _auto_door_x(group: String, door_pos: Vector3) -> void:
	var door: Node = guest.get_tree().get_first_node_in_group(group)
	if door != null and not door.is_bolted and guest.global_position.distance_to(door_pos) < 1.8:
		door.open()

func _gate_open() -> bool:
	var gate: Node = guest.get_tree().get_first_node_in_group("queue_gate")
	return gate != null and gate.is_gate_open

func _move_to(target: Vector3, spd: float) -> void:
	var dir: Vector3 = target - guest.global_position
	dir.y = 0.0
	dir = dir.normalized()
	if guest.drunk >= 2:
		dir = dir.rotated(Vector3.UP, 0.24 * sin(Time.get_ticks_msec() * 0.005))
	guest.linear_velocity.x = dir.x * spd
	guest.linear_velocity.z = dir.z * spd
