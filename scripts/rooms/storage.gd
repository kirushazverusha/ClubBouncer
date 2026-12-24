extends "res://scripts/rooms/room_base.gd"


func _ready() -> void:
	var oil_paint: StandardMaterial3D = _make_mat(Color(0.14, 0.34, 0.30), 0.45, 1.5)
	var whitewash: StandardMaterial3D = _make_mat(Color(0.76, 0.72, 0.64), 0.9, 2.0)
	var lino: StandardMaterial3D = _make_mat(Color(0.35, 0.33, 0.24), 0.5, 1.0)
	var metal_gray: StandardMaterial3D = _make_mat(Color(0.45, 0.47, 0.5), 0.4, 1.0)
	metal_gray.metallic = 0.6
	var wood_dark: StandardMaterial3D = _finish("walnut", 1.6, 0.6)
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
	_add_box(Vector3(-9.35, 1.02, 6.5), Vector3(0.45, 0.42, 0.42), beige, true,"terminal")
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
	_add_box(Vector3(-9.5, 0.25, 2.6), Vector3(1.9, 0.3, 0.75), derm, true,"sofa")
	_add_box(Vector3(-9.5, 0.62, 2.3), Vector3(1.9, 0.5, 0.16), derm, true,"sofa")
	_add_box(Vector3(-10.4, 0.42, 2.6), Vector3(0.16, 0.45, 0.75), derm, true,"sofa")
	_add_box(Vector3(-8.6, 0.42, 2.6), Vector3(0.16, 0.45, 0.75), derm, true,"sofa")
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
