extends "res://scripts/rooms/room_base.gd"


func _ready() -> void:
	# Двухцветные стены 90-х: побелка сверху, сине-зелёная масляная краска снизу
	var wall_top: StandardMaterial3D = _finish("plaster", 1.8, 0.9)
	var wall_bottom: StandardMaterial3D = _finish("plaster", 1.8, 0.45, Color(0.23, 0.54, 0.49))
	var floor_m: StandardMaterial3D = _finish("foyer", 2.4, 0.55)
	var ceiling_m: StandardMaterial3D = _make_mat(Color(0.82, 0.82, 0.80), 0.8, 1.0)
	var wood: StandardMaterial3D = _finish("walnut", 1.6, 0.6)
	var iron: StandardMaterial3D = _make_mat(Color(0.16, 0.17, 0.19), 0.5, 1.0)

	# Пол чуть выше уличного тротуара (верх на Y = +0.02), чтобы убрать Z-fighting / мерцание при ходьбе
	_add_box(Vector3(0, -0.23, -1.0), Vector3(6.4, 0.5, 6.0), floor_m, true)
	_add_box(Vector3(0, 4.1, -1.0), Vector3(6.4, 0.2, 6.0), ceiling_m, true)
	for gz: float in [-3.0, -1.0, 1.0]:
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

	for wall_z: float in [-3.83, 1.83]:
		for side_x: float in [-1.825, 1.825]:
			_add_box(Vector3(side_x, 0.75, wall_z), Vector3(2.45, 1.5, 0.04), wall_bottom, false)
			_add_box(Vector3(side_x, 1.51, wall_z), Vector3(2.45, 0.06, 0.06), wood, false)

	# Советский ковёр слева
	var carpet: StandardMaterial3D = _make_mat(Color(0.48, 0.08, 0.08), 0.9, 3.5)
	if ResourceLoader.exists("res://assets/textures/carpet_90s.png"):
		carpet.albedo_color = Color.WHITE
		carpet.albedo_texture = load("res://assets/textures/carpet_90s.png")
	_add_box(Vector3(-3.0, 2.25, -1.0), Vector3(0.04, 1.8, 3.4), carpet, false)

	# Жёлтая разметка на 2 человек по центру тамбура (чуть выше пола +0.025)
	var zone_mat: StandardMaterial3D = _make_mat(Color(0.85, 0.65, 0.1), 0.5, 0.0)
	_add_box(Vector3(-0.85, 0.025, -1.0), Vector3(1.1, 0.01, 1.1), zone_mat, false)
	_add_box(Vector3(0.85, 0.025, -1.0), Vector3(1.1, 0.01, 1.1), zone_mat, false)

	# Атрибутика 90-х: стойка досмотра, лампа охранника, магнитофон и урна
	_add_box(Vector3(2.45, 0.52, -1.0), Vector3(0.95, 1.0, 1.9), wood, true)
	_add_box(Vector3(2.2, 1.07, -0.4), Vector3(0.22, 0.08, 0.22), iron, false)
	_add_box(Vector3(2.2, 1.34, -0.4), Vector3(0.04, 0.5, 0.04), iron, false)
	var shade: StandardMaterial3D = _make_mat(Color(0.15, 0.45, 0.2), 0.4, 0.0)
	_add_box(Vector3(2.05, 1.57, -0.4), Vector3(0.28, 0.16, 0.28), shade, false)
	_add_box(Vector3(2.45, 1.16, -1.45), Vector3(0.24, 0.26, 0.55), iron, false)
	_add_box(Vector3(2.45, 0.37, 0.35), Vector3(0.45, 0.7, 0.45), iron, true)
