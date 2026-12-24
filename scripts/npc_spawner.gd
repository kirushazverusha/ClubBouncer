extends Node

signal npc_spawned(npc: Node3D)

const NPC_SCENE: PackedScene = preload("res://scenes/npc.tscn")

const QueueManager = preload("res://scripts/queue_manager.gd")
@onready var line: QueueManager = $"../QueueManager"
@onready var shift: Node = $"../ShiftManager"
var serial: int = 0
var _closed: bool = false
var _toilet_timer: float = 0.0
var _photo_vp: SubViewport = null
var _photo_cam: Camera3D = null

func _ready() -> void:
	_photo_vp = SubViewport.new()
	_photo_vp.size = Vector2i(140, 170)
	_photo_vp.transparent_bg = true
	_photo_vp.own_world_3d = false
	_photo_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_photo_vp)
	_photo_cam = Camera3D.new()
	_photo_cam.fov = 30.0
	_photo_cam.far = 1.35
	_photo_vp.add_child(_photo_cam)
	if is_multiplayer_authority():
		shift.started.connect(restart)
	else:
		set_process(false)

func _active(node: Node) -> bool:
	return is_instance_valid(node) and not node.is_queued_for_deletion() and node.is_inside_tree()

func _capture_photo(target_npc: Node3D, is_fake: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	# Кадр паузы: новая 3D-модель должна обновить трансформацию в мире
	await get_tree().process_frame
	if not _active(self) or not _active(target_npc) or not _active(_photo_vp) or not _active(_photo_cam):
		return
	var subject: Node3D = target_npc
	if is_fake:
		var others: Array[Node3D] = []
		for n: Node in get_tree().get_nodes_in_group("npc"):
			if _active(n) and n != target_npc and n is Node3D:
				others.append(n)
		if not others.is_empty():
			subject = others[randi() % others.size()]
	var visual: Node3D = subject.get_node_or_null("VisualModel") as Node3D
	if visual == null:
		visual = subject
	var head_pos: Vector3 = visual.global_position + Vector3(0.0, 1.58, 0.0)
	var forward: Vector3 = visual.global_transform.basis.z.normalized()
	_photo_cam.global_position = head_pos + forward * 0.85
	_photo_cam.look_at(head_pos, Vector3.UP)
	_photo_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if not _active(self) or not _active(target_npc) or not _active(subject) or not _active(_photo_vp):
		return
	var img: Image = _photo_vp.get_texture().get_image()
	if img == null or img.is_empty():
		return
	if is_fake and subject == target_npc:
		img.rotate_180()
	target_npc.passport_data["photo_tex"] = ImageTexture.create_from_image(img)

func _process(delta: float) -> void:
	if not shift.active or not multiplayer.is_server():
		return
	var limit: int = shift.career.traffic()
	var interval: float = 335.0 / limit
	if shift.arrivals < limit and shift.DURATION - shift.remaining >= shift.arrivals * interval:
		shift.arrivals += 1
		if line.available():
			_spawn_npc()
		else:
			shift.missed += 1
	_toilet_timer += delta
	if _toilet_timer >= 25.0:
		_toilet_timer = 0.0
		_send_to_toilet()

func _send_to_toilet() -> void:
	# Сначала гость, потом кабинка под его пол: девушки — только Ж, мужчины — только М
	var candidate: Node3D = null
	for node: Node in get_parent().get_children():
		if node is Node3D and _active(node) and node.has_method("go_to_toilet") and not node.is_grabbed and node.stun_timer <= 0.0 and not node.in_toilet and node.state == node.State.DANCING:
			candidate = node
			break
	if candidate == null:
		return
	var free_stall: Node3D = null
	for s: Node in get_tree().get_nodes_in_group("toilet_stall"):
		if _active(s) and s is Node3D and not s.is_occupied and (s.get_stall_pos().z < 6.5) == candidate.is_female:
			free_stall = s
			break
	if free_stall == null:
		return
	free_stall.reserve(candidate)
	candidate.go_to_toilet(free_stall)
	print("[SPAWN] Гость отправлен в туалет")

func _spawn_npc() -> void:
	if not multiplayer.is_server() or not shift.active or not is_multiplayer_authority() or _closed or not _active(self) or not line.available():
		return
	var npc: Node3D = NPC_SCENE.instantiate()
	npc.shift = shift
	serial += 1
	npc.spawn_id = serial
	get_parent().add_child(npc)
	npc.global_position = Vector3(2.88, 1.5, -15.98)
	line.enqueue(npc)
	if npc.passport_data.get("has_passport", false):
		_capture_photo(npc, npc.passport_data.get("fake_photo", false))
	npc_spawned.emit(npc)

func stop_spawning() -> void:
	_closed = true
	set_process(false)
	line.close()

func restart() -> void:
	_closed = false
	_toilet_timer = 0.0
	line.reopen()
	set_process(true)
