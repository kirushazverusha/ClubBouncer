extends StaticBody3D

var is_occupied: bool = false
var is_door_open: bool = false
var _pivot: Node3D
var _door: CSGBox3D
var _smoke: CPUParticles3D
var _sign: Label3D
var _violator: Node3D = null


func _ready() -> void:
	add_to_group("toilet_stall")

	var white_panel: StandardMaterial3D = StandardMaterial3D.new()
	white_panel.albedo_color = Color("787265")
	white_panel.roughness = 0.4

	var mint_door: StandardMaterial3D = StandardMaterial3D.new()
	mint_door.albedo_color = Color("466258")
	mint_door.roughness = 0.88
	mint_door.albedo_texture = preload("res://assets/textures/plaster.png")

	var chrome: StandardMaterial3D = StandardMaterial3D.new()
	chrome.albedo_color = Color(0.75, 0.78, 0.82)
	chrome.metallic = 0.85
	chrome.roughness = 0.25

	# Глухие боковые стенки кабинки (глубина 1.45м)
	for side: float in [-0.03, 1.48]:
		var side_wall: CSGBox3D = CSGBox3D.new()
		side_wall.position = Vector3(0.725, 1.15, side)
		side_wall.size = Vector3(1.45, 1.95, 0.06)
		side_wall.use_collision = true
		side_wall.collision_layer = 4
		side_wall.material = white_panel
		add_child(side_wall)

	# Передние белые пилястры и верхний профиль
	_add_box(Vector3(0.0, 1.15, 0.08), Vector3(0.06, 1.95, 0.22), white_panel, true)
	_add_box(Vector3(0.0, 1.15, 1.37), Vector3(0.06, 1.95, 0.22), white_panel, true)
	_add_box(Vector3(0.0, 2.15, 0.725), Vector3(0.08, 0.08, 1.56), chrome, false)

	for nz: float in [0.05, 1.40]:
		_add_box(Vector3(0.0, 0.09, nz), Vector3(0.05, 0.18, 0.05), chrome, false)

	# Мятная дверца на петле (открывается НАРУЖУ в комнату на -95 градусов)
	_pivot = Node3D.new()
	_pivot.position = Vector3(0.0, 0.0, 0.19)
	add_child(_pivot)

	_door = CSGBox3D.new()
	_door.position = Vector3(0.0, 1.13, 0.53)
	_door.size = Vector3(0.05, 1.88, 1.06)
	_door.use_collision = true
	_door.collision_layer = 1
	_door.material = mint_door
	_pivot.add_child(_door)

	var handle: CSGBox3D = CSGBox3D.new()
	handle.position = Vector3(-0.04, -0.1, 0.42)
	handle.size = Vector3(0.05, 0.16, 0.05)
	handle.material = chrome
	_door.add_child(handle)

	_sign = Label3D.new()
	_sign.position = Vector3(-0.045, 0.52, 0.0)
	_sign.rotation.y = deg_to_rad(-90)
	_sign.font_size = 24
	_sign.pixel_size = 0.005
	_door.add_child(_sign)
	_update_sign()

	# Хитбоксы на обеих передних белых стойках — наведя прицел на любую стойку, можно закрыть дверь обратно!
	for fz: float in [0.08, 1.37]:
		var frame_col: CollisionShape3D = CollisionShape3D.new()
		frame_col.position = Vector3(0.0, 1.15, fz)
		var f_shape: BoxShape3D = BoxShape3D.new()
		f_shape.size = Vector3(0.18, 1.95, 0.26)
		frame_col.shape = f_shape
		add_child(frame_col)

	# Унитаз внутри
	var porcelain: StandardMaterial3D = StandardMaterial3D.new()
	porcelain.albedo_color = Color(0.94, 0.94, 0.92)
	porcelain.roughness = 0.2
	_add_box(Vector3(1.05, 0.42, 0.725), Vector3(0.5, 0.45, 0.44), porcelain, false)
	_add_box(Vector3(0.98, 0.68, 0.725), Vector3(0.45, 0.07, 0.4), porcelain, false)
	_add_box(Vector3(1.28, 0.72, 0.725), Vector3(0.18, 0.55, 0.46), porcelain, false)

	# Сизый дым
	_smoke = CPUParticles3D.new()
	_smoke.position = Vector3(0.1, 0.1, 0.725)
	_smoke.emitting = false
	_smoke.amount = 16
	_smoke.lifetime = 1.8
	_smoke.direction = Vector3(0, 1, 0)
	_smoke.spread = 20.0
	_smoke.initial_velocity_min = 0.2
	_smoke.initial_velocity_max = 0.5
	_smoke.gravity = Vector3(0, 0.15, 0)
	_smoke.scale_amount_min = 0.1
	_smoke.scale_amount_max = 0.3
	var smoke_mat: StandardMaterial3D = StandardMaterial3D.new()
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_mat.albedo_color = Color(0.65, 0.67, 0.72, 0.3)
	_smoke.material_override = smoke_mat
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.12
	sphere.height = 0.24
	_smoke.mesh = sphere
	add_child(_smoke)


func _process(_delta: float) -> void:
	if multiplayer.is_server() and is_occupied and (not is_instance_valid(_violator) or _violator.is_queued_for_deletion()):
		release()


func _add_box(pos: Vector3, sz: Vector3, mat: Material, with_col: bool) -> void:
	var box: CSGBox3D = CSGBox3D.new()
	box.position = pos
	box.size = sz
	box.use_collision = with_col
	if with_col:
		box.collision_layer = 4
	box.material = mat
	add_child(box)


func get_stall_pos() -> Vector3:
	return to_global(Vector3(0.75, 1.0, 0.725))


func reserve(npc: Node3D) -> void:
	if is_occupied:
		return
	is_occupied = true
	_violator = npc
	_set_door(true)
	_update_sign()


func on_guest_arrived(npc: Node3D) -> void:
	_set_door(false)
	_smoke.emitting = true
	npc.global_position = get_stall_pos()
	npc.linear_velocity = Vector3.ZERO
	npc.in_toilet = true


func release() -> void:
	is_occupied = false
	_violator = null
	_smoke.emitting = false
	_set_door(false)
	_update_sign()


func interact() -> void:
	if is_occupied and is_instance_valid(_violator) and not _violator.in_toilet:
		return
	_set_door(not is_door_open)
	if is_door_open and is_occupied:
		is_occupied = false
		_smoke.emitting = false
		if is_instance_valid(_violator) and not _violator.is_queued_for_deletion():
			_violator.startle()
		_violator = null
	_update_sign()


func _set_door(open: bool) -> void:
	is_door_open = open
	# Отрицательный угол открывает дверцу НАРУЖУ в комнату (на игрока)
	_pivot.rotation.y = deg_to_rad(-95.0) if open else 0.0
	_door.use_collision = not open


func _update_sign() -> void:
	_sign.text = "ЗАНЯТО" if is_occupied else "СВОБОДНО"
	_sign.modulate = Color(0.9, 0.15, 0.1) if is_occupied else Color(0.15, 0.75, 0.25)


func get_prompt() -> String:
	return "[E] Закрыть кабинку" if is_door_open else "[E] Открыть кабинку"
