extends Node3D

var _light_timer: float = 0.0
var _red_light: OmniLight3D
var _blue_light: OmniLight3D

const ROOMS: Array[GDScript] = [
	preload("res://scripts/rooms/street.gd"),
	preload("res://scripts/rooms/vestibule.gd"),
	preload("res://scripts/rooms/hall.gd"),
	preload("res://scripts/rooms/wings.gd"),
	preload("res://scripts/rooms/office.gd"),
	preload("res://scripts/rooms/storage.gd"),
	preload("res://scripts/rooms/restrooms.gd"),
	preload("res://scripts/rooms/yard.gd"),
]

func _ready() -> void:
	add_to_group("night_lights")
	_setup_world_env()
	for builder: GDScript in ROOMS:
		var room: Node3D = builder.new()
		room.name = builder.resource_path.get_file().get_basename().to_pascal_case()
		add_child(room)
	_build_textures()
	_setup_lights()

func _process(delta: float) -> void:
	_light_timer += delta
	if _light_timer >= 0.55:
		_light_timer = 0.0
		if _red_light and _blue_light:
			_red_light.visible = not _red_light.visible
			_blue_light.visible = not _blue_light.visible

func _setup_world_env() -> void:
	var we: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	var sky: Sky = Sky.new()
	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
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

func _setup_lights() -> void:
	var street_light: OmniLight3D = OmniLight3D.new()
	street_light.position = Vector3(0, 3.4, -7.5)
	street_light.light_color = Color(1.0, 0.82, 0.55)
	street_light.omni_range = 14.0
	street_light.light_energy = 2.2
	add_child(street_light)

	var hall_light: OmniLight3D = OmniLight3D.new()
	hall_light.position = Vector3(0, 3.2, -1.0)
	hall_light.light_color = Color(1.0, 0.75, 0.45)
	hall_light.omni_range = 9.0
	hall_light.light_energy = 1.8
	add_child(hall_light)

	_red_light = OmniLight3D.new()
	_red_light.position = Vector3(-3.0, 3.8, 10.5)
	_red_light.light_color = Color(1.0, 0.12, 0.25)
	_red_light.omni_range = 9.5
	_red_light.light_energy = 1.85
	add_child(_red_light)

	_blue_light = OmniLight3D.new()
	_blue_light.position = Vector3(3.0, 3.8, 10.5)
	_blue_light.light_color = Color(0.15, 0.45, 1.0)
	_blue_light.omni_range = 9.5
	_blue_light.light_energy = 1.85
	_blue_light.visible = false
	add_child(_blue_light)
	
	for pos_l: Vector3 in [Vector3(9.0, 3.5, 4.2), Vector3(9.0, 3.5, 8.7), Vector3(9.0, 3.5, 15.5)]:
		var l: OmniLight3D = OmniLight3D.new()
		l.position = pos_l
		l.light_color = Color(1.0, 0.92, 0.82)
		l.omni_range = 9.0
		l.light_energy = 1.65 if pos_l.z > 11 else 0.78
		if pos_l.z < 11:
			l.light_color = Color("d9d49e")
			l.omni_range = 5.6
		add_child(l)

	# Свет в кабинете босса (в подсобке — своя тусклая лампа дневного света)
	for pos_l: Vector3 in [Vector3(-9.0, 3.6, 15.5)]:
		var l: OmniLight3D = OmniLight3D.new()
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
	var quad: MeshInstance3D = MeshInstance3D.new()
	quad.position = pos
	quad.rotation_degrees = rot_deg
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = sz
	quad.mesh = mesh
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = load(tex_path)
	mat.roughness = 0.7
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if unshaded else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	quad.material_override = mat
	add_child(quad)

func set_night(enabled: bool) -> void:
	set_process(enabled)
	_red_light.visible = enabled
	_blue_light.visible = false
