extends "res://scripts/rooms/room_base.gd"

var _disco_ball: MeshInstance3D


func _ready() -> void:
	# Стильные стены клуба 90-х: тёмный бордово-кирпичный тон + тёмный глянцевый пол
	var wall_mat: StandardMaterial3D = _finish("kiln", 2.08, 0.75, Color(0.73, 0.42, 0.78))
	var acoustic_mat: StandardMaterial3D = _make_mat(Color(0.08, 0.08, 0.11), 0.9, 3.0)
	var floor_mat: StandardMaterial3D = _finish("terrazzo", 2.4, 0.35)
	var iron: StandardMaterial3D = _make_mat(Color(0.14, 0.14, 0.16), 0.5, 1.0)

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
	for seg: Array in [[2.7, 1.4], [6.375, 3.55], [10.175, 1.65]]:
		_add_box(Vector3(6.0, 2.25, seg[0]), Vector3(0.3, 4.5, seg[1]), wall_mat, true)
	for c: float in [4.0, 8.75]:
		_add_box(Vector3(6.0, 3.375, c), Vector3(0.3, 2.25, 1.2), wall_mat, true)

	# Неоновые полосы 90-х на стенах зала
	var neon_pink: StandardMaterial3D = _make_glow_mat(Color(1.0, 0.15, 0.55), 2.5)
	var neon_cyan: StandardMaterial3D = _make_glow_mat(Color(0.1, 0.85, 1.0), 2.5)
	_add_box(Vector3(0, 3.4, 19.76), Vector3(11.0, 0.08, 0.05), neon_pink, false)
	_add_box(Vector3(-5.82, 3.4, 11.0), Vector3(0.05, 0.08, 16.0), neon_cyan, false)
	_add_box(Vector3(5.82, 3.85, 6.5), Vector3(0.05, 0.08, 8.0), neon_pink, false)

	# Светящийся танцпол с неоновой окантовкой
	var dance_mat: StandardMaterial3D = _finish("disco", 3.8, 0.25)
	dance_mat.emission_enabled = true
	dance_mat.emission = Color.WHITE
	dance_mat.emission_texture = dance_mat.albedo_texture
	dance_mat.emission_energy_multiplier = 0.85
	_add_box(Vector3(0, 0.01, 10.5), Vector3(8.6, 0.02, 7.6), dance_mat, false)
	_add_box(Vector3(0, 0.015, 6.7), Vector3(8.7, 0.02, 0.08), neon_pink, false)
	_add_box(Vector3(0, 0.015, 14.3), Vector3(8.7, 0.02, 0.08), neon_cyan, false)

	# Зеркальный диско-шар под потолком над танцполом
	_add_box(Vector3(0, 4.15, 10.5), Vector3(0.04, 0.7, 0.04), iron, false)
	_disco_ball = MeshInstance3D.new()
	var ball_mesh: SphereMesh = SphereMesh.new()
	ball_mesh.radius = 0.52
	ball_mesh.height = 1.04
	ball_mesh.radial_segments = 16
	ball_mesh.rings = 10
	_disco_ball.mesh = ball_mesh
	_disco_ball.position = Vector3(0, 3.6, 10.5)
	var mirror_ball: StandardMaterial3D = StandardMaterial3D.new()
	mirror_ball.albedo_color = Color(0.9, 0.92, 0.96)
	mirror_ball.metallic = 0.95
	mirror_ball.roughness = 0.08
	mirror_ball.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	_disco_ball.material_override = mirror_ball
	add_child(_disco_ball)

	# Пульт диджея в глубине зала + 4 советские колонки «Радиотехника S-90»
	var dj_mat: StandardMaterial3D = _make_mat(Color(0.1, 0.1, 0.13), 0.45, 1.0)
	_add_box(Vector3(0, 0.6, 18.2), Vector3(3.2, 1.2, 1.0), dj_mat, true)
	_add_box(Vector3(0, 1.22, 18.2), Vector3(3.1, 0.04, 0.9), neon_cyan, false)
	# Живой диджей за пультом: фигура, музыка и голосовые заказы — в dj_booth.gd
	var dj: StaticBody3D = StaticBody3D.new()
	dj.name = "DjBooth"
	dj.position = Vector3(0, 0, 18.2)
	var dj_script: GDScript = load("res://scripts/dj_booth.gd")
	if dj_script:
		dj.set_script(dj_script)
	add_child(dj)

	var speaker_box: StandardMaterial3D = _make_mat(Color(0.18, 0.11, 0.08), 0.6, 1.5)
	var woofer_mat: StandardMaterial3D = _make_mat(Color(0.05, 0.05, 0.06), 0.4, 0.0)
	var silver_ring: StandardMaterial3D = _make_mat(Color(0.75, 0.77, 0.8), 0.2, 0.0)
	silver_ring.metallic = 0.85
	for sx: float in [-2.6, -2.05, 2.05, 2.6]:
		_add_box(Vector3(sx, 0.85, 18.3), Vector3(0.48, 1.7, 0.45), speaker_box, true)
		_add_box(Vector3(sx, 0.52, 18.06), Vector3(0.32, 0.32, 0.04), silver_ring, false)
		_add_box(Vector3(sx, 0.52, 18.04), Vector3(0.24, 0.24, 0.04), woofer_mat, false)
		_add_box(Vector3(sx, 1.15, 18.06), Vector3(0.18, 0.18, 0.04), silver_ring, false)
		_add_box(Vector3(sx, 1.45, 18.06), Vector3(0.12, 0.12, 0.04), woofer_mat, false)

func _process(delta: float) -> void:
	if _disco_ball:
		_disco_ball.rotate_y(delta * 0.9)
