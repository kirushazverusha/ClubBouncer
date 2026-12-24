extends "res://scripts/rooms/room_base.gd"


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
func _ready() -> void:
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
