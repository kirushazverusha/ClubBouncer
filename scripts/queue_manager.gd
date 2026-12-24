extends Node

const CAPACITY: int = 8
const SLOTS: Array[Vector3] = [Vector3(-0.85, 1, -1), Vector3(0.85, 1, -1)]
var waiting: Array[Node3D] = []
var _slots: Dictionary[int, Node3D] = {}
var _closed: bool = false

func available() -> bool:
	return not _closed and waiting.size() < CAPACITY

func enqueue(guest: Node3D) -> void:
	if not available() or guest in waiting:
		return
	guest.line_manager = self
	waiting.append(guest)
	guest.left_queue.connect(_dequeue, CONNECT_ONE_SHOT)
	guest.tree_exiting.connect(release.bind(guest), CONNECT_ONE_SHOT)
	_reposition()

func _dequeue(guest: Node3D) -> void:
	waiting.erase(guest)
	_reposition()

func _reposition() -> void:
	for i: int in waiting.size():
		var guest: Node3D = waiting[i]
		if is_instance_valid(guest) and not guest.is_queued_for_deletion():
			guest.queue_target = Vector3(2.88, 1, -5.8 - i * 1.35)

func reserve(guest: Node3D) -> bool:
	if _closed or not is_instance_valid(guest) or guest.is_queued_for_deletion():
		return false
	if guest in _slots.values():
		return true
	for index: int in SLOTS.size():
		if not _slots.has(index):
			_slots[index] = guest
			guest.tambour_slot = SLOTS[index]
			return true
	return false

func release(guest: Node3D) -> void:
	for index: int in _slots.keys():
		if _slots[index] == guest:
			_slots.erase(index)
			return

func occupied() -> int:
	return _slots.size()

func close() -> void:
	_closed = true
	for guest: Node3D in waiting + _slots.values():
		if is_instance_valid(guest):
			guest.queue_free()
	waiting.clear()
	_slots.clear()

func reopen() -> void:
	_closed = false
