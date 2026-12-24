extends "res://scripts/rooms/room_base.gd"


func _ready() -> void:
	# 1. Тротуар перед клубом (светлее, бетонная плитка/асфальт, Z от -14.2 до +2.0)
	var sidewalk: StandardMaterial3D = _make_mat(Color(0.18, 0.18, 0.20), 0.85, 2.0)
	_add_box(Vector3(0, -0.25, -6.1), Vector3(24.0, 0.5, 16.2), sidewalk, true)

	# 2. Проезжая часть (тёмный дорожный асфальт, Z от -22.5 до -14.2) + белая разметка
	var road: StandardMaterial3D = _make_mat(Color(0.06, 0.06, 0.07), 0.9, 2.5)
	_add_box(Vector3(0, -0.28, -18.35), Vector3(24.0, 0.5, 8.3), road, true)
	var stripe: StandardMaterial3D = _make_mat(Color(0.85, 0.85, 0.85), 0.6, 0.0)
	for rx: float in [-9.0, -5.0, -1.0, 3.0, 7.0]:
		_add_box(Vector3(rx, -0.025, -18.3), Vector3(2.0, 0.01, 0.16), stripe, false)

	var invisible: StandardMaterial3D = StandardMaterial3D.new()
	invisible.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	invisible.albedo_color = Color(0, 0, 0, 0)
	_add_box(Vector3(0, 2.0, -22.3), Vector3(24.0, 4.0, 0.4), invisible, true)
	_add_box(Vector3(-11.8, 2.0, -10.25), Vector3(0.4, 4.0, 24.5), invisible, true)
	_add_box(Vector3(11.8, 2.0, -10.25), Vector3(0.4, 4.0, 24.5), invisible, true)

	_spawn_dumpster(Vector3(-3.95, 0.0, -3.2))

	var gold: StandardMaterial3D = _make_mat(Color(0.85, 0.68, 0.15), 0.3, 0.0)
	var velvet: StandardMaterial3D = _make_mat(Color(0.65, 0.05, 0.08), 0.8, 0.0)
	for z: float in [-5.0, -6.8, -8.6, -10.4, -12.2]:
		_add_box(Vector3(2.4, 0.5, z), Vector3(0.1, 1.0, 0.1), gold, true)
		_add_box(Vector3(4.0, 0.5, z), Vector3(0.1, 1.0, 0.1), gold, true)
	_add_box(Vector3(3.2, 0.85, -5.0), Vector3(1.6, 0.08, 0.08), velvet, true)
	_add_box(Vector3(4.0, 0.85, -8.6), Vector3(0.08, 0.08, 7.2), velvet, true)
	_add_box(Vector3(2.4, 0.85, -9.5), Vector3(0.08, 0.08, 5.4), velvet, true)

	_create_queue_gate(Vector3(2.4, 0.85, -5.0), 0.0)
	_build_street_props()
	_build_exterior_facade()


func _build_street_props() -> void:
	var concrete: StandardMaterial3D = _make_mat(Color(0.35, 0.35, 0.37), 0.9, 2.0)
	var iron: StandardMaterial3D = _make_mat(Color(0.14, 0.15, 0.17), 0.55, 1.5)

	# Бетонный бордюр вдоль дороги
	_add_box(Vector3(0, 0.06, -14.2), Vector3(24.0, 0.16, 0.25), concrete, true)

	# Металлический козырёк над входной дверью (С КОЛЛИЗИЕЙ) и урна-пепельница рядом
	_add_box(Vector3(0, 2.55, -4.65), Vector3(1.9, 0.1, 1.25), iron, true)
	_add_box(Vector3(-0.85, 2.75, -4.65), Vector3(0.04, 0.45, 0.04), iron, true)
	_add_box(Vector3(0.85, 2.75, -4.65), Vector3(0.04, 0.45, 0.04), iron, true)
	_add_box(Vector3(-1.4, 0.35, -4.45), Vector3(0.35, 0.7, 0.35), iron, true)
	_add_box(Vector3(-3.35, 2.2, -4.15), Vector3(0.14, 4.4, 0.14), iron, true)

	# Два уличных фонарных столба вдоль бордюра
	var lamp_glow: StandardMaterial3D = StandardMaterial3D.new()
	lamp_glow.albedo_color = Color(1.0, 0.88, 0.6)
	lamp_glow.emission_enabled = true
	lamp_glow.emission = Color(1.0, 0.82, 0.45)
	lamp_glow.emission_energy_multiplier = 2.5
	for lx: float in [-6.5, 6.5]:
		_add_box(Vector3(lx, 2.1, -13.9), Vector3(0.14, 4.2, 0.14), iron, true)
		_add_box(Vector3(lx, 4.15, -13.5), Vector3(0.22, 0.12, 0.9), iron, false)
		_add_box(Vector3(lx, 4.05, -13.2), Vector3(0.18, 0.08, 0.45), lamp_glow, false)
		var l: OmniLight3D = OmniLight3D.new()
		l.position = Vector3(lx, 3.8, -13.0)
		l.light_color = Color(1.0, 0.82, 0.52)
		l.omni_range = 11.0
		l.light_energy = 1.8
		add_child(l)

	# Советская афишная тумба С КОЛЛИЗИЕЙ (CSGCylinder3D) и шляпкой сверху
	var kiosk: CSGCylinder3D = CSGCylinder3D.new()
	kiosk.radius = 0.62
	kiosk.height = 2.4
	kiosk.sides = 16
	kiosk.position = Vector3(-6.2, 1.2, -4.8)
	kiosk.material = _make_mat(Color(0.16, 0.32, 0.24), 0.8, 1.5)
	kiosk.use_collision = true
	add_child(kiosk)

	var kiosk_cap: CSGCylinder3D = CSGCylinder3D.new()
	kiosk_cap.radius = 0.72
	kiosk_cap.height = 0.16
	kiosk_cap.sides = 16
	kiosk_cap.position = Vector3(-6.2, 2.45, -4.8)
	kiosk_cap.material = iron
	kiosk_cap.use_collision = true
	add_child(kiosk_cap)

	for i: int in 4:
		var poster: StandardMaterial3D = _make_mat([Color(0.9, 0.85, 0.2), Color(0.9, 0.3, 0.4), Color(0.2, 0.75, 0.9), Color(0.95, 0.92, 0.85)][i], 0.7, 0.0)
		var ang: float = i * PI * 0.5 + 0.4
		_add_box(Vector3(-6.2 + cos(ang) * 0.63, 1.35 + (i % 2) * 0.25, -4.8 + sin(ang) * 0.63), Vector3(0.45, 0.6, 0.03), poster, false)

	# Чёрный седан 90-х на дороге у обочины (Z = -16.8)
	var car_pos: Vector3 = Vector3(-5.8, -0.03, -16.8)
	var car_black: StandardMaterial3D = _make_mat(Color(0.05, 0.05, 0.07), 0.25, 0.0)
	car_black.metallic = 0.5
	var glass: StandardMaterial3D = _make_mat(Color(0.08, 0.12, 0.16), 0.1, 0.0)
	var tire: StandardMaterial3D = _make_mat(Color(0.04, 0.04, 0.04), 0.9, 0.0)
	_add_box(car_pos + Vector3(0, 0.55, 0), Vector3(4.3, 0.65, 1.85), car_black, true)
	_add_box(car_pos + Vector3(-0.15, 1.1, 0), Vector3(2.3, 0.55, 1.65), car_black, true)
	_add_box(car_pos + Vector3(-0.15, 1.1, 0), Vector3(2.34, 0.44, 1.68), glass, false)
	for wx: float in [-1.35, 1.35]:
		for wz: float in [-0.9, 0.9]:
			_add_box(car_pos + Vector3(wx, 0.32, wz), Vector3(0.62, 0.62, 0.22), tire, false)
	for fz: float in [-0.65, 0.65]:
		_add_box(car_pos + Vector3(2.16, 0.58, fz), Vector3(0.05, 0.2, 0.35), lamp_glow, false)





func _build_exterior_facade() -> void:
	# Наружная облицовка здания (красно-бордовый кирпич 90-х) и крыша с парапетом
	var brick_red: StandardMaterial3D = _finish("kiln", 1.92, 0.85)
	var roof_slate: StandardMaterial3D = _make_mat(Color(0.14, 0.15, 0.17), 0.8, 2.0)

	# Облицовка фасада тамбура слева и справа от двери (с запасом по ширине до ±3.40, чтобы закрыть серые углы!)
	_add_box(Vector3(-2.0, 2.0, -4.18), Vector3(2.8, 4.0, 0.06), brick_red, false)
	_add_box(Vector3(2.0, 2.0, -4.18), Vector3(2.8, 4.0, 0.06), brick_red, false)
	_add_box(Vector3(0, 3.125, -4.18), Vector3(1.2, 1.75, 0.06), brick_red, false)

	# Боковые наружные стены тамбура (перекрывают от Z = -4.21 до Z = 1.85 без щелей)
	_add_box(Vector3(-3.38, 2.0, -1.18), Vector3(0.06, 4.0, 6.06), brick_red, false)
	_add_box(Vector3(3.38, 2.0, -1.18), Vector3(0.06, 4.0, 6.06), brick_red, false)

	# Передняя фасадная стена основного зала слева и справа от тамбура (Z = 1.82)
	_add_box(Vector3(-7.75, 2.25, 1.82), Vector3(8.9, 4.5, 0.06), brick_red, false)
	_add_box(Vector3(7.75, 2.25, 1.82), Vector3(8.9, 4.5, 0.06), brick_red, false)

	# Боковые и задняя наружные стены всего клуба (чтобы со двора и сбоку не торчал серый бетон)
	_add_box(Vector3(-12.22, 2.25, 11.0), Vector3(0.06, 4.5, 18.4), brick_red, false)
	_add_box(Vector3(12.22, 2.25, 11.0), Vector3(0.06, 4.5, 18.4), brick_red, false)

	# Крыша над тамбуром и основным зданием + аккуратный кирпичный парапет
	_add_box(Vector3(0, 4.18, -1.18), Vector3(6.8, 0.16, 6.06), roof_slate, true)
	_add_box(Vector3(0, 4.68, 11.0), Vector3(24.5, 0.16, 18.4), roof_slate, true)
	_add_box(Vector3(0, 4.35, -4.15), Vector3(6.84, 0.35, 0.14), brick_red, false)
	_add_box(Vector3(0, 4.85, 1.84), Vector3(24.54, 0.35, 0.14), brick_red, false)




func _spawn_dumpster(corner_pos: Vector3) -> void:
	var dump_path: String = "res://assets/models/dumpster.glb"
	if ResourceLoader.exists(dump_path):
		var scene: PackedScene = load(dump_path)
		if scene:
			var inst: Node3D = scene.instantiate()
			inst.position = corner_pos
			inst.rotation_degrees.y = 180.0
			add_child(inst)

	# Полая коллизия из 5 стенок (дно + 4 борта), чтобы внутрь можно было складывать предметы
	var body: StaticBody3D = StaticBody3D.new()
	body.position = corner_pos
	var walls: Array = [
		[Vector3(0, 0.15, 0), Vector3(1.3, 0.08, 0.9)],
		[Vector3(0, 0.6, -0.42), Vector3(1.3, 0.9, 0.08)],
		[Vector3(0, 0.6, 0.42), Vector3(1.3, 0.9, 0.08)],
		[Vector3(-0.62, 0.6, 0), Vector3(0.08, 0.9, 0.9)],
		[Vector3(0.62, 0.6, 0), Vector3(0.08, 0.9, 0.9)],
	]
	for w: Array in walls:
		var col: CollisionShape3D = CollisionShape3D.new()
		col.position = w[0]
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = w[1]
		col.shape = shape
		body.add_child(col)
	add_child(body)

func _create_queue_gate(hinge_pos: Vector3, rot_y: float) -> void:
	var holder: Node3D = Node3D.new()
	holder.position = hinge_pos
	holder.rotation.y = rot_y
	add_child(holder)

	var gate: StaticBody3D = StaticBody3D.new()
	gate.name = "QueueGate"
	gate.add_to_group("queue_gate")
	var script_res: GDScript = load("res://scripts/queue_gate.gd")
	if script_res:
		gate.set_script(script_res)

	var col: CollisionShape3D = CollisionShape3D.new()
	col.position = Vector3(0, 0, -0.85)
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(0.22, 0.35, 1.6)
	col.shape = shape
	gate.add_child(col)

	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.position = Vector3(0, 0, -0.85)
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.08, 0.08, 1.65)
	mesh.mesh = box
	mesh.material_override = _make_mat(Color(0.85, 0.1, 0.12), 0.6, 0.0)
	gate.add_child(mesh)
	holder.add_child(gate)
