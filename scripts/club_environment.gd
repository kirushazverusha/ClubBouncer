extends Node3D

var _light_timer: float = 0.0
var _red_light: OmniLight3D
var _blue_light: OmniLight3D
var _disco_ball: MeshInstance3D
var _mirrors: Array[Dictionary] = []

func _ready() -> void:
	_setup_world_env()
	_build_street()
	_build_tambour()
	_build_main_hall()
	_build_rooms()
	_build_storage_interior()
	_build_toilet_interior()
	_build_backyard()
	_build_textures()
	_setup_lights()

func _process(delta: float) -> void:
	if _disco_ball:
		_disco_ball.rotate_y(delta * 0.9)
	_light_timer += delta
	if _light_timer >= 0.55:
		_light_timer = 0.0
		if _red_light and _blue_light:
			_red_light.visible = not _red_light.visible
			_blue_light.visible = not _blue_light.visible
	_update_mirrors()


func _make_mat(col: Color, rough: float = 0.75, bump: float = 2.5) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	if bump > 0.0:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.08
		var tex := NoiseTexture2D.new()
		tex.width = 256
		tex.height = 256
		tex.as_normal_map = true
		tex.bump_strength = bump
		tex.noise = noise
		mat.normal_enabled = true
		mat.normal_texture = tex
	return mat

func _setup_world_env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.01, 0.015, 0.04)
	sky_mat.sky_horizon_color = Color(0.03, 0.04, 0.09)
	sky_mat.ground_bottom_color = Color(0.01, 0.01, 0.015)
	sky_mat.ground_horizon_color = Color(0.03, 0.04, 0.09)
	sky_mat.sun_angle_max = 0.0
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.2, 0.17, 0.15)
	we.environment = env
	add_child(we)

	var star_count: int = 500
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = star_count

	var star_mesh: BoxMesh = BoxMesh.new()
	star_mesh.size = Vector3(0.28, 0.28, 0.28)
	mm.mesh = star_mesh

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1995

	for i: int in range(star_count):
		var theta: float = rng.randf_range(0.0, TAU)
		var phi: float = rng.randf_range(0.15, PI * 0.48)
		var radius: float = rng.randf_range(75.0, 110.0)
		var pos: Vector3 = Vector3(
			cos(theta) * cos(phi) * radius,
			sin(phi) * radius + 10.0,
			sin(theta) * cos(phi) * radius
		)
		var scale_val: float = rng.randf_range(0.5, 1.6)
		var t: Transform3D = Transform3D(Basis().scaled(Vector3.ONE * scale_val), pos)
		mm.set_instance_transform(i, t)
		var brightness: float = rng.randf_range(0.6, 1.0)
		mm.set_instance_color(i, Color(brightness * 0.9, brightness * 0.95, brightness))

	var mm_inst: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mm_inst.multimesh = mm
	var star_mat: StandardMaterial3D = StandardMaterial3D.new()
	star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star_mat.vertex_color_use_as_albedo = true
	mm_inst.material_override = star_mat
	add_child(mm_inst)


func _build_street() -> void:
	# 1. Тротуар перед клубом (светлее, бетонная плитка/асфальт, Z от -14.2 до +2.0)
	var sidewalk := _make_mat(Color(0.18, 0.18, 0.20), 0.85, 2.0)
	_add_box(Vector3(0, -0.25, -6.1), Vector3(24.0, 0.5, 16.2), sidewalk, true)

	# 2. Проезжая часть (тёмный дорожный асфальт, Z от -22.5 до -14.2) + белая разметка
	var road := _make_mat(Color(0.06, 0.06, 0.07), 0.9, 2.5)
	_add_box(Vector3(0, -0.28, -18.35), Vector3(24.0, 0.5, 8.3), road, true)
	var stripe := _make_mat(Color(0.85, 0.85, 0.85), 0.6, 0.0)
	for rx in [-9.0, -5.0, -1.0, 3.0, 7.0]:
		_add_box(Vector3(rx, -0.025, -18.3), Vector3(2.0, 0.01, 0.16), stripe, false)

	var invisible := StandardMaterial3D.new()
	invisible.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	invisible.albedo_color = Color(0, 0, 0, 0)
	_add_box(Vector3(0, 2.0, -22.3), Vector3(24.0, 4.0, 0.4), invisible, true)
	_add_box(Vector3(-11.8, 2.0, -10.25), Vector3(0.4, 4.0, 24.5), invisible, true)
	_add_box(Vector3(11.8, 2.0, -10.25), Vector3(0.4, 4.0, 24.5), invisible, true)

	_spawn_dumpster(Vector3(-3.95, 0.0, -3.2))

	var gold := _make_mat(Color(0.85, 0.68, 0.15), 0.3, 0.0)
	var velvet := _make_mat(Color(0.65, 0.05, 0.08), 0.8, 0.0)
	for z in [-5.0, -6.8, -8.6, -10.4, -12.2]:
		_add_box(Vector3(2.4, 0.5, z), Vector3(0.1, 1.0, 0.1), gold, true)
		_add_box(Vector3(4.0, 0.5, z), Vector3(0.1, 1.0, 0.1), gold, true)
	_add_box(Vector3(3.2, 0.85, -5.0), Vector3(1.6, 0.08, 0.08), velvet, true)
	_add_box(Vector3(4.0, 0.85, -8.6), Vector3(0.08, 0.08, 7.2), velvet, true)
	_add_box(Vector3(2.4, 0.85, -9.5), Vector3(0.08, 0.08, 5.4), velvet, true)

	_create_queue_gate(Vector3(2.4, 0.85, -5.0), 0.0)
	_build_street_props()
	_build_exterior_facade()


func _build_street_props() -> void:
	var concrete := _make_mat(Color(0.35, 0.35, 0.37), 0.9, 2.0)
	var iron := _make_mat(Color(0.14, 0.15, 0.17), 0.55, 1.5)

	# Бетонный бордюр вдоль дороги
	_add_box(Vector3(0, 0.06, -14.2), Vector3(24.0, 0.16, 0.25), concrete, true)

	# Металлический козырёк над входной дверью (С КОЛЛИЗИЕЙ) и урна-пепельница рядом
	_add_box(Vector3(0, 2.55, -4.65), Vector3(1.9, 0.1, 1.25), iron, true)
	_add_box(Vector3(-0.85, 2.75, -4.65), Vector3(0.04, 0.45, 0.04), iron, true)
	_add_box(Vector3(0.85, 2.75, -4.65), Vector3(0.04, 0.45, 0.04), iron, true)
	_add_box(Vector3(-1.4, 0.35, -4.45), Vector3(0.35, 0.7, 0.35), iron, true)
	_add_box(Vector3(-3.35, 2.2, -4.15), Vector3(0.14, 4.4, 0.14), iron, true)

	# Два уличных фонарных столба вдоль бордюра
	var lamp_glow := StandardMaterial3D.new()
	lamp_glow.albedo_color = Color(1.0, 0.88, 0.6)
	lamp_glow.emission_enabled = true
	lamp_glow.emission = Color(1.0, 0.82, 0.45)
	lamp_glow.emission_energy_multiplier = 2.5
	for lx in [-6.5, 6.5]:
		_add_box(Vector3(lx, 2.1, -13.9), Vector3(0.14, 4.2, 0.14), iron, true)
		_add_box(Vector3(lx, 4.15, -13.5), Vector3(0.22, 0.12, 0.9), iron, false)
		_add_box(Vector3(lx, 4.05, -13.2), Vector3(0.18, 0.08, 0.45), lamp_glow, false)
		var l := OmniLight3D.new()
		l.position = Vector3(lx, 3.8, -13.0)
		l.light_color = Color(1.0, 0.82, 0.52)
		l.omni_range = 11.0
		l.light_energy = 1.8
		add_child(l)

	# Советская афишная тумба С КОЛЛИЗИЕЙ (CSGCylinder3D) и шляпкой сверху
	var kiosk := CSGCylinder3D.new()
	kiosk.radius = 0.62
	kiosk.height = 2.4
	kiosk.sides = 16
	kiosk.position = Vector3(-6.2, 1.2, -4.8)
	kiosk.material = _make_mat(Color(0.16, 0.32, 0.24), 0.8, 1.5)
	kiosk.use_collision = true
	add_child(kiosk)

	var kiosk_cap := CSGCylinder3D.new()
	kiosk_cap.radius = 0.72
	kiosk_cap.height = 0.16
	kiosk_cap.sides = 16
	kiosk_cap.position = Vector3(-6.2, 2.45, -4.8)
	kiosk_cap.material = iron
	kiosk_cap.use_collision = true
	add_child(kiosk_cap)

	for i in 4:
		var poster := _make_mat([Color(0.9, 0.85, 0.2), Color(0.9, 0.3, 0.4), Color(0.2, 0.75, 0.9), Color(0.95, 0.92, 0.85)][i], 0.7, 0.0)
		var ang := i * PI * 0.5 + 0.4
		_add_box(Vector3(-6.2 + cos(ang) * 0.63, 1.35 + (i % 2) * 0.25, -4.8 + sin(ang) * 0.63), Vector3(0.45, 0.6, 0.03), poster, false)

	# Чёрный седан 90-х на дороге у обочины (Z = -16.8)
	var car_pos := Vector3(-5.8, -0.03, -16.8)
	var car_black := _make_mat(Color(0.05, 0.05, 0.07), 0.25, 0.0)
	car_black.metallic = 0.5
	var glass := _make_mat(Color(0.08, 0.12, 0.16), 0.1, 0.0)
	var tire := _make_mat(Color(0.04, 0.04, 0.04), 0.9, 0.0)
	_add_box(car_pos + Vector3(0, 0.55, 0), Vector3(4.3, 0.65, 1.85), car_black, true)
	_add_box(car_pos + Vector3(-0.15, 1.1, 0), Vector3(2.3, 0.55, 1.65), car_black, true)
	_add_box(car_pos + Vector3(-0.15, 1.1, 0), Vector3(2.34, 0.44, 1.68), glass, false)
	for wx in [-1.35, 1.35]:
		for wz in [-0.9, 0.9]:
			_add_box(car_pos + Vector3(wx, 0.32, wz), Vector3(0.62, 0.62, 0.22), tire, false)
	for fz in [-0.65, 0.65]:
		_add_box(car_pos + Vector3(2.16, 0.58, fz), Vector3(0.05, 0.2, 0.35), lamp_glow, false)


func _build_exterior_facade() -> void:
	# Наружная облицовка здания (красно-бордовый кирпич 90-х) и крыша с парапетом
	var brick_red := _make_mat(Color(0.36, 0.13, 0.11), 0.85, 3.0)
	var roof_slate := _make_mat(Color(0.14, 0.15, 0.17), 0.8, 2.0)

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
	var dump_path := "res://assets/models/dumpster.glb"
	if ResourceLoader.exists(dump_path):
		var scene: PackedScene = load(dump_path)
		if scene:
			var inst: Node3D = scene.instantiate()
			inst.position = corner_pos
			inst.rotation_degrees.y = 180.0
			add_child(inst)

	# Полая коллизия из 5 стенок (дно + 4 борта), чтобы внутрь можно было складывать предметы
	var body := StaticBody3D.new()
	body.position = corner_pos
	var walls := [
		[Vector3(0, 0.15, 0), Vector3(1.3, 0.08, 0.9)],
		[Vector3(0, 0.6, -0.42), Vector3(1.3, 0.9, 0.08)],
		[Vector3(0, 0.6, 0.42), Vector3(1.3, 0.9, 0.08)],
		[Vector3(-0.62, 0.6, 0), Vector3(0.08, 0.9, 0.9)],
		[Vector3(0.62, 0.6, 0), Vector3(0.08, 0.9, 0.9)],
	]
	for w in walls:
		var col := CollisionShape3D.new()
		col.position = w[0]
		var shape := BoxShape3D.new()
		shape.size = w[1]
		col.shape = shape
		body.add_child(col)
	add_child(body)

func _create_queue_gate(hinge_pos: Vector3, rot_y: float) -> void:
	var holder := Node3D.new()
	holder.position = hinge_pos
	holder.rotation.y = rot_y
	add_child(holder)

	var gate := StaticBody3D.new()
	gate.name = "QueueGate"
	gate.add_to_group("queue_gate")
	var script_res: GDScript = load("res://scripts/queue_gate.gd")
	if script_res:
		gate.set_script(script_res)

	var col := CollisionShape3D.new()
	col.position = Vector3(0, 0, -0.85)
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.22, 0.35, 1.6)
	col.shape = shape
	gate.add_child(col)

	var mesh := MeshInstance3D.new()
	mesh.position = Vector3(0, 0, -0.85)
	var box := BoxMesh.new()
	box.size = Vector3(0.08, 0.08, 1.65)
	mesh.mesh = box
	mesh.material_override = _make_mat(Color(0.85, 0.1, 0.12), 0.6, 0.0)
	gate.add_child(mesh)
	holder.add_child(gate)

func _build_tambour() -> void:
	# Двухцветные стены 90-х: побелка сверху, сине-зелёная масляная краска снизу
	var wall_top := _make_mat(Color(0.76, 0.72, 0.64), 0.9, 2.0)
	var wall_bottom := _make_mat(Color(0.14, 0.34, 0.30), 0.45, 1.5)
	var floor_m := _make_mat(Color(0.24, 0.14, 0.14), 0.55, 2.0)
	var ceiling_m := _make_mat(Color(0.82, 0.82, 0.80), 0.8, 1.0)
	var wood := _make_mat(Color(0.25, 0.14, 0.08), 0.6, 1.5)
	var iron := _make_mat(Color(0.16, 0.17, 0.19), 0.5, 1.0)

	# Пол чуть выше уличного тротуара (верх на Y = +0.02), чтобы убрать Z-fighting / мерцание при ходьбе
	_add_box(Vector3(0, -0.23, -1.0), Vector3(6.4, 0.5, 6.0), floor_m, true)
	_add_box(Vector3(0, 4.1, -1.0), Vector3(6.4, 0.2, 6.0), ceiling_m, true)
	for gz in [-3.0, -1.0, 1.0]:
		_add_box(Vector3(0, 3.98, gz), Vector3(6.1, 0.04, 0.08), iron, false)

	# Боковые стены (побелка + нижняя масляная панель + деревянный молдинг)
	_add_box(Vector3(-3.2, 2.0, -1.0), Vector3(0.3, 4.0, 6.0), wall_top, true)
	_add_box(Vector3(3.2, 2.0, -1.0), Vector3(0.3, 4.0, 6.0), wall_top, true)
	_add_box(Vector3(-3.03, 0.75, -1.0), Vector3(0.04, 1.5, 5.8), wall_bottom, false)
	_add_box(Vector3(3.03, 0.75, -1.0), Vector3(0.04, 1.5, 5.8), wall_bottom, false)
	_add_box(Vector3(-3.02, 1.51, -1.0), Vector3(0.06, 0.06, 5.8), wood, false)
	_add_box(Vector3(3.02, 1.51, -1.0), Vector3(0.06, 0.06, 5.8), wood, false)

	# Передняя и задняя стены с проёмами + такая же двухцветная панель на всех 4 стенах
	_wall_with_opening("x", -4.0, -3.2, 3.2, 0.0, wall_top)
	_create_door("door_street", Vector3(-0.6, 0.02, -4.0))
	_wall_with_opening("x", 2.0, -3.2, 3.2, 0.0, wall_top)
	_create_door("door_hall", Vector3(-0.6, 0.02, 2.0))

	for wall_z in [-3.83, 1.83]:
		for side_x in [-1.825, 1.825]:
			_add_box(Vector3(side_x, 0.75, wall_z), Vector3(2.45, 1.5, 0.04), wall_bottom, false)
			_add_box(Vector3(side_x, 1.51, wall_z), Vector3(2.45, 0.06, 0.06), wood, false)

	# Советский ковёр слева
	var carpet := _make_mat(Color(0.48, 0.08, 0.08), 0.9, 3.5)
	if ResourceLoader.exists("res://assets/textures/carpet_90s.png"):
		carpet.albedo_color = Color.WHITE
		carpet.albedo_texture = load("res://assets/textures/carpet_90s.png")
	_add_box(Vector3(-3.0, 2.25, -1.0), Vector3(0.04, 1.8, 3.4), carpet, false)

	# Жёлтая разметка на 2 человек по центру тамбура (чуть выше пола +0.025)
	var zone_mat := _make_mat(Color(0.85, 0.65, 0.1), 0.5, 0.0)
	_add_box(Vector3(-0.85, 0.025, -1.0), Vector3(1.1, 0.01, 1.1), zone_mat, false)
	_add_box(Vector3(0.85, 0.025, -1.0), Vector3(1.1, 0.01, 1.1), zone_mat, false)

	# Атрибутика 90-х: стойка досмотра, лампа охранника, магнитофон и урна
	_add_box(Vector3(2.45, 0.52, -1.0), Vector3(0.95, 1.0, 1.9), wood, true)
	_add_box(Vector3(2.2, 1.07, -0.4), Vector3(0.22, 0.08, 0.22), iron, false)
	_add_box(Vector3(2.2, 1.34, -0.4), Vector3(0.04, 0.5, 0.04), iron, false)
	var shade := _make_mat(Color(0.15, 0.45, 0.2), 0.4, 0.0)
	_add_box(Vector3(2.05, 1.57, -0.4), Vector3(0.28, 0.16, 0.28), shade, false)
	_add_box(Vector3(2.45, 1.16, -1.45), Vector3(0.24, 0.26, 0.55), iron, false)
	_add_box(Vector3(2.45, 0.37, 0.35), Vector3(0.45, 0.7, 0.45), iron, true)


func _build_main_hall() -> void:
	# Стильные стены клуба 90-х: тёмный бордово-кирпичный тон + тёмный глянцевый пол
	var wall_mat := _make_mat(Color(0.24, 0.09, 0.14), 0.75, 2.5)
	var acoustic_mat := _make_mat(Color(0.08, 0.08, 0.11), 0.9, 3.0)
	var floor_mat := _make_mat(Color(0.07, 0.07, 0.09), 0.35, 1.5)
	var iron := _make_mat(Color(0.14, 0.14, 0.16), 0.5, 1.0)

	# Пол и потолок большого зала
	_add_box(Vector3(0, -0.25, 11.0), Vector3(24.4, 0.5, 18.0), floor_mat, true)
	_add_box(Vector3(0, 4.6, 11.0), Vector3(24.4, 0.2, 18.0), acoustic_mat, true)

	# Внешние стены и фасад зала по Z = 2.0
	_add_box(Vector3(-12.0, 2.25, 11.0), Vector3(0.4, 4.5, 18.0), wall_mat, true)
	_add_box(Vector3(12.0, 2.25, 11.0), Vector3(0.4, 4.5, 18.0), wall_mat, true)
	# Задняя стена с проёмом 1.2м на задний двор (центр X=3.6, справа от пульта)
	_wall_with_opening("x", 20.0, -12.0, 12.0, 3.6, wall_mat)
	_create_door("door_backyard", Vector3(3.0, 0.0, 20.0))
	_add_box(Vector3(-7.7, 2.25, 2.0), Vector3(9.0, 4.5, 0.3), wall_mat, true)
	_add_box(Vector3(7.7, 2.25, 2.0), Vector3(9.0, 4.5, 0.3), wall_mat, true)
	# Облицовка со стороны зала вокруг двери на танцпол: бежевая стена тамбура не должна просвечивать
	_add_box(Vector3(-1.9, 2.25, 2.16), Vector3(2.6, 4.5, 0.04), wall_mat, false)
	_add_box(Vector3(1.9, 2.25, 2.16), Vector3(2.6, 4.5, 0.04), wall_mat, false)
	_add_box(Vector3(0, 3.375, 2.16), Vector3(1.2, 2.25, 0.04), wall_mat, false)

	# Внутренние стены зала с проёмами в левое крыло и туалеты (высота 4.5м без щелей)
	_wall_with_opening("z", -6.0, 2.0, 11.0, 6.5, wall_mat)
	_wall_with_opening("z", -6.0, 11.0, 20.0, 15.5, wall_mat)
	for seg in [[2.7, 1.4], [6.375, 3.55], [10.175, 1.65]]:
		_add_box(Vector3(6.0, 2.25, seg[0]), Vector3(0.3, 4.5, seg[1]), wall_mat, true)
	for c in [4.0, 8.75]:
		_add_box(Vector3(6.0, 3.375, c), Vector3(0.3, 2.25, 1.2), wall_mat, true)

	# Неоновые полосы 90-х на стенах зала
	var neon_pink := _make_glow_mat(Color(1.0, 0.15, 0.55), 2.5)
	var neon_cyan := _make_glow_mat(Color(0.1, 0.85, 1.0), 2.5)
	_add_box(Vector3(0, 3.4, 19.76), Vector3(11.0, 0.08, 0.05), neon_pink, false)
	_add_box(Vector3(-5.82, 3.4, 11.0), Vector3(0.05, 0.08, 16.0), neon_cyan, false)
	_add_box(Vector3(5.82, 3.85, 6.5), Vector3(0.05, 0.08, 8.0), neon_pink, false)

	# Светящийся танцпол с неоновой окантовкой
	var dance_mat := _make_mat(Color(0.18, 0.05, 0.28), 0.25, 0.5)
	_add_box(Vector3(0, 0.01, 10.5), Vector3(8.6, 0.02, 7.6), dance_mat, false)
	_add_box(Vector3(0, 0.015, 6.7), Vector3(8.7, 0.02, 0.08), neon_pink, false)
	_add_box(Vector3(0, 0.015, 14.3), Vector3(8.7, 0.02, 0.08), neon_cyan, false)

	# Зеркальный диско-шар под потолком над танцполом
	_add_box(Vector3(0, 4.15, 10.5), Vector3(0.04, 0.7, 0.04), iron, false)
	_disco_ball = MeshInstance3D.new()
	var ball_mesh := SphereMesh.new()
	ball_mesh.radius = 0.52
	ball_mesh.height = 1.04
	ball_mesh.radial_segments = 16
	ball_mesh.rings = 10
	_disco_ball.mesh = ball_mesh
	_disco_ball.position = Vector3(0, 3.6, 10.5)
	var mirror_ball := StandardMaterial3D.new()
	mirror_ball.albedo_color = Color(0.9, 0.92, 0.96)
	mirror_ball.metallic = 0.95
	mirror_ball.roughness = 0.08
	mirror_ball.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	_disco_ball.material_override = mirror_ball
	add_child(_disco_ball)

	# Пульт диджея в глубине зала + 4 советские колонки «Радиотехника S-90»
	var dj_mat := _make_mat(Color(0.1, 0.1, 0.13), 0.45, 1.0)
	_add_box(Vector3(0, 0.6, 18.2), Vector3(3.2, 1.2, 1.0), dj_mat, true)
	_add_box(Vector3(0, 1.22, 18.2), Vector3(3.1, 0.04, 0.9), neon_cyan, false)
	# Живой диджей за пультом: фигура, музыка и голосовые заказы — в dj_booth.gd
	var dj := StaticBody3D.new()
	dj.name = "DjBooth"
	dj.position = Vector3(0, 0, 18.2)
	var dj_script: GDScript = load("res://scripts/dj_booth.gd")
	if dj_script:
		dj.set_script(dj_script)
	add_child(dj)

	var speaker_box := _make_mat(Color(0.18, 0.11, 0.08), 0.6, 1.5)
	var woofer_mat := _make_mat(Color(0.05, 0.05, 0.06), 0.4, 0.0)
	var silver_ring := _make_mat(Color(0.75, 0.77, 0.8), 0.2, 0.0)
	silver_ring.metallic = 0.85
	for sx in [-2.6, -2.05, 2.05, 2.6]:
		_add_box(Vector3(sx, 0.85, 18.3), Vector3(0.48, 1.7, 0.45), speaker_box, true)
		_add_box(Vector3(sx, 0.52, 18.06), Vector3(0.32, 0.32, 0.04), silver_ring, false)
		_add_box(Vector3(sx, 0.52, 18.04), Vector3(0.24, 0.24, 0.04), woofer_mat, false)
		_add_box(Vector3(sx, 1.15, 18.06), Vector3(0.18, 0.18, 0.04), silver_ring, false)
		_add_box(Vector3(sx, 1.45, 18.06), Vector3(0.12, 0.12, 0.04), woofer_mat, false)


func _create_door(group_name: String, hinge_pos: Vector3) -> void:
	var door := AnimatableBody3D.new()
	door.position = hinge_pos
	door.add_to_group(group_name)
	var script_res: GDScript = load("res://scripts/club_door.gd")
	if script_res:
		door.set_script(script_res)
	add_child(door)

func _build_rooms() -> void:
	# Тёплый клубный оттенок стен зала (бордово-кирпичный), а не серо-бежевый
	var wall_mat := _make_mat(Color(0.24, 0.09, 0.14), 0.75, 2.5)
	var wood := _make_mat(Color(0.22, 0.13, 0.08), 0.65, 1.5)
	var metal := _make_mat(Color(0.3, 0.32, 0.35), 0.5, 1.0)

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
	_build_boss_office()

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
	var porcelain := _make_mat(Color(0.92, 0.92, 0.94), 0.2, 0.0)
	var mirror_mat := _make_mat(Color(0.75, 0.85, 0.9), 0.02, 0.0)
	mirror_mat.metallic = 1.0

	# Женский туалет (Z = 2..6.5): 2 раковины и большое зеркало на перегородке Z = 6.3
	for sx in [7.6, 8.7]:
		_add_box(Vector3(sx, 0.82, 6.1), Vector3(0.55, 0.22, 0.45), porcelain, true)
		_add_box(Vector3(sx, 0.42, 6.18), Vector3(0.16, 0.6, 0.16), porcelain, true)
	# Настоящее зеркало в женском туалете (смотрит в -Z, висит поверх плитки Z = 6.28)
	_create_real_mirror(Vector3(8.15, 1.55, 6.28), Vector3(0.0, 0.0, -1.0), Vector2(1.8, 0.9))

	# Мужской туалет (Z = 6.5..11.0): 2 писсуара и раковина с настоящим зеркалом поверх плитки Z = 6.78
	for ux in [7.2, 8.1]:
		_add_box(Vector3(ux, 0.95, 6.82), Vector3(0.38, 0.62, 0.28), porcelain, true)
	_add_box(Vector3(9.3, 0.82, 6.9), Vector3(0.55, 0.22, 0.45), porcelain, true)
	_add_box(Vector3(9.3, 0.42, 6.82), Vector3(0.16, 0.6, 0.16), porcelain, true)
	_create_real_mirror(Vector3(9.3, 1.55, 6.78), Vector3(0.0, 0.0, 1.0), Vector2(0.85, 0.9))





		# Барная зона справа от мужского туалета (Z = 11..20, открыта на танцпол)
	var bar_mat := _make_mat(Color(0.24, 0.11, 0.08), 0.45, 1.0)
	var stool_mat := _make_mat(Color(0.75, 0.1, 0.22), 0.35, 0.0)
	var neon_bar := _make_glow_mat(Color(1.0, 0.55, 0.1), 2.2)
	var neon_pink_bar := _make_glow_mat(Color(1.0, 0.15, 0.6), 2.2)

	# Стойка бара с неоновой подсветкой снизу и столешницей
	_add_box(Vector3(8.2, 0.55, 15.5), Vector3(0.9, 1.1, 6.2), bar_mat, true)
	_add_box(Vector3(7.73, 0.95, 15.5), Vector3(0.05, 0.06, 6.1), neon_pink_bar, false)
	_add_box(Vector3(8.2, 1.12, 15.5), Vector3(1.15, 0.08, 6.4), wood, true)

	# Задний шкаф-витрина с 3 полками и неоновой подсветкой
	_add_box(Vector3(11.45, 1.15, 15.5), Vector3(0.65, 2.3, 6.4), bar_mat, true)
	for shelf_y in [1.25, 1.75, 2.25]:
		_add_box(Vector3(11.1, shelf_y, 15.5), Vector3(0.35, 0.05, 6.1), neon_bar, false)
		# Ряд разноцветных бутылок на каждой полке
		for bi in 10:
			var bz := 12.8 + bi * 0.58
			var b_col: Color = [Color(0.1, 0.6, 0.2), Color(0.75, 0.35, 0.05), Color(0.85, 0.15, 0.2), Color(0.85, 0.88, 0.92)][(bi + int(shelf_y * 10)) % 4]
			var b_mat := _make_mat(b_col, 0.15, 0.0)
			_add_box(Vector3(11.1, shelf_y + 0.18, bz), Vector3(0.11, 0.32, 0.11), b_mat, false)
			_add_box(Vector3(11.1, shelf_y + 0.38, bz), Vector3(0.05, 0.1, 0.05), b_mat, false)

	# Стаканы, пепельница и касса на барной стойке + неоновая надпись «БАР»
	var glass_cup := _make_mat(Color(0.8, 0.92, 0.98), 0.1, 0.0)
	for gz in [13.5, 13.75, 15.2, 15.45, 17.0]:
		_add_box(Vector3(8.1, 1.22, gz), Vector3(0.09, 0.12, 0.09), glass_cup, false)
	_add_box(Vector3(8.2, 1.32, 17.8), Vector3(0.45, 0.32, 0.45), metal, true)

	var bar_lbl := Label3D.new()
	bar_lbl.text = "БАР"
	bar_lbl.position = Vector3(11.05, 2.85, 15.5)
	bar_lbl.rotation.y = deg_to_rad(-90)
	bar_lbl.font_size = 96
	bar_lbl.modulate = Color(1.0, 0.25, 0.65)
	add_child(bar_lbl)

	# 4 барных стула перед стойкой
	for sz in [13.2, 14.7, 16.2, 17.7]:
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
func _build_storage_interior() -> void:
	var oil_paint: StandardMaterial3D = _make_mat(Color(0.14, 0.34, 0.30), 0.45, 1.5)
	var whitewash: StandardMaterial3D = _make_mat(Color(0.76, 0.72, 0.64), 0.9, 2.0)
	var lino: StandardMaterial3D = _make_mat(Color(0.35, 0.33, 0.24), 0.5, 1.0)
	var metal_gray: StandardMaterial3D = _make_mat(Color(0.45, 0.47, 0.5), 0.4, 1.0)
	metal_gray.metallic = 0.6
	var wood_dark: StandardMaterial3D = _make_mat(Color(0.3, 0.19, 0.1), 0.6, 1.5)
	var derm: StandardMaterial3D = _make_mat(Color(0.28, 0.15, 0.1), 0.35, 0.5)
	var beige: StandardMaterial3D = _make_mat(Color(0.75, 0.72, 0.6), 0.5, 0.0)
	var dark_plastic: StandardMaterial3D = _make_mat(Color(0.08, 0.08, 0.09), 0.5, 0.0)

	# Потёртый линолеум
	_add_box(Vector3(-9.0, 0.012, 6.5), Vector3(5.6, 0.02, 8.6), lino, false)

	# Стены: низ 1.4 м масляной краской, верх побелкой (проём двери X=-6 обходим сегментами)
	_add_box(Vector3(-11.76, 0.7, 6.5), Vector3(0.04, 1.4, 8.9), oil_paint, false)
	_add_box(Vector3(-11.76, 2.95, 6.5), Vector3(0.04, 3.1, 8.9), whitewash, false)
	_add_box(Vector3(-9.0, 0.7, 2.19), Vector3(5.8, 1.4, 0.04), oil_paint, false)
	_add_box(Vector3(-9.0, 2.95, 2.19), Vector3(5.8, 3.1, 0.04), whitewash, false)
	_add_box(Vector3(-9.0, 0.7, 10.81), Vector3(5.8, 1.4, 0.04), oil_paint, false)
	_add_box(Vector3(-9.0, 2.95, 10.81), Vector3(5.8, 3.1, 0.04), whitewash, false)
	for cz: float in [3.95, 9.05]:
		_add_box(Vector3(-6.19, 0.7, cz), Vector3(0.04, 1.4, 3.9), oil_paint, false)
		_add_box(Vector3(-6.19, 2.95, cz), Vector3(0.04, 3.1, 3.9), whitewash, false)
	_add_box(Vector3(-6.19, 3.375, 6.5), Vector3(0.04, 2.25, 1.2), whitewash, false)

	# Тусклая лампа дневного света на потолке
	var tube_mat: StandardMaterial3D = _make_glow_mat(Color(0.85, 0.92, 1.0), 1.2)
	_add_box(Vector3(-9.0, 4.42, 6.5), Vector3(1.0, 0.08, 0.18), tube_mat, false)
	var cold_lamp: OmniLight3D = OmniLight3D.new()
	cold_lamp.position = Vector3(-9.0, 4.0, 6.5)
	cold_lamp.light_color = Color(0.8, 0.88, 1.0)
	cold_lamp.omni_range = 10.0
	cold_lamp.light_energy = 0.8
	add_child(cold_lamp)

	# Железные шкафчики-раздевалки (3 секции) вдоль дальней стены
	for lz: float in [3.0, 3.8, 4.6]:
		_add_box(Vector3(-11.45, 0.9, lz), Vector3(0.55, 1.8, 0.72), metal_gray, true)
		_add_box(Vector3(-11.16, 1.5, lz), Vector3(0.02, 0.3, 0.5), dark_plastic, false)
		_add_box(Vector3(-11.15, 1.0, lz + 0.25), Vector3(0.03, 0.14, 0.03), dark_plastic, false)

	# Стол дежурного: пузатый монитор с зелёным экраном, лампа, рация, гранёный стакан, пепельница
	var screen_mat: StandardMaterial3D = _make_glow_mat(Color(0.2, 0.8, 0.3), 1.6)
	var green_shade: StandardMaterial3D = _make_mat(Color(0.15, 0.45, 0.2), 0.4, 0.0)
	_add_box(Vector3(-9.35, 1.02, 6.5), Vector3(0.45, 0.42, 0.42), beige, true)
	_add_box(Vector3(-9.35, 1.04, 6.73), Vector3(0.34, 0.28, 0.02), screen_mat, false)
	_add_box(Vector3(-8.5, 0.82, 6.2), Vector3(0.18, 0.04, 0.18), dark_plastic, false)
	_add_box(Vector3(-8.5, 0.98, 6.2), Vector3(0.035, 0.3, 0.035), metal_gray, false)
	_add_box(Vector3(-8.5, 1.15, 6.26), Vector3(0.24, 0.12, 0.16), green_shade, false)
	_add_box(Vector3(-8.7, 0.91, 6.72), Vector3(0.06, 0.2, 0.035), dark_plastic, false)
	_add_box(Vector3(-8.7, 1.06, 6.72), Vector3(0.012, 0.14, 0.012), dark_plastic, false)
	var glass_mat: StandardMaterial3D = StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.85, 0.9, 0.95, 0.6)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.1
	var glass_cyl: CSGCylinder3D = CSGCylinder3D.new()
	glass_cyl.position = Vector3(-8.85, 0.87, 6.3)
	glass_cyl.radius = 0.035
	glass_cyl.height = 0.11
	glass_cyl.material = glass_mat
	add_child(glass_cyl)
	var ashtray: CSGCylinder3D = CSGCylinder3D.new()
	ashtray.position = Vector3(-8.55, 0.83, 6.6)
	ashtray.radius = 0.08
	ashtray.height = 0.03
	ashtray.material = metal_gray
	add_child(ashtray)

	# Продавленный дерматиновый диванчик у стены Z=2
	_add_box(Vector3(-9.5, 0.25, 2.6), Vector3(1.9, 0.3, 0.75), derm, true)
	_add_box(Vector3(-9.5, 0.62, 2.3), Vector3(1.9, 0.5, 0.16), derm, true)
	_add_box(Vector3(-10.4, 0.42, 2.6), Vector3(0.16, 0.45, 0.75), derm, true)
	_add_box(Vector3(-8.6, 0.42, 2.6), Vector3(0.16, 0.45, 0.75), derm, true)
	_add_box(Vector3(-9.5, 0.43, 2.62), Vector3(0.9, 0.1, 0.62), _make_mat(Color(0.22, 0.11, 0.07), 0.4, 0.5), false)

	# Стенд спецсредств у входа: щит + маркеры для будущего спавна снаряжения
	_add_box(Vector3(-6.2, 1.3, 4.6), Vector3(0.06, 1.5, 1.3), wood_dark, true)
	var baton_slot: Marker3D = Marker3D.new()
	baton_slot.name = "BatonSlot"
	baton_slot.position = Vector3(-6.3, 1.7, 4.25)
	add_child(baton_slot)
	var taser_slot: Marker3D = Marker3D.new()
	taser_slot.name = "TaserSlot"
	taser_slot.position = Vector3(-6.3, 1.7, 4.95)
	add_child(taser_slot)
	var mop_slot: Marker3D = Marker3D.new()
	mop_slot.name = "MopSlot"
	mop_slot.position = Vector3(-6.3, 0.8, 4.6)
	add_child(mop_slot)

	# Ведро со шваброй в дальнем углу
	var bucket: CSGCylinder3D = CSGCylinder3D.new()
	bucket.position = Vector3(-11.4, 0.17, 10.4)
	bucket.radius = 0.17
	bucket.height = 0.34
	bucket.use_collision = true
	bucket.material = _make_mat(Color(0.3, 0.35, 0.45), 0.5, 0.0)
	add_child(bucket)
	var mop_handle: CSGCylinder3D = CSGCylinder3D.new()
	mop_handle.position = Vector3(-11.32, 0.9, 10.45)
	mop_handle.radius = 0.02
	mop_handle.height = 1.4
	mop_handle.rotation.z = 0.12
	mop_handle.material = wood_dark
	add_child(mop_handle)

	# Схема эвакуации на дальней стене: красная рамка, белое поле, зелёная стрелка
	var red_frame: StandardMaterial3D = _make_mat(Color(0.7, 0.1, 0.1), 0.6, 0.0)
	var paper: StandardMaterial3D = _make_mat(Color(0.92, 0.92, 0.88), 0.7, 0.0)
	var green_sign: StandardMaterial3D = _make_mat(Color(0.1, 0.6, 0.2), 0.5, 0.0)
	_add_box(Vector3(-11.72, 2.1, 8.4), Vector3(0.03, 0.72, 0.54), red_frame, false)
	_add_box(Vector3(-11.69, 2.1, 8.4), Vector3(0.02, 0.6, 0.42), paper, false)
	_add_box(Vector3(-11.66, 2.08, 8.4), Vector3(0.02, 0.07, 0.3), green_sign, false)
	_add_box(Vector3(-11.66, 2.15, 8.52), Vector3(0.02, 0.14, 0.07), green_sign, false)

# Панель отделки (низ/верх) вдоль стены санузла: seg = [центр, длина]
func _toilet_wall_panel(fixed: float, axis: String, segs: Array, tile: StandardMaterial3D, upper: StandardMaterial3D) -> void:
	for seg: Array in segs:
		var c: float = seg[0]
		var l: float = seg[1]
		if axis == "x":
			_add_box(Vector3(fixed, 1.0, c), Vector3(0.04, 2.0, l), tile, false)
			_add_box(Vector3(fixed, 3.25, c), Vector3(0.04, 2.5, l), upper, false)
		else:
			_add_box(Vector3(c, 1.0, fixed), Vector3(l, 2.0, 0.04), tile, false)
			_add_box(Vector3(c, 3.25, fixed), Vector3(l, 2.5, 0.04), upper, false)

# Интерьер санузлов Ж и М: советский кафель, диспенсеры, сушилки, вёдра, плафоны
func _build_toilet_interior() -> void:
	# Мелкая кафельная плитка: частый процедурный шум как normal map
	var tile_noise: FastNoiseLite = FastNoiseLite.new()
	tile_noise.frequency = 1.1
	var tile_bump: NoiseTexture2D = NoiseTexture2D.new()
	tile_bump.width = 256
	tile_bump.height = 256
	tile_bump.as_normal_map = true
	tile_bump.bump_strength = 1.6
	tile_bump.noise = tile_noise
	var tile: StandardMaterial3D = StandardMaterial3D.new()
	tile.albedo_color = Color(0.84, 0.88, 0.9)
	tile.roughness = 0.2
	tile.normal_enabled = true
	tile.normal_texture = tile_bump
	var tile_upper: StandardMaterial3D = _make_mat(Color(0.8, 0.8, 0.76), 0.9, 1.0)
	var tile_floor: StandardMaterial3D = StandardMaterial3D.new()
	tile_floor.albedo_color = Color(0.72, 0.76, 0.78)
	tile_floor.roughness = 0.35
	tile_floor.normal_enabled = true
	tile_floor.normal_texture = tile_bump

	# Полы в плитку
	_add_box(Vector3(9.0, 0.012, 4.25), Vector3(5.5, 0.02, 4.1), tile_floor, false)
	_add_box(Vector3(9.0, 0.012, 8.75), Vector3(5.5, 0.02, 4.1), tile_floor, false)

	# Ж (Z 2..6.5): стена с дверью 3.4..4.6 обходится сегментами
	_toilet_wall_panel(6.19, "x", [[2.7, 1.4], [5.55, 1.9]], tile, tile_upper)
	_add_box(Vector3(6.19, 3.375, 4.0), Vector3(0.04, 2.25, 1.2), tile_upper, false)
	_toilet_wall_panel(11.73, "x", [[4.25, 4.5]], tile, tile_upper)
	_toilet_wall_panel(2.19, "z", [[9.0, 5.8]], tile, tile_upper)
	_toilet_wall_panel(6.31, "z", [[9.0, 5.8]], tile, tile_upper)
	# М (Z 6.5..11): дверь 8.15..9.35
	_toilet_wall_panel(6.19, "x", [[7.325, 1.65], [10.175, 1.65]], tile, tile_upper)
	_add_box(Vector3(6.19, 3.375, 8.75), Vector3(0.04, 2.25, 1.2), tile_upper, false)
	_toilet_wall_panel(11.73, "x", [[8.75, 4.5]], tile, tile_upper)
	_toilet_wall_panel(10.81, "z", [[9.0, 5.8]], tile, tile_upper)
	_toilet_wall_panel(6.75, "z", [[9.0, 5.8]], tile, tile_upper)

	var plastic_white: StandardMaterial3D = _make_mat(Color(0.9, 0.9, 0.92), 0.35, 0.0)
	var plastic_dark: StandardMaterial3D = _make_mat(Color(0.2, 0.2, 0.22), 0.5, 0.0)

	# Диспенсеры туалетной бумаги в кабинках (на боковой стенке у дальней перегородки)
	for stall_z: float in [2.55, 4.06, 7.05, 8.56]:
		_add_box(Vector3(11.3, 0.75, stall_z - 1.39), Vector3(0.14, 0.2, 0.05), plastic_white, false)

	# Сушилки для рук у раковин
	_add_box(Vector3(6.9, 1.5, 6.28), Vector3(0.26, 0.32, 0.14), plastic_white, false)
	_add_box(Vector3(6.9, 1.42, 6.19), Vector3(0.16, 0.05, 0.06), plastic_dark, false)
	_add_box(Vector3(10.0, 1.5, 6.82), Vector3(0.26, 0.32, 0.14), plastic_white, false)
	_add_box(Vector3(10.0, 1.42, 6.91), Vector3(0.16, 0.05, 0.06), plastic_dark, false)

	# Мусорные вёдра у входа в каждый санузел
	var bin_w: CSGCylinder3D = CSGCylinder3D.new()
	bin_w.position = Vector3(6.55, 0.2, 5.2)
	bin_w.radius = 0.16
	bin_w.height = 0.4
	bin_w.use_collision = true
	bin_w.material = plastic_dark
	add_child(bin_w)
	var bin_m: CSGCylinder3D = CSGCylinder3D.new()
	bin_m.position = Vector3(6.55, 0.2, 10.3)
	bin_m.radius = 0.16
	bin_m.height = 0.4
	bin_m.use_collision = true
	bin_m.material = plastic_dark
	add_child(bin_m)

	# Тёплые тусклые плафоны над санузлами
	var plafond_mat: StandardMaterial3D = _make_glow_mat(Color(1.0, 0.88, 0.65), 1.4)
	for pz: float in [4.2, 8.7]:
		_add_box(Vector3(9.0, 4.42, pz), Vector3(0.34, 0.1, 0.34), plafond_mat, false)

func _build_backyard() -> void:
	var asphalt := _make_mat(Color(0.07, 0.07, 0.08), 0.95, 3.0)
	var brick := _make_mat(Color(0.32, 0.18, 0.13), 0.9, 3.5)
	var wood := _make_mat(Color(0.3, 0.2, 0.12), 0.9, 2.0)
	var rusty := _make_mat(Color(0.45, 0.25, 0.12), 0.85, 3.0)
	var dark_metal := _make_mat(Color(0.12, 0.12, 0.13), 0.7, 1.5)

	# Курилка 90-х: X -6..6, Z 20..28, передняя стена — задняя стена зала
	_add_box(Vector3(0, -0.25, 24.2), Vector3(12.0, 0.5, 8.0), asphalt, true)
	_add_box(Vector3(-6.2, 1.9, 24.2), Vector3(0.4, 3.8, 8.4), brick, true)
	_add_box(Vector3(6.2, 1.9, 24.2), Vector3(0.4, 3.8, 8.4), brick, true)
	_add_box(Vector3(0, 1.9, 28.2), Vector3(12.8, 3.8, 0.4), brick, true)

	# Тусклый фонарь на задней стене
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 3.3, 27.6)
	lamp.light_color = Color(1.0, 0.8, 0.5)
	lamp.omni_range = 13.0
	lamp.light_energy = 1.1
	add_child(lamp)
	_add_box(Vector3(0, 3.4, 27.9), Vector3(0.3, 0.15, 0.3), dark_metal, false)

	# Ржавая бочка с тлеющими углями
	var barrel := CSGCylinder3D.new()
	barrel.position = Vector3(-2.2, 0.55, 24.5)
	barrel.radius = 0.4
	barrel.height = 1.1
	barrel.use_collision = true
	barrel.material = rusty
	add_child(barrel)
	var coals := CSGCylinder3D.new()
	coals.position = Vector3(-2.2, 1.06, 24.5)
	coals.radius = 0.32
	coals.height = 0.08
	var coal_mat := StandardMaterial3D.new()
	coal_mat.albedo_color = Color(1.0, 0.35, 0.05)
	coal_mat.emission_enabled = true
	coal_mat.emission = Color(1.0, 0.3, 0.05)
	coal_mat.emission_energy_multiplier = 2.0
	coals.material = coal_mat
	add_child(coals)
	var fire := OmniLight3D.new()
	fire.position = Vector3(-2.2, 1.3, 24.5)
	fire.light_color = Color(1.0, 0.45, 0.1)
	fire.omni_range = 4.5
	fire.light_energy = 1.6
	add_child(fire)

	# Потёртая лавочка у стены
	_add_box(Vector3(2.8, 0.45, 25.0), Vector3(1.8, 0.08, 0.45), wood, true)
	_add_box(Vector3(2.1, 0.22, 25.0), Vector3(0.08, 0.45, 0.4), wood, true)
	_add_box(Vector3(3.5, 0.22, 25.0), Vector3(0.08, 0.45, 0.4), wood, true)
	_add_box(Vector3(2.8, 0.72, 25.22), Vector3(1.8, 0.45, 0.07), wood, true)

	# Жестяная урна-пепельница у двери
	var urn := CSGCylinder3D.new()
	urn.position = Vector3(4.5, 0.4, 21.2)
	urn.radius = 0.18
	urn.height = 0.8
	urn.use_collision = true
	urn.material = dark_metal
	add_child(urn)

	# Стопка старых покрышек в дальнем углу
	for i in 3:
		var tire := CSGTorus3D.new()
		tire.position = Vector3(-4.5, 0.12 + i * 0.22, 26.8)
		tire.inner_radius = 0.22
		tire.outer_radius = 0.42
		tire.use_collision = i == 0
		tire.material = dark_metal
		add_child(tire)
func _build_boss_office() -> void:
	# Отделка кабинета босса 90-х (X от -12.0 до -6.0, Z от 11.0 до 20.0)
	var oak_panel := _make_mat(Color(0.22, 0.11, 0.06), 0.55, 2.0)
	var wallpaper := _make_mat(Color(0.32, 0.12, 0.12), 0.85, 2.5)
	var parquet := _make_mat(Color(0.28, 0.16, 0.09), 0.45, 1.5)
	var ceiling := _make_mat(Color(0.88, 0.85, 0.78), 0.8, 1.0)
	var leather := _make_mat(Color(0.06, 0.06, 0.07), 0.3, 1.0)
	var gold := _make_mat(Color(0.85, 0.68, 0.18), 0.25, 0.0)
	var safe_metal := _make_mat(Color(0.18, 0.2, 0.22), 0.5, 1.5)

	# Паркет, светлый потолок и большой бордовый ковёр по центру кабинета
	_add_box(Vector3(-9.0, 0.005, 15.5), Vector3(5.6, 0.01, 8.6), parquet, false)
	_add_box(Vector3(-9.0, 4.48, 15.5), Vector3(5.6, 0.04, 8.6), ceiling, false)
	var rug := _make_mat(Color(0.52, 0.08, 0.1), 0.9, 3.0)
	if ResourceLoader.exists("res://assets/textures/carpet_90s.png"):
		rug.albedo_color = Color.WHITE
		rug.albedo_texture = load("res://assets/textures/carpet_90s.png")
	_add_box(Vector3(-9.0, 0.015, 15.5), Vector3(3.8, 0.01, 5.4), rug, false)

	# Дубовые стеновые панели (снизу) и тёмно-вишнёвые обои (сверху) по периметру кабинета
	_add_box(Vector3(-11.78, 1.0, 15.5), Vector3(0.04, 2.0, 8.6), oak_panel, false)
	_add_box(Vector3(-11.78, 3.2, 15.5), Vector3(0.04, 2.4, 8.6), wallpaper, false)
	_add_box(Vector3(-9.0, 1.0, 19.78), Vector3(5.6, 2.0, 0.04), oak_panel, false)
	_add_box(Vector3(-9.0, 3.2, 19.78), Vector3(5.6, 2.4, 0.04), wallpaper, false)
	_add_box(Vector3(-9.0, 1.0, 11.18), Vector3(5.6, 2.0, 0.04), oak_panel, false)
	_add_box(Vector3(-9.0, 3.2, 11.18), Vector3(5.6, 2.4, 0.04), wallpaper, false)
	
	# Обшивка 4-й стены (со стороны двери, X = -6.17): проём ровно с Z = 14.9 до Z = 16.1
	_add_box(Vector3(-6.17, 1.0, 13.0), Vector3(0.04, 2.0, 3.8), oak_panel, false)
	_add_box(Vector3(-6.17, 3.2, 13.0), Vector3(0.04, 2.4, 3.8), wallpaper, false)
	_add_box(Vector3(-6.17, 1.0, 17.95), Vector3(0.04, 2.0, 3.7), oak_panel, false)
	_add_box(Vector3(-6.17, 3.2, 17.95), Vector3(0.04, 2.4, 3.7), wallpaper, false)
	_add_box(Vector3(-6.17, 3.375, 15.5), Vector3(0.04, 2.25, 1.2), wallpaper, false)



	# Массивный двухтумбовый дубовый стол руководителя (X = -9.6, Z = 16.2)
	_add_box(Vector3(-9.6, 0.86, 16.2), Vector3(1.3, 0.08, 2.5), oak_panel, true)
	_add_box(Vector3(-9.6, 0.42, 15.25), Vector3(1.15, 0.82, 0.55), oak_panel, true)
	_add_box(Vector3(-9.6, 0.42, 17.15), Vector3(1.15, 0.82, 0.55), oak_panel, true)
	_add_box(Vector3(-9.02, 0.52, 16.2), Vector3(0.06, 0.65, 1.4), oak_panel, true)

	# Кожаное кресло босса с высокой спинкой и подлокотниками
	_add_box(Vector3(-10.65, 0.25, 16.2), Vector3(0.14, 0.45, 0.14), safe_metal, true)
	_add_box(Vector3(-10.65, 0.5, 16.2), Vector3(0.68, 0.14, 0.72), leather, true)
	_add_box(Vector3(-10.95, 1.02, 16.2), Vector3(0.14, 0.95, 0.68), leather, true)
	_add_box(Vector3(-10.65, 0.72, 15.86), Vector3(0.55, 0.08, 0.08), leather, false)
	_add_box(Vector3(-10.65, 0.72, 16.54), Vector3(0.55, 0.08, 0.08), leather, false)

	# Кожаный диван для гостей/братков у правой перегородки (Z = 11.8)
	_add_box(Vector3(-8.6, 0.28, 11.8), Vector3(2.2, 0.45, 0.85), leather, true)
	_add_box(Vector3(-8.6, 0.72, 11.45), Vector3(2.2, 0.55, 0.18), leather, true)

	# Два шкафа с папками у задней стены (Z = 19.35) и тяжёлый сейф в углу
	for sx in [-10.8, -9.4]:
		_add_box(Vector3(sx, 1.15, 19.35), Vector3(1.2, 2.3, 0.65), oak_panel, true)
		for py in [0.6, 1.15, 1.7]:
			_add_box(Vector3(sx - 0.2, py + 0.15, 19.25), Vector3(0.5, 0.28, 0.35), _make_mat(Color(0.15, 0.35, 0.55), 0.7, 0.0), false)
			_add_box(Vector3(sx + 0.25, py + 0.15, 19.25), Vector3(0.35, 0.28, 0.35), _make_mat(Color(0.65, 0.2, 0.15), 0.7, 0.0), false)

	# Металлический сейф в углу (X = -7.6, Z = 19.25)
	_add_box(Vector3(-7.6, 0.65, 19.25), Vector3(0.85, 1.3, 0.75), safe_metal, true)
	_add_box(Vector3(-7.6, 0.75, 18.86), Vector3(0.16, 0.16, 0.04), gold, false)

	# Атрибутика 90-х на столе: красный телефон, зелёная лампа, пепельница, пачка денег, графин
	_add_box(Vector3(-9.8, 0.98, 16.9), Vector3(0.28, 0.16, 0.26), _make_mat(Color(0.8, 0.08, 0.08), 0.3, 0.0), false)
	_add_box(Vector3(-9.9, 1.15, 15.4), Vector3(0.06, 0.48, 0.06), gold, false)
	_add_box(Vector3(-9.9, 1.4, 15.4), Vector3(0.32, 0.16, 0.24), _make_mat(Color(0.1, 0.5, 0.2), 0.3, 0.0), false)
	_add_box(Vector3(-9.3, 0.93, 15.8), Vector3(0.22, 0.06, 0.12), _make_mat(Color(0.2, 0.55, 0.25), 0.7, 0.0), false)
	_add_box(Vector3(-9.25, 1.02, 16.4), Vector3(0.14, 0.24, 0.14), _make_mat(Color(0.85, 0.92, 0.98), 0.1, 0.0), false)

func _create_door_rotated(group_name: String, hinge_pos: Vector3, rot_y: float) -> void:
	var holder := Node3D.new()
	holder.position = hinge_pos
	holder.rotation.y = rot_y
	add_child(holder)
	var door := AnimatableBody3D.new()
	door.add_to_group(group_name)
	var script_res: GDScript = load("res://scripts/club_door.gd")
	if script_res:
		door.set_script(script_res)
	holder.add_child(door)

func _create_stall(pos: Vector3) -> void:
	var stall := StaticBody3D.new()
	stall.position = pos
	var script_res: GDScript = load("res://scripts/toilet_stall.gd")
	if script_res:
		stall.set_script(script_res)
	add_child(stall)


# Стена с дверным проёмом 1.2м: axis "x" — вдоль X на Z=fixed, "z" — вдоль Z на X=fixed
func _wall_with_opening(axis: String, fixed: float, a: float, b: float, opening_c: float, mat: Material) -> void:
	var w1: float = (opening_c - 0.6) - a
	var w2: float = b - (opening_c + 0.6)
	if axis == "x":
		if w1 > 0.01:
			_add_box(Vector3(a + w1 * 0.5, 2.25, fixed), Vector3(w1, 4.5, 0.3), mat, true)
		if w2 > 0.01:
			_add_box(Vector3(b - w2 * 0.5, 2.25, fixed), Vector3(w2, 4.5, 0.3), mat, true)
		_add_box(Vector3(opening_c, 3.375, fixed), Vector3(1.2, 2.25, 0.3), mat, true)
	else:
		if w1 > 0.01:
			_add_box(Vector3(fixed, 2.25, a + w1 * 0.5), Vector3(0.3, 4.5, w1), mat, true)
		if w2 > 0.01:
			_add_box(Vector3(fixed, 2.25, b - w2 * 0.5), Vector3(0.3, 4.5, w2), mat, true)
		_add_box(Vector3(fixed, 3.375, opening_c), Vector3(0.3, 2.25, 1.2), mat, true)

func _add_sign(text: String, pos: Vector3) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.position = pos
	lbl.rotation.y = deg_to_rad(-90)
	lbl.font_size = 64
	lbl.pixel_size = 0.01
	add_child(lbl)

func _setup_lights() -> void:
	var street_light := OmniLight3D.new()
	street_light.position = Vector3(0, 3.4, -7.5)
	street_light.light_color = Color(1.0, 0.82, 0.55)
	street_light.omni_range = 14.0
	street_light.light_energy = 2.2
	add_child(street_light)

	var hall_light := OmniLight3D.new()
	hall_light.position = Vector3(0, 3.2, -1.0)
	hall_light.light_color = Color(1.0, 0.75, 0.45)
	hall_light.omni_range = 9.0
	hall_light.light_energy = 1.8
	add_child(hall_light)

	_red_light = OmniLight3D.new()
	_red_light.position = Vector3(-3.0, 3.8, 10.5)
	_red_light.light_color = Color(1.0, 0.12, 0.25)
	_red_light.omni_range = 16.0
	_red_light.light_energy = 3.5
	add_child(_red_light)

	_blue_light = OmniLight3D.new()
	_blue_light.position = Vector3(3.0, 3.8, 10.5)
	_blue_light.light_color = Color(0.15, 0.45, 1.0)
	_blue_light.omni_range = 16.0
	_blue_light.light_energy = 3.5
	_blue_light.visible = false
	add_child(_blue_light)
	
	for pos_l in [Vector3(9.0, 3.5, 4.2), Vector3(9.0, 3.5, 8.7), Vector3(9.0, 3.5, 15.5)]:
		var l := OmniLight3D.new()
		l.position = pos_l
		l.light_color = Color(1.0, 0.92, 0.82)
		l.omni_range = 9.0
		l.light_energy = 2.2
		add_child(l)

	# Свет в кабинете босса (в подсобке — своя тусклая лампа дневного света)
	for pos_l in [Vector3(-9.0, 3.6, 15.5)]:
		var l := OmniLight3D.new()
		l.position = pos_l
		l.light_color = Color(1.0, 0.92, 0.82)
		l.omni_range = 10.0
		l.light_energy = 2.2
		add_child(l)

func _build_textures() -> void:
	_add_textured_plane(Vector3(0, 3.45, -4.22), Vector3(0, 180, 0), Vector2(3.6, 1.1), "res://assets/textures/sign_uboyny.png", true)
	_add_textured_plane(Vector3(3.02, 2.0, -1.0), Vector3(0, -90, 0), Vector2(1.1, 0.85), "res://assets/textures/sign_rules.png")
	_add_textured_plane(Vector3(-1.85, 2.0, 1.82), Vector3(0, 180, 0), Vector2(1.1, 1.5), "res://assets/textures/poster_disco.png")

func _add_textured_plane(pos: Vector3, rot_deg: Vector3, sz: Vector2, tex_path: String, unshaded: bool = false) -> void:
	if not ResourceLoader.exists(tex_path):
		return
	var quad := MeshInstance3D.new()
	quad.position = pos
	quad.rotation_degrees = rot_deg
	var mesh := QuadMesh.new()
	mesh.size = sz
	quad.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(tex_path)
	mat.roughness = 0.7
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if unshaded else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	quad.material_override = mat
	add_child(quad)

func _add_box(pos: Vector3, sz: Vector3, mat: Material, with_col: bool) -> void:
	var box := CSGBox3D.new()
	box.position = pos
	box.size = sz
	box.material = mat
	box.use_collision = with_col
	add_child(box)
	
func _make_glow_mat(col: Color, energy: float = 2.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = energy
	return mat
	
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


func _update_mirrors() -> void:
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
