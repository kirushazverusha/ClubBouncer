extends RigidBody3D

signal entered_club(npc_archetype: int, has_contraband: bool, was_bribed: bool)
signal thrown_out(npc_archetype: int, has_contraband: bool, is_violator: bool)
signal left_queue(npc: Node3D)
signal bribe_taken(amount: int)

enum Archetype { GOPNIK, MAJOR, DUSHNILA }
enum State { ENTERING, TAMBOUR, PASSED, DANCING, ANGRY, LEAVING, TOILET, BACKYARD }

var archetype: Archetype
var state: State = State.ENTERING
var queue_target: Vector3 = Vector3(3.2, 1, -5.8)
var tambour_slot: Vector3 = Vector3(-0.85, 1.0, -1.0)
var dance_spot: Vector3 = Vector3(0, 1.0, 10.5)
var is_grabbed: bool = false:
	set(value):
		is_grabbed = value
		if value:
			_leave_queue()
var stun_timer: float = 0.0
var _in_queue: bool = true
var item_id: String = ""
var is_frisked: bool = false
var bribe_accepted: bool = false
var _bolted_complained: bool = false
var is_inside_vestibule: bool = false
var _has_entered_club: bool = false
var _dance_phase: float = 0.0
var in_toilet: bool = false
var is_toilet_violator: bool = false
var _toilet_stall: Node3D = null
var _toilet_path: Array[Vector3] = []
var _toilet_women: bool = true
var _yard_path: Array[Vector3] = []
var _yard_timer: float = 0.0
var _yard_chat_timer: float = 0.0
var _smoke_timer: float = randf_range(5.0, 20.0)
var _visual: Node3D = null
var _vis_base_y: float = -0.9
var _leg_l: MeshInstance3D = null
var _leg_r: MeshInstance3D = null
var _arm_l: MeshInstance3D = null
var _arm_r: MeshInstance3D = null
var _anim_phase: float = 0.0
var _mouth: MeshInstance3D = null
var _lip_base: Color = Color(0.6, 0.28, 0.28)
var _talk_timer: float = 0.0
var is_female: bool = false

func _ready() -> void:
	archetype = (randi() % Archetype.size()) as Archetype
	is_female = randf() < 0.5
	NpcAppearance.apply_random_look(self, archetype, is_female)
	_visual = get_node_or_null("VisualModel")
	if _visual != null:
		_vis_base_y = _visual.position.y
		_leg_l = _visual.find_child("Leg_L", true, false) as MeshInstance3D
		_leg_r = _visual.find_child("Leg_R", true, false) as MeshInstance3D
		_arm_l = _visual.find_child("Arm_L", true, false) as MeshInstance3D
		_arm_r = _visual.find_child("Arm_R", true, false) as MeshInstance3D
		_mouth = _visual.find_child("Mouth", true, false) as MeshInstance3D
		if _mouth != null and _mouth.material_override != null:
			var lip_mat := _mouth.material_override as StandardMaterial3D
			if lip_mat != null:
				_lip_base = lip_mat.albedo_color
	var phys_mat := PhysicsMaterial.new()
	phys_mat.friction = 0.0
	physics_material_override = phys_mat
	if randf() < 0.6:
		var keys: Array = ClubData.ITEMS.keys()
		item_id = keys[randi() % keys.size()]
	dance_spot = Vector3(randf_range(-4.0, 4.0), 1.0, randf_range(6.5, 14.5))
	_dance_phase = randf() * TAU
	speak(ClubData.get_random_line(ClubData.GREETINGS, archetype))

func stun(duration: float = 3.0) -> void:
	stun_timer = duration
	is_grabbed = false
	_leave_queue()

func startle() -> void:
	in_toilet = false
	is_toilet_violator = true
	if is_instance_valid(_toilet_stall):
		var sp: Vector3 = _toilet_stall.get_stall_pos()
		_toilet_women = sp.z < 6.5
		var dz: float = 4.0 if _toilet_women else 8.75
		_toilet_path = [Vector3(9.6, 1.0, sp.z), Vector3(7.0, 1.0, dz), Vector3(5.0, 1.0, dz)]
	_toilet_stall = null
	_set_state(State.ANGRY)
	speak(ClubData.TOILET_EXCUSE)

func go_to_toilet(stall: Node3D) -> void:
	_toilet_stall = stall
	_toilet_path.clear()
	_set_state(State.TOILET)
	print("[NPC] Пошёл в туалет | Позиция: ", global_position)

func _physics_process(delta: float) -> void:
	if in_toilet:
		linear_velocity.x = 0.0
		linear_velocity.z = 0.0
		return
	# Флаг тамбура ставим только внутри тамбура (X ±3.3, Z -3.2..2.0), а не всему залу
	if not is_inside_vestibule and global_position.z > -3.2 and global_position.z < 2.0 and abs(global_position.x) < 3.3:
		is_inside_vestibule = true
		_leave_queue()
		if state == State.ENTERING:
			var spawner: Node = get_parent().get_node_or_null("NpcSpawner")
			if spawner != null and spawner.has_method("get_free_tambour_slot"):
				tambour_slot = spawner.get_free_tambour_slot()
			_set_state(State.TAMBOUR)

	_animate(delta)

	if stun_timer > 0.0:
		stun_timer -= delta
	elif not is_grabbed:
		match state:
			State.ENTERING:
				var enter_target := tambour_slot if is_inside_vestibule else queue_target
				if global_position.distance_to(enter_target) < 0.45:
					linear_velocity.x = 0.0
					linear_velocity.z = 0.0
				else:
					_move_to(enter_target, 2.0)
			State.TAMBOUR:
				if is_inside_vestibule:
					if global_position.distance_to(tambour_slot) < 0.45:
						linear_velocity.x = 0.0
						linear_velocity.z = 0.0
					else:
						_move_to(tambour_slot, 2.0)
				else:
					# Строго по оси X=0 через дверь: точка перед дверью, затем за ней
					var target := Vector3(0, 1.0, -4.5)
					var stop_at_target := false
					if global_position.x >= 1.6:
						if _gate_open():
							target = Vector3(1.0, 1.0, -5.8)
						else:
							target = queue_target
							stop_at_target = true
					elif global_position.z >= -4.5:
						target = Vector3(0, 1.0, -3.2)
					if _auto_door("door_street", Vector3(0, 1, -4.0)) or (stop_at_target and global_position.distance_to(target) < 0.45):
						linear_velocity.x = 0.0
						linear_velocity.z = 0.0
					else:
						_move_to(target, 2.0)
			State.PASSED:
				if _auto_door("door_hall", Vector3(0, 1, 2.0)):
					linear_velocity.x = 0.0
					linear_velocity.z = 0.0
				else:
					# Строго по оси X=0: точка перед дверью зала, затем за ней
					var wp: Vector3 = dance_spot
					if global_position.z < 1.4:
						wp = Vector3(0, 1.0, 1.4)
					elif global_position.z < 2.7:
						wp = Vector3(0, 1.0, 2.7)
					_move_to(wp, 3.0)
				if global_position.z >= 2.4 and not _has_entered_club:
					_has_entered_club = true
					is_inside_vestibule = false
					print("[NPC] Прошёл на танцпол | Позиция: ", global_position)
					entered_club.emit(archetype, _is_illegal(), bribe_accepted)
					_set_state(State.DANCING)
			State.DANCING:
				if global_position.distance_to(dance_spot) > 0.8:
					_move_to(dance_spot, 2.2)
				else:
					linear_velocity.x = 0.0
					linear_velocity.z = 0.0
					_dance_phase += delta * 6.0
					if int(_dance_phase) % 25 == 0 and randf() < 0.02:
						dance_spot = Vector3(randf_range(-4.0, 4.0), 1.0, randf_range(6.5, 14.5))
					_smoke_timer -= delta
					if _smoke_timer <= 0.0:
						_smoke_timer = randf_range(15.0, 20.0)
						if randf() < 0.25 and _backyard_count() < 3:
							_go_backyard()
			State.BACKYARD:
				if not _yard_path.is_empty():
					var d: Node = get_tree().get_first_node_in_group("door_backyard")
					if d != null and d.is_bolted:
						_set_state(State.DANCING)
					else:
						_auto_door_back()
						if global_position.distance_to(_yard_path[0]) < 0.5:
							_yard_path.pop_front()
						else:
							_move_to(_yard_path[0], 2.2)
				elif _yard_timer > 0.0:
					linear_velocity.x = 0.0
					linear_velocity.z = 0.0
					_yard_timer -= delta
					_yard_chat_timer -= delta
					if _yard_chat_timer <= 0.0:
						_yard_chat_timer = randf_range(3.0, 5.0)
						speak(ClubData.get_random_line(ClubData.GREETINGS, archetype))
					if _yard_timer <= 0.0:
						_yard_path = [Vector3(3.6, 1.0, 20.8), Vector3(3.6, 1.0, 19.0)]
				else:
					_set_state(State.DANCING)
			State.TOILET:
				_walk_to_toilet()
			State.ANGRY:
				if not _toilet_path.is_empty():
					_open_toilet_doors()
					if global_position.distance_to(_toilet_path[0]) < 0.6:
						_toilet_path.pop_front()
					else:
						_move_to(_toilet_path[0], 4.5)
				else:
					_move_to(Vector3(0, 1, 0.5), 4.5)
			State.LEAVING:
				_move_to(Vector3(0, 1, -18.5), 3.0)

	var far_out := global_position.y < -1.5 or global_position.z < -16.5 or (global_position.z < -4.0 and (global_position.x < -5.0 or global_position.x > 5.0))
	if stun_timer > 0.0 and far_out and (not _has_entered_club or is_toilet_violator):
		print("[NPC] Выброшен на улицу | Позиция: ", global_position)
		thrown_out.emit(archetype, _is_illegal(), is_toilet_violator)
		queue_free()
	elif state == State.LEAVING and global_position.z < -16.5:
		queue_free()
	elif global_position.y < -10.0:
		queue_free()

func _auto_door(group: String, door_pos: Vector3) -> bool:
	if global_position.z >= door_pos.z:
		return false
	var door: Node = get_tree().get_first_node_in_group(group)
	if door == null:
		return false
	var dist := Vector2(global_position.x - door_pos.x, global_position.z - door_pos.z).length()
	if dist > 1.5:
		_bolted_complained = false
		return false
	if door.is_bolted:
		if not _bolted_complained:
			_bolted_complained = true
			speak(ClubData.BOLTED_LINE)
		return true
	_bolted_complained = false
	door.open()
	return false

func _go_backyard() -> void:
	# К бочке или лавочке во дворе
	var spot := Vector3(-2.2, 1.0, 23.8) if randf() < 0.5 else Vector3(2.8, 1.0, 24.4)
	spot += Vector3(randf_range(-0.5, 0.5), 0.0, randf_range(-0.5, 0.5))
	_yard_path = [Vector3(3.6, 1.0, 19.3), Vector3(3.6, 1.0, 21.2), spot]
	_yard_timer = randf_range(12.0, 15.0)
	_yard_chat_timer = randf_range(1.0, 3.0)
	_set_state(State.BACKYARD)
	print("[NPC] Пошёл покурить на задний двор | Позиция: ", global_position)

func _backyard_count() -> int:
	var count := 0
	for node in get_parent().get_children():
		if node != self and is_instance_valid(node) and "state" in node and node.state == node.State.BACKYARD:
			count += 1
	return count

# Дверь двора открывается с обеих сторон, поэтому без проверки z как в _auto_door
func _auto_door_back() -> void:
	var door: Node = get_tree().get_first_node_in_group("door_backyard")
	if door != null and not door.is_bolted and global_position.distance_to(Vector3(3.6, 1.0, 20.0)) < 1.8:
		door.open()

func _walk_to_toilet() -> void:
	if not is_instance_valid(_toilet_stall):
		_set_state(State.DANCING)
		return
	var sp: Vector3 = _toilet_stall.get_stall_pos()
	_toilet_women = sp.z < 6.5
	var dz: float = 4.0 if _toilet_women else 8.75
	var d1: Node = get_tree().get_first_node_in_group("door_w" if _toilet_women else "door_m")
	if d1 != null and d1.is_bolted:
		_toilet_stall.release()
		_toilet_stall = null
		_set_state(State.DANCING)
		return
	_open_toilet_doors()
	# Радиус прибытия 0.75м — гость сразу телепортируется в центр кабинки, не трётся о косяк
	if global_position.distance_to(sp) < 0.75:
		_toilet_stall.on_guest_arrived(self)
		return
	var wp: Vector3 = sp
	if global_position.x < 5.0:
		wp = Vector3(5.3, 1.0, dz)
	elif global_position.x < 6.8:
		wp = Vector3(7.0, 1.0, dz)
	_move_to(wp, 2.2)

func _open_toilet_doors() -> void:
	var dz: float = 4.0 if _toilet_women else 8.75
	_auto_door_x("door_w" if _toilet_women else "door_m", Vector3(6.0, 1.0, dz))

# То же, что _auto_door, но для боковых дверей вдоль X (открывает при подходе)
func _auto_door_x(group: String, door_pos: Vector3) -> void:
	var door: Node = get_tree().get_first_node_in_group(group)
	if door != null and not door.is_bolted and global_position.distance_to(door_pos) < 1.8:
		door.open()

func _gate_open() -> bool:
	var gate: Node = get_tree().get_first_node_in_group("queue_gate")
	return gate != null and gate.is_gate_open

# Процедурная анимация: разворот лицом по движению, маятник ходьбы, дыхание, танец.
# Лицо модели base_human.glb смотрит вдоль локального +Z (Nose на z=+0.158).
func _animate(delta: float) -> void:
	if _visual == null:
		return
	var hvel := Vector2(linear_velocity.x, linear_velocity.z)
	var speed := hvel.length()
	if speed > 0.15:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(hvel.x, hvel.y), clamp(delta * 6.0, 0.0, 1.0))
	if state == State.DANCING and speed <= 0.15:
		# Танец: подпрыгивает и активно машет руками
		_anim_phase += delta * 8.0
		_visual.position.y = _vis_base_y + abs(sin(_anim_phase)) * 0.12
		_visual.rotation.y += delta * 0.8
		if _arm_l != null:
			_arm_l.rotation.x = -2.3 + sin(_anim_phase * 2.0) * 0.5
			_arm_r.rotation.x = -2.3 + sin(_anim_phase * 2.0 + PI) * 0.5
		if _leg_l != null:
			_leg_l.rotation.x = sin(_anim_phase) * 0.25
			_leg_r.rotation.x = -sin(_anim_phase) * 0.25
	elif speed > 0.15:
		# Ходьба: ноги и руки качаются в противофазе, шаг спокойный
		_anim_phase += delta * speed * 2.6
		var sw := sin(_anim_phase)
		_visual.position.y = _vis_base_y + abs(sw) * 0.02
		if _leg_l != null:
			_leg_l.rotation.x = sw * 0.4
			_leg_r.rotation.x = -sw * 0.4
			_arm_l.rotation.x = -sw * 0.3
			_arm_r.rotation.x = sw * 0.3
	else:
		# Стоит (очередь/танцпол/двор): лёгкое покачивание корпуса — дыхание
		_anim_phase += delta * 2.0
		_visual.position.y = _vis_base_y + sin(_anim_phase) * 0.015
		if _leg_l != null:
			_leg_l.rotation.x = 0.0
			_leg_r.rotation.x = 0.0
			_arm_l.rotation.x = sin(_anim_phase) * 0.05
			_arm_r.rotation.x = -sin(_anim_phase) * 0.05
	# «Нарисованный» рот: плашка открывается (scale) и темнеет, пока говорит
	if _mouth != null:
		if _talk_timer > 0.0:
			_talk_timer -= delta
			var open: float = abs(sin(_talk_timer * 25.0))
			_mouth.scale.y = 1.0 + open * 2.2
			var lip_mat := _mouth.material_override as StandardMaterial3D
			if lip_mat != null:
				lip_mat.albedo_color = _lip_base.lerp(Color(0.2, 0.06, 0.06), open)
		else:
			_mouth.scale.y = 1.0

func _move_to(target: Vector3, spd: float) -> void:
	var dir: Vector3 = target - global_position
	dir.y = 0.0
	dir = dir.normalized()
	linear_velocity.x = dir.x * spd
	linear_velocity.z = dir.z * spd

func speak(phrase: String) -> void:
	$Label3D.text = phrase
	_talk_timer = clamp(phrase.length() * 0.08, 0.6, 3.0)
	DisplayServer.tts_stop()
	var voices := DisplayServer.tts_get_voices_for_language("ru")
	if voices.is_empty():
		voices = DisplayServer.tts_get_voices()
	if voices.is_empty():
		return
	var player: Node3D = get_parent().get_node_or_null("Player")
	var vol: int = 100
	if player != null:
		var pz: float = player.global_position.z
		var nz: float = global_position.z
		var same_zone := (pz < -4.0 and nz < -4.0) or (pz >= -4.0 and pz <= 2.0 and nz >= -4.0 and nz <= 2.0) or (pz > 2.0 and nz > 2.0)
		if same_zone:
			vol = clamp(int(100.0 - global_position.distance_to(player.global_position) * 6.0), 30, 100)
		else:
			var door_group := "door_street" if (pz < -4.0 or nz < -4.0) else "door_hall"
			var door: Node = get_tree().get_first_node_in_group(door_group)
			vol = 50 if (door != null and door.is_open) else 10
	var voice_id: String = voices[0]
	var pitch_rate: Array = [[0.65, 0.95], [1.15, 0.85], [1.45, 1.3]][archetype]
	var p0: float = pitch_rate[0]
	var p1: float = pitch_rate[1]
	if is_female:
		p0 += 0.35
		p1 += 0.25
	DisplayServer.tts_speak(phrase, voice_id, vol, p0, p1)

func get_prompt() -> String:
	return "[Уже обыскан]" if is_frisked else "[Зажать E] Обыскать"

func _is_illegal() -> bool:
	var item: Dictionary = ClubData.ITEMS.get(item_id, {})
	return item.get("illegal", false)

func complete_frisk() -> void:
	if is_frisked:
		speak(ClubData.ALREADY_FRISKED_LINE)
		return
	is_frisked = true
	var item: Dictionary = ClubData.ITEMS.get(item_id, {})
	if item.is_empty():
		speak(ClubData.CLEAN_LINE)
		return
	if not item["illegal"]:
		speak("Это " + item["name"] + ". " + ClubData.ALLOWED_LINE)
		return
	var evidence := RigidBody3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(0.25, 0.12, 0.25)
	var mesh := MeshInstance3D.new()
	mesh.mesh = box_mesh
	var purple := StandardMaterial3D.new()
	purple.albedo_color = Color.PURPLE
	mesh.material_override = purple
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_mesh.size
	col.shape = shape
	var lbl := Label3D.new()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.text = item["name"]
	lbl.position = Vector3(0, 0.35, 0)
	evidence.add_child(mesh)
	evidence.add_child(col)
	evidence.add_child(lbl)
	get_parent().add_child(evidence)
	evidence.global_position = global_position + Vector3(0.7, 0.3, 0)
	speak(ClubData.BRIBE_OFFER % [item["excuse"], item["bribe"]])

func react_to_voice(phrase: String) -> void:
	if state == State.DANCING or state == State.TOILET or state == State.BACKYARD:
		return
	phrase = phrase.to_lower()
	if _is_illegal() and is_frisked and _contains(phrase, ["давай", "гони", "бабки", "деньги", "договорились", "взятк"]):
		bribe_accepted = true
		is_inside_vestibule = false
		_set_state(State.PASSED)
		_leave_queue()
		bribe_taken.emit(ClubData.ITEMS[item_id]["bribe"])
		speak(ClubData.BRIBE_LINE)
	elif _contains(phrase, ["выйди", "вон", "уходи", "пошел", "пошёл", "вали", "нахуй", "бля"]):
		is_inside_vestibule = false
		if randf() < [0.8, 0.3, 0.2][archetype]:
			_set_state(State.ANGRY)
			_leave_queue()
			speak(ClubData.get_random_line(ClubData.ANGRY_LINES, archetype))
		else:
			_set_state(State.LEAVING)
			_leave_queue()
			speak(ClubData.get_random_line(ClubData.LEAVE_LINES, archetype))
	elif _contains(phrase, ["паспорт", "документы", "возраст", "лет"]):
		speak(ClubData.get_random_line(ClubData.PASSPORT_LINES, archetype))
	elif state == State.ENTERING and not is_inside_vestibule and _contains(phrase, ["проход", "заход", "можно", "давай", "пускай", "вперёд", "вперед", "тамбур"]):
		var spawner: Node = get_parent().get_node_or_null("NpcSpawner")
		var in_tambour: int = spawner.count_tambour_npcs() if (spawner != null and spawner.has_method("count_tambour_npcs")) else 0
		if not _gate_open():
			speak(ClubData.GATE_CLOSED_LINE)
		elif in_tambour >= 2:
			speak("Тамбур битком, начальник, подожду!")
		else:
			# Слот тамбура берём сразу, чтобы два гостя не встали на одну панель
			if spawner != null and spawner.has_method("get_free_tambour_slot"):
				tambour_slot = spawner.get_free_tambour_slot()
			_set_state(State.TAMBOUR)
			_leave_queue()
			speak(ClubData.PASS_LINES[0])
	elif (state == State.TAMBOUR or state == State.ANGRY or is_inside_vestibule) and global_position.z > -3.5 and _contains(phrase, ["зал", "танцпол", "заход", "проход", "можно", "давай"]):
		var cooled := state == State.ANGRY
		is_inside_vestibule = false
		_set_state(State.PASSED)
		speak(ClubData.PASS_LINES[1] if cooled else ClubData.PASS_LINES[0])

func _set_state(new_state: State) -> void:
	state = new_state
	print("[NPC] Смена состояния: ", State.keys()[state], " | Позиция: ", global_position)

func _leave_queue() -> void:
	if _in_queue:
		_in_queue = false
		left_queue.emit(self)

func _exit_tree() -> void:
	_leave_queue()

func _contains(phrase: String, words: Array) -> bool:
	for w in words:
		if w in phrase:
			return true
	return false
func force_pass() -> void:
	if state == State.PASSED or state == State.DANCING:
		return
	state = State.PASSED
	# Если у тебя логика выбора точки в зале завязана на переход из TAMBOUR,
	# убедись, что здесь вызывается твоя функция выбора цели в зале, например:
	if has_method("_pick_hall_target"):
		call("_pick_hall_target")
