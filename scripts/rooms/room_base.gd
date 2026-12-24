extends Node3D

# Мировая проекция сохраняет масштаб и непрерывность рисунка на соседних стенах.
func _finish(pattern: String, meters: float, roughness: float, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/textures/%s.png" % pattern) as Texture2D
	mat.albedo_color = tint
	mat.roughness = roughness
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE / meters
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat


func _make_mat(col: Color, rough: float = 0.75, bump: float = 2.5) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	if bump > 0.0:
		var noise: FastNoiseLite = FastNoiseLite.new()
		noise.frequency = 0.08
		var tex: NoiseTexture2D = NoiseTexture2D.new()
		tex.width = 256
		tex.height = 256
		tex.as_normal_map = true
		tex.bump_strength = bump
		tex.noise = noise
		mat.normal_enabled = true
		mat.normal_texture = tex
	return mat

func _create_door(group_name: String, hinge_pos: Vector3) -> void:
	var door: AnimatableBody3D = AnimatableBody3D.new()
	door.position = hinge_pos
	door.add_to_group(group_name)
	var script_res: GDScript = load("res://scripts/club_door.gd")
	if script_res:
		door.set_script(script_res)
	add_child(door)

func _create_door_rotated(group_name: String, hinge_pos: Vector3, rot_y: float) -> void:
	var holder: Node3D = Node3D.new()
	holder.position = hinge_pos
	holder.rotation.y = rot_y
	add_child(holder)
	var door: AnimatableBody3D = AnimatableBody3D.new()
	door.add_to_group(group_name)
	var script_res: GDScript = load("res://scripts/club_door.gd")
	if script_res:
		door.set_script(script_res)
	holder.add_child(door)

func _create_stall(pos: Vector3) -> void:
	var stall: StaticBody3D = StaticBody3D.new()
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
	var lbl: Label3D = Label3D.new()
	lbl.text = text
	lbl.position = pos
	lbl.rotation.y = deg_to_rad(-90)
	lbl.font_size = 64
	lbl.pixel_size = 0.01
	add_child(lbl)

func _add_box(pos: Vector3, sz: Vector3, mat: Material, with_col: bool, station: String = "") -> void:
	var box: CSGBox3D = CSGBox3D.new()
	box.position = pos
	box.size = sz
	box.material = mat
	box.use_collision = with_col
	if not station.is_empty():
		box.add_to_group(station)
	add_child(box)
	
func _make_glow_mat(col: Color, energy: float = 2.0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = energy
	return mat
