extends "res://scripts/rooms/room_base.gd"

var dance_mat: StandardMaterial3D
var _disco_ball: MeshInstance3D


func _ready() -> void:
	add_to_group("night_lights")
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

	# Латунная отделка и лампы вокруг афиши дискотеки.
	var trim: StandardMaterial3D = _make_mat(Color("a87d46"),0.42,0.0)
	var bulbs: StandardMaterial3D = _make_glow_mat(Color("ffbc62"),1.35)
	var velvet: StandardMaterial3D = _finish("cabaret",1.35,0.84)
	_add_box(Vector3(0,2.95,19.76),Vector3(5.5,1.72,0.08),velvet,false)
	for y: float in [2.15,3.75]:
		_add_box(Vector3(0,y,19.69),Vector3(5.5,0.075,0.06),trim,false)
		for i: int in 19:
			_add_box(Vector3(-2.52+i*0.28,y,19.64),Vector3.ONE*0.052,bulbs,false)
	var marquee: Label3D = Label3D.new()
	marquee.text = "Д И С К О   •   95\nУ Б О Й Н Ы Й"
	marquee.position = Vector3(0,2.97,19.63)
	marquee.rotation.y = PI
	marquee.font_size = 90
	marquee.pixel_size = 0.0048
	marquee.modulate = Color("ffcf83")
	add_child(marquee)
	for z: float in [4.3,9.0,12.8,18.1]:
		_add_box(Vector3(-5.78,2.3,z),Vector3(0.12,1.55,1.1),trim,false)
		var poster: StandardMaterial3D = StandardMaterial3D.new()
		poster.albedo_texture = preload("res://assets/textures/poster_disco.png")
		var face: MeshInstance3D = MeshInstance3D.new()
		var page: QuadMesh = QuadMesh.new()
		page.size = Vector2(1.02,1.47)
		face.mesh = page
		face.rotation.y = PI/2
		face.position = Vector3(-5.71,2.3,z)
		face.material_override = poster
		add_child(face)
		_add_box(Vector3(-5.66,3.23,z),Vector3(0.22,0.09,0.68),bulbs,false)

	dance_mat = _finish("disco", 3.8, 0.25)
	dance_mat.emission_enabled = true
	dance_mat.emission = Color.WHITE
	dance_mat.emission_texture = dance_mat.albedo_texture
	dance_mat.emission_energy_multiplier = 0.43
	_add_box(Vector3(0, 0.01, 10.5), Vector3(8.6, 0.02, 7.6), dance_mat, false)
	_add_box(Vector3(0, 0.015, 6.7), Vector3(8.7, 0.02, 0.08), trim, false)
	_add_box(Vector3(0, 0.015, 14.3), Vector3(8.7, 0.02, 0.08), trim, false)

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
	var facets: ShaderMaterial = ShaderMaterial.new()
	facets.shader = preload("res://scripts/rooms/facets.gdshader")
	_disco_ball.material_override = facets
	add_child(_disco_ball)
	_beams()

	# Пульт диджея в глубине зала + 4 советские колонки «Радиотехника S-90»
	var dj_mat: StandardMaterial3D = _make_mat(Color(0.1, 0.1, 0.13), 0.45, 1.0)
	_add_box(Vector3(0, 0.6, 18.2), Vector3(3.2, 1.2, 1.0), dj_mat, true)
	_add_box(Vector3(0, 1.22, 18.2), Vector3(3.1, 0.04, 0.9), trim, false)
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
		_disco_ball.rotate_y(delta * 0.26)

func _beams() -> void:
	var colors: Array[Color] = [Color("69beff"), Color("ffb558"), Color("e680ff"), Color("71f5d4")]
	for i: int in 60:
		var angle: float = i * 2.39996
		var radius: float = 1.2 + 4.1 * float((i*17)%60)/60.0
		var end: Vector3 = Vector3(cos(angle)*radius,-3.568,sin(angle)*radius)
		var tint: Color = colors[i%colors.size()]
		var disc: PlaneMesh = PlaneMesh.new()
		disc.size = Vector2(0.42,0.62) if i < 12 else Vector2(0.15,0.23)
		var dot: MeshInstance3D = _light_mesh(disc,tint,true)
		dot.position = end
		dot.rotation.y = PI/2.0-angle
		if i < 12:
			var cone: CylinderMesh = CylinderMesh.new()
			cone.top_radius = 0.035
			cone.bottom_radius = 0.17
			cone.height = end.length()
			cone.radial_segments = 12
			cone.rings = 1
			cone.cap_bottom = false
			cone.cap_top = false
			var beam: MeshInstance3D = _light_mesh(cone,tint,false)
			beam.position = end*0.5
			beam.quaternion = Quaternion(Vector3.DOWN,end.normalized())

func _light_mesh(shape: Mesh, tint: Color, spot: bool) -> MeshInstance3D:
	var light: MeshInstance3D = MeshInstance3D.new()
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = preload("res://scripts/rooms/shaft.gdshader")
	mat.set_shader_parameter("tint",tint)
	mat.set_shader_parameter("spot",spot)
	light.mesh = shape
	light.material_override = mat
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_disco_ball.add_child(light)
	return light

func set_night(enabled: bool) -> void:
	set_process(enabled)
	dance_mat.emission_enabled = enabled
	for light: Node3D in _disco_ball.get_children():
		light.visible = enabled
