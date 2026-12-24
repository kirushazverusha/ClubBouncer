extends "res://scripts/rooms/room_base.gd"


func _ready() -> void:
	# Отделка кабинета босса 90-х (X от -12.0 до -6.0, Z от 11.0 до 20.0)
	var oak_panel: StandardMaterial3D = _finish("walnut", 2.4, 0.55)
	var wallpaper: StandardMaterial3D = _finish("cabaret", 1.6, 0.85)
	var parquet: StandardMaterial3D = _finish("parquet", 1.6, 0.45)
	var ceiling: StandardMaterial3D = _make_mat(Color(0.88, 0.85, 0.78), 0.8, 1.0)
	var leather: StandardMaterial3D = _make_mat(Color(0.06, 0.06, 0.07), 0.3, 1.0)
	var gold: StandardMaterial3D = _make_mat(Color(0.85, 0.68, 0.18), 0.25, 0.0)
	var safe_metal: StandardMaterial3D = _make_mat(Color(0.18, 0.2, 0.22), 0.5, 1.5)

	# Паркет, светлый потолок и большой бордовый ковёр по центру кабинета
	_add_box(Vector3(-9.0, 0.005, 15.5), Vector3(5.6, 0.01, 8.6), parquet, false)
	_add_box(Vector3(-9.0, 4.48, 15.5), Vector3(5.6, 0.04, 8.6), ceiling, false)
	var rug: StandardMaterial3D = _make_mat(Color(0.52, 0.08, 0.1), 0.9, 3.0)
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
	for sx: float in [-10.8, -9.4]:
		_add_box(Vector3(sx, 1.15, 19.35), Vector3(1.2, 2.3, 0.65), oak_panel, true)
		for py: float in [0.6, 1.15, 1.7]:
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
