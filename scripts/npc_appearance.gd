class_name NpcAppearance
extends RefCounted

const BASE_HUMAN: PackedScene = preload("res://assets/models/base_human.glb")

static var _cloth_normal: NoiseTexture2D = null

static func apply_random_look(npc: Node3D, archetype: int, female: bool, look: int = 0) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = look if look != 0 else randi()
	var old_mesh: MeshInstance3D = npc.get_node_or_null("MeshInstance3D")
	if old_mesh:
		old_mesh.visible = false

	var human: Node3D = BASE_HUMAN.instantiate()
	human.name = "VisualModel"
	human.position.y = -0.9
	npc.add_child(human)

	# Кисти и ботинки — дети рук и ног, чтобы процедурная анимация двигала их вместе с конечностями
	_reparent_limb(human, "Hand_L", "Arm_L", Vector3(-0.02, -0.27, 0.0))
	_reparent_limb(human, "Hand_R", "Arm_R", Vector3(0.02, -0.27, 0.0))
	_reparent_limb(human, "Shoe_L", "Leg_L", Vector3(0.0, -0.4, 0.04))
	_reparent_limb(human, "Shoe_R", "Leg_R", Vector3(0.0, -0.4, 0.04))

	# Объёмные глаза glb прячем: лицо рисуем плоскими плашками вровень с гранью
	for en: String in ["Eye_L", "Eye_R"]:
		var eye: MeshInstance3D = human.find_child(en, true, false) as MeshInstance3D
		if eye != null:
			eye.visible = false

	var skin_tones: Array = [Color(0.92, 0.75, 0.62), Color(0.86, 0.66, 0.52), Color(0.78, 0.58, 0.44)]
	var skin: Color = skin_tones[rng.randi_range(0,skin_tones.size()-1)]
	_paint_parts(human, ["Head", "Neck", "Ear_L", "Ear_R", "Nose", "Hand_L", "Hand_R"], skin, false)
	_build_face(human, female)

	var top_mat: StandardMaterial3D
	var pants_mat: StandardMaterial3D
	if female:
		var fem_tops: Array = [Color(0.8, 0.3, 0.45), Color(0.55, 0.35, 0.65), Color(0.2, 0.55, 0.5), Color(0.85, 0.7, 0.2), Color(0.85, 0.85, 0.88)]
		top_mat = _paint_parts(human, ["Torso", "Shoulders", "Arm_L", "Arm_R"], fem_tops[rng.randi_range(0,fem_tops.size()-1)], true)
		# Юбка вместо штанов, ноги — колготки или голые
		pants_mat = _paint_parts(human, ["Pelvis", "Leg_L", "Leg_R"], Color(0.2, 0.18, 0.17) if rng.randf() < 0.5 else skin, true)
		_paint_parts(human, ["Shoe_L", "Shoe_R"], Color(0.15, 0.1, 0.1), false)
		_add_skirt(human, top_mat)
	else:
		match archetype:
			0: # ГОПНИК (спортивки, олимпийка)
				var track_colors: Array = [Color(0.12, 0.25, 0.6), Color(0.1, 0.1, 0.12), Color(0.45, 0.1, 0.15)]
				top_mat = _paint_parts(human, ["Torso", "Shoulders", "Arm_L", "Arm_R"], track_colors[rng.randi_range(0,track_colors.size()-1)], true)
				pants_mat = _paint_parts(human, ["Pelvis", "Leg_L", "Leg_R"], Color(0.08, 0.08, 0.1), true)
				_paint_parts(human, ["Shoe_L", "Shoe_R"], Color(0.92, 0.92, 0.92), false)
			1: # БРАТОК / МАЖОР (малиновый или тёмно-зелёный пиджак)
				var jacket_colors: Array = [Color(0.68, 0.06, 0.24), Color(0.1, 0.32, 0.18), Color(0.12, 0.12, 0.14)]
				top_mat = _paint_parts(human, ["Torso", "Shoulders", "Arm_L", "Arm_R"], jacket_colors[rng.randi_range(0,jacket_colors.size()-1)], true)
				pants_mat = _paint_parts(human, ["Pelvis", "Leg_L", "Leg_R"], Color(0.06, 0.06, 0.08), true)
			2: # ДУШНИЛА / БОТАНИК (вязаный свитер, брюки)
				var sweater_colors: Array = [Color(0.2, 0.48, 0.44), Color(0.65, 0.52, 0.2), Color(0.35, 0.38, 0.45)]
				top_mat = _paint_parts(human, ["Torso", "Shoulders", "Arm_L", "Arm_R"], sweater_colors[rng.randi_range(0,sweater_colors.size()-1)], true)
				pants_mat = _paint_parts(human, ["Pelvis", "Leg_L", "Leg_R"], Color(0.28, 0.26, 0.24), true)
	_add_body_joints(human, top_mat, pants_mat)

	if female:
		_build_hair_long(human,rng)
		if rng.randf() < 0.35:
			_build_glasses(human, rng.randf() < 0.5)
	else:
		match archetype:
			0:
				_build_hair(human,true,rng)
			1:
				_build_hair(human,false,rng)
				if rng.randf() < 0.8:
					_build_glasses(human, true)
			2:
				_build_hair(human,false,rng)
				_build_glasses(human, false)

# Плоские «нарисованные» белки со зрачками и губы одной плашкой вровень с гранью лица
static func _build_face(human: Node3D, female: bool) -> void:
	var white: StandardMaterial3D = StandardMaterial3D.new()
	white.albedo_color = Color(0.95, 0.95, 0.95)
	white.roughness = 0.4
	var pupil_mat: StandardMaterial3D = StandardMaterial3D.new()
	pupil_mat.albedo_color = Color(0.12, 0.09, 0.06)
	for side: float in [-1.0, 1.0]:
		var sclera: MeshInstance3D = MeshInstance3D.new()
		var sb: BoxMesh = BoxMesh.new()
		sb.size = Vector3(0.055, 0.035, 0.004)
		sclera.mesh = sb
		sclera.position = Vector3(0.058 * side, 1.63, 0.158)
		sclera.material_override = white
		human.add_child(sclera)
		var pupil: MeshInstance3D = MeshInstance3D.new()
		var pb: BoxMesh = BoxMesh.new()
		pb.size = Vector3(0.022, 0.022, 0.004)
		pupil.mesh = pb
		pupil.position = Vector3(0.058 * side, 1.63, 0.161)
		pupil.material_override = pupil_mat
		human.add_child(pupil)
	var lip: StandardMaterial3D = StandardMaterial3D.new()
	lip.albedo_color = Color(0.75, 0.3, 0.33) if female else Color(0.55, 0.26, 0.26)
	lip.roughness = 0.5
	var mouth: MeshInstance3D = MeshInstance3D.new()
	mouth.name = "Mouth"
	var mb: BoxMesh = BoxMesh.new()
	mb.size = Vector3(0.075, 0.012, 0.004)
	mouth.mesh = mb
	mouth.position = Vector3(0.0, 1.545, 0.16)
	mouth.material_override = lip
	human.add_child(mouth)

static func _add_skirt(human: Node3D, mat: StandardMaterial3D) -> void:
	var skirt: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.17
	cyl.bottom_radius = 0.28
	cyl.height = 0.4
	skirt.name = "Skirt"
	skirt.mesh = cyl
	skirt.position = Vector3(0.0, 0.78, 0.0)
	skirt.material_override = mat
	human.add_child(skirt)

# Общая процедурная normal-map ткани (мелкое плетение)
static func _cloth_tex() -> NoiseTexture2D:
	if _cloth_normal == null:
		var noise: FastNoiseLite = FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_PERLIN
		noise.frequency = 0.6
		var tex: NoiseTexture2D = NoiseTexture2D.new()
		tex.width = 128
		tex.height = 128
		tex.as_normal_map = true
		tex.bump_strength = 0.8
		tex.noise = noise
		_cloth_normal = tex
	return _cloth_normal

static func _paint_parts(root: Node, part_names: Array, col: Color, cloth: bool) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.7
	if cloth:
		mat.normal_enabled = true
		mat.normal_texture = _cloth_tex()
	for p_name: String in part_names:
		var mesh: MeshInstance3D = root.find_child(p_name, true, false)
		if mesh:
			mesh.material_override = mat
	return mat

# Сферы-стыки на плечах, груди и бёдрах: тело читается слитным, а не набором деталей
static func _add_body_joints(human: Node3D, top_mat: StandardMaterial3D, pants_mat: StandardMaterial3D) -> void:
	for sx: float in [-0.27, 0.27]:
		_add_blob(human, Vector3(sx, 1.28, 0.0), 0.1, top_mat)
	for hx: float in [-0.11, 0.11]:
		_add_blob(human, Vector3(hx, 0.82, 0.0), 0.11, pants_mat)
	var chest: MeshInstance3D = _add_blob(human, Vector3(0.0, 1.24, 0.0), 0.24, top_mat)
	chest.scale = Vector3(1.0, 0.75, 0.72)

static func _add_blob(human: Node3D, pos: Vector3, radius: float, mat: StandardMaterial3D) -> MeshInstance3D:
	var blob: MeshInstance3D = MeshInstance3D.new()
	var s: SphereMesh = SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	blob.mesh = s
	blob.position = pos
	blob.material_override = mat
	human.add_child(blob)
	return blob

static func _reparent_limb(human: Node3D, child_name: String, parent_name: String, local_pos: Vector3) -> void:
	var child: Node3D = human.find_child(child_name, true, false) as Node3D
	var parent: Node3D = human.find_child(parent_name, true, false) as Node3D
	if child == null or parent == null:
		return
	child.get_parent().remove_child(child)
	parent.add_child(child)
	child.position = local_pos
	child.rotation = Vector3.ZERO
	child.scale = Vector3.ONE

# Аккуратные очки: две линзы на уровне глаз + тонкая перемычка
static func _build_glasses(human: Node3D, dark: bool) -> void:
	var frame: StandardMaterial3D = StandardMaterial3D.new()
	frame.albedo_color = Color(0.06, 0.06, 0.07) if dark else Color(0.35, 0.35, 0.4)
	frame.metallic = 0.4 if dark else 0.7
	frame.roughness = 0.3
	var root: Node3D = Node3D.new()
	root.name = "Glasses"
	root.position = Vector3(0, 1.63, 0.17)
	human.add_child(root)
	for side: float in [-1.0, 1.0]:
		var lens: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(0.075, 0.05, 0.012)
		lens.mesh = box
		lens.position = Vector3(0.058 * side, 0.0, 0.0)
		lens.material_override = frame
		root.add_child(lens)
	var bridge: MeshInstance3D = MeshInstance3D.new()
	var bmesh: BoxMesh = BoxMesh.new()
	bmesh.size = Vector3(0.04, 0.008, 0.01)
	bridge.mesh = bmesh
	bridge.position = Vector3(0.0, 0.008, 0.0)
	bridge.material_override = frame
	root.add_child(bridge)

# Объёмная причёска поверх Head; spiky — волоски-ёжик торчком
static func _build_hair(human: Node3D, spiky: bool, rng: RandomNumberGenerator = RandomNumberGenerator.new()) -> void:
	var mat: StandardMaterial3D = _hair_mat(rng)
	var hair: MeshInstance3D = MeshInstance3D.new()
	hair.name = "Hair"
	var s: SphereMesh = SphereMesh.new()
	s.radius = 0.155
	s.height = 0.26
	hair.mesh = s
	hair.position = Vector3(0.0, 1.735, -0.02)
	hair.scale = Vector3(1.0, 0.72, 1.02)
	hair.material_override = mat
	human.add_child(hair)
	if not spiky:
		return
	for i: int in 7:
		var spike: MeshInstance3D = MeshInstance3D.new()
		var cone: CylinderMesh = CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.03
		cone.height = 0.1
		spike.mesh = cone
		var a: float = TAU * float(i) / 7.0
		spike.position = Vector3(cos(a) * 0.085, 1.815, sin(a) * 0.085 - 0.02)
		spike.rotation.x = sin(a) * 0.4
		spike.rotation.z = -cos(a) * 0.4
		spike.material_override = mat
		human.add_child(spike)

# Длинные волосы: шапка, полотно сзади до лопаток и пряди по бокам
static func _build_hair_long(human: Node3D, rng: RandomNumberGenerator) -> void:
	var mat: StandardMaterial3D = _hair_mat(rng)
	var cap: MeshInstance3D = MeshInstance3D.new()
	var s: SphereMesh = SphereMesh.new()
	s.radius = 0.16
	s.height = 0.28
	cap.mesh = s
	cap.position = Vector3(0.0, 1.72, -0.02)
	cap.scale = Vector3(1.05, 0.8, 1.1)
	cap.material_override = mat
	human.add_child(cap)
	var back: MeshInstance3D = MeshInstance3D.new()
	var bb: BoxMesh = BoxMesh.new()
	bb.size = Vector3(0.26, 0.55, 0.09)
	back.mesh = bb
	back.position = Vector3(0.0, 1.42, -0.15)
	back.material_override = mat
	human.add_child(back)
	for side: float in [-1.0, 1.0]:
		var strand: MeshInstance3D = MeshInstance3D.new()
		var sb: BoxMesh = BoxMesh.new()
		sb.size = Vector3(0.06, 0.42, 0.08)
		strand.mesh = sb
		strand.position = Vector3(0.15 * side, 1.5, -0.04)
		strand.material_override = mat
		human.add_child(strand)

static func _hair_mat(rng: RandomNumberGenerator) -> StandardMaterial3D:
	var colors: Array = [Color(0.1, 0.07, 0.05), Color(0.24, 0.16, 0.07), Color(0.04, 0.035, 0.03), Color(0.42, 0.3, 0.14), Color(0.75, 0.6, 0.25)]
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = colors[rng.randi_range(0,colors.size()-1)]
	mat.roughness = 0.95
	return mat
