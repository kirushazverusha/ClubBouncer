extends "res://scripts/rooms/room_base.gd"

var _mirrors: Array[Dictionary] = []


func _ready() -> void:
	# Тёплый клубный оттенок стен зала (бордово-кирпичный), а не серо-бежевый
	var wall_mat: StandardMaterial3D = _finish("kiln", 2.08, 0.75, Color(0.73, 0.42, 0.78))
	var wood: StandardMaterial3D = _finish("walnut", 1.6, 0.65)
	var metal: StandardMaterial3D = _make_mat(Color(0.3, 0.32, 0.35), 0.5, 1.0)

	# Перегородки крыльев по Z = 11.0
	_add_box(Vector3(-9.0, 2.25, 11.0), Vector3(6.0, 4.5, 0.3), wall_mat, true)
	_add_box(Vector3(9.0, 2.25, 11.0), Vector3(6.0, 4.5, 0.3), wall_mat, true)

	# Левое крыло: просторные комнаты X -12..-6, по одной двери прямо с танцпола
	_create_door_rotated("door_storage", Vector3(-6.0, 0.0, 7.1), deg_to_rad(90))
	_create_door_rotated("door_boss", Vector3(-6.0, 0.0, 16.1), deg_to_rad(90))

	# Подсобка охраны (Z 2..11): шкафы, стол, стул
	_add_box(Vector3(-11.5, 1.1, 2.7), Vector3(1.0, 2.2, 0.7), wood, true)
	_add_box(Vector3(-11.5, 1.1, 4.2), Vector3(1.0, 2.2, 0.7), wood, true)
	_add_box(Vector3(-9.0, 0.4, 6.5), Vector3(1.4, 0.8, 0.8), wood, true)
	_add_box(Vector3(-9.0, 0.22, 7.5), Vector3(0.1, 0.45, 0.1), wood, true)
	_add_box(Vector3(-9.0, 0.48, 7.5), Vector3(0.5, 0.08, 0.5), wood, true)
	_add_box(Vector3(-9.0, 0.78, 7.72), Vector3(0.5, 0.6, 0.08), wood, true)

	# Кабинет босса (Z 11..20): большой стол, кресло, шкаф, красный телефон


	# Правое крыло: бывший женский санузел разделён стенкой на Ж и М, мужской (Z 11..20) пуст, предбанников нет
	_add_box(Vector3(9.0, 2.25, 6.5), Vector3(6.0, 4.5, 0.3), wall_mat, true)
	_create_door_rotated("door_w", Vector3(6.0, 0.0, 3.4), deg_to_rad(-90))
	_create_door_rotated("door_m", Vector3(6.0, 0.0, 8.15), deg_to_rad(-90))
	_add_sign("Ж", Vector3(5.6, 3.3, 4.0))
	_add_sign("М", Vector3(5.6, 3.3, 8.75))

	# Кабинки стык в стык у правой стены (глубина 1.45м, X = 10.35 -> задняя стенка на 11.80, не пробивает стену X = 12.0!)
	_create_stall(Vector3(10.35, 0.0, 2.55))
	_create_stall(Vector3(10.35, 0.0, 4.06))
	_create_stall(Vector3(10.35, 0.0, 7.05))
	_create_stall(Vector3(10.35, 0.0, 8.56))
	
		# Сантехника в санузлах: раковины с зеркалами и писсуары
	var porcelain: StandardMaterial3D = _make_mat(Color(0.92, 0.92, 0.94), 0.2, 0.0)



	# Женский туалет (Z = 2..6.5): 2 раковины и большое зеркало на перегородке Z = 6.3
	for sx: float in [7.6, 8.7]:
		_add_box(Vector3(sx, 0.82, 6.1), Vector3(0.55, 0.22, 0.45), porcelain, true)
		_add_box(Vector3(sx, 0.42, 6.18), Vector3(0.16, 0.6, 0.16), porcelain, true)
	# Настоящее зеркало в женском туалете (смотрит в -Z, висит поверх плитки Z = 6.28)
	_create_real_mirror(Vector3(8.15, 1.55, 6.28), Vector3(0.0, 0.0, -1.0), Vector2(1.8, 0.9))

	# Мужской туалет (Z = 6.5..11.0): 2 писсуара и раковина с настоящим зеркалом поверх плитки Z = 6.78
	for ux: float in [7.2, 8.1]:
		_add_box(Vector3(ux, 0.95, 6.82), Vector3(0.38, 0.62, 0.28), porcelain, true)
	_add_box(Vector3(9.3, 0.82, 6.9), Vector3(0.55, 0.22, 0.45), porcelain, true)
	_add_box(Vector3(9.3, 0.42, 6.82), Vector3(0.16, 0.6, 0.16), porcelain, true)
	_create_real_mirror(Vector3(9.3, 1.55, 6.78), Vector3(0.0, 0.0, 1.0), Vector2(0.85, 0.9))





		# Барная зона справа от мужского туалета (Z = 11..20, открыта на танцпол)
	var bar_mat: StandardMaterial3D = _finish("walnut", 1.6, 0.45)
	var stool_mat: StandardMaterial3D = _make_mat(Color(0.75, 0.1, 0.22), 0.35, 0.0)
	var neon_bar: StandardMaterial3D = _make_glow_mat(Color(1.0, 0.55, 0.1), 2.2)
	var neon_pink_bar: StandardMaterial3D = _make_glow_mat(Color(1.0, 0.15, 0.6), 2.2)

	# Стойка бара с неоновой подсветкой снизу и столешницей
	_add_box(Vector3(8.2, 0.55, 15.5), Vector3(0.9, 1.1, 6.2), bar_mat, true)
	_add_box(Vector3(7.73, 0.95, 15.5), Vector3(0.05, 0.06, 6.1), neon_pink_bar, false)
	_add_box(Vector3(8.2, 1.12, 15.5), Vector3(1.15, 0.08, 6.4), wood, true)

	# Задний шкаф-витрина с 3 полками и неоновой подсветкой
	_add_box(Vector3(11.45, 1.15, 15.5), Vector3(0.65, 2.3, 6.4), bar_mat, true)
	for shelf_y: float in [1.25, 1.75, 2.25]:
		_add_box(Vector3(11.1, shelf_y, 15.5), Vector3(0.35, 0.05, 6.1), neon_bar, false)
		# Ряд разноцветных бутылок на каждой полке
		for bi: int in 10:
			var bz: float = 12.8 + bi * 0.58
			var b_col: Color = [Color(0.1, 0.6, 0.2), Color(0.75, 0.35, 0.05), Color(0.85, 0.15, 0.2), Color(0.85, 0.88, 0.92)][(bi + int(shelf_y * 10)) % 4]
			var b_mat: StandardMaterial3D = _make_mat(b_col, 0.15, 0.0)
			_add_box(Vector3(11.1, shelf_y + 0.18, bz), Vector3(0.11, 0.32, 0.11), b_mat, false)
			_add_box(Vector3(11.1, shelf_y + 0.38, bz), Vector3(0.05, 0.1, 0.05), b_mat, false)

	# Стаканы, пепельница и касса на барной стойке + неоновая надпись «БАР»
	var glass_cup: StandardMaterial3D = _make_mat(Color(0.8, 0.92, 0.98), 0.1, 0.0)
	for gz: float in [13.5, 13.75, 15.2, 15.45, 17.0]:
		_add_box(Vector3(8.1, 1.22, gz), Vector3(0.09, 0.12, 0.09), glass_cup, false)
	_add_box(Vector3(8.2, 1.32, 17.8), Vector3(0.45, 0.32, 0.45), metal, true)

	var bar_lbl: Label3D = Label3D.new()
	bar_lbl.text = "БАР"
	bar_lbl.position = Vector3(11.05, 2.85, 15.5)
	bar_lbl.rotation.y = deg_to_rad(-90)
	bar_lbl.font_size = 96
	bar_lbl.modulate = Color(1.0, 0.25, 0.65)
	add_child(bar_lbl)

	# 4 барных стула перед стойкой
	for sz: float in [13.2, 14.7, 16.2, 17.7]:
		_add_box(Vector3(7.2, 0.35, sz), Vector3(0.12, 0.7, 0.12), metal, true)
		_add_box(Vector3(7.2, 0.72, sz), Vector3(0.45, 0.1, 0.45), stool_mat, true)

	# Бармен за стойкой у кассы (пока просто стоит — действия позже)
	var barman: StaticBody3D = StaticBody3D.new()
	barman.name = "Bartender"
	barman.position = Vector3(9.3, 0.9, 17.8)
	var barman_script: GDScript = load("res://scripts/bartender.gd")
	if barman_script:
		barman.set_script(barman_script)
	add_child(barman)



# Интерьер Подсобки охраны: масляная краска снизу, побелка сверху, линолеум, шкафчики, стол дежурного, диванчик, стенд спецсредств


func _create_real_mirror(mirror_pos: Vector3, normal: Vector3, sz: Vector2) -> void:
	var sub_vp: SubViewport = SubViewport.new()
	sub_vp.size = Vector2i(int(sz.x * 256), int(sz.y * 256))
	sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(sub_vp)
	# Явно рендерим тот же мир, иначе зеркало может показывать пустоту
	sub_vp.world_3d = get_viewport().world_3d

	var mirror_cam: Camera3D = Camera3D.new()
	mirror_cam.projection = Camera3D.PROJECTION_FRUSTUM
	mirror_cam.cull_mask = 1 | 2 | 8
	sub_vp.add_child(mirror_cam)

	# Рамка зеркала
	var frame_mat: StandardMaterial3D = _make_mat(Color(0.25, 0.25, 0.28), 0.4, 0.0)
	var frame: CSGBox3D = CSGBox3D.new()
	frame.size = Vector3(sz.x + 0.06, sz.y + 0.06, 0.02)
	frame.position = mirror_pos - normal.normalized() * 0.011
	frame.material = frame_mat
	add_child(frame)

	# Поверхность зеркала
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = sz
	mesh_inst.mesh = quad
	mesh_inst.position = mirror_pos
	mesh_inst.look_at_from_position(mirror_pos, mirror_pos - normal, Vector3.UP)

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = sub_vp.get_texture()
	mat.uv1_scale = Vector3(-1.0, 1.0, 1.0)
	mat.uv1_offset = Vector3(1.0, 0.0, 0.0)
	mesh_inst.material_override = mat
	add_child(mesh_inst)

	_mirrors.append({
		"viewport": sub_vp,
		"camera": mirror_cam,
		"mesh": mesh_inst,
		"pos": mirror_pos,
		"normal": normal.normalized(),
		"size": sz
	})


func _process(_delta: float) -> void:
	var player_cam: Camera3D = get_viewport().get_camera_3d()
	if player_cam == null:
		return

	var p_pos: Vector3 = player_cam.global_position
	var in_toilets: bool = (p_pos.x > 5.5 and p_pos.z > 1.8 and p_pos.z < 11.2)

	for m: Dictionary in _mirrors:
		var vp: SubViewport = m["viewport"] as SubViewport
		var m_pos: Vector3 = m["pos"] as Vector3
		var n: Vector3 = m["normal"] as Vector3

		# Не рендерим зеркало, если игрок в другом туалете или за спиной у зеркала
		var dist: float = (p_pos - m_pos).dot(n)
		if not in_toilets or dist <= 0.05:
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			continue

		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var m_cam: Camera3D = m["camera"] as Camera3D
		var mesh_inst: MeshInstance3D = m["mesh"] as MeshInstance3D
		var sz: Vector2 = m["size"] as Vector2

		# Ставим камеру в отражённую точку, но направляем её строго перпендикулярно плоскости зеркала
		m_cam.global_position = p_pos - 2.0 * dist * n
		m_cam.look_at(m_cam.global_position + n, Vector3.UP)

		# Считаем смещение головы игрока относительно центра зеркала в локальных осях зеркала
		var right_axis: Vector3 = mesh_inst.global_transform.basis.x
		var up_axis: Vector3 = mesh_inst.global_transform.basis.y
		var rel: Vector3 = p_pos - m_pos
		var offset_x: float = -rel.dot(right_axis)
		var offset_y: float = -rel.dot(up_axis)

		# Настраиваем пирамиду видимости (frustum) ровно по углам рамки зеркала
		m_cam.near = dist
		m_cam.far = 30.0
		m_cam.size = sz.y
		m_cam.frustum_offset = Vector2(offset_x, offset_y)
