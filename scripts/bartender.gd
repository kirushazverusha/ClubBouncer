extends StaticBody3D

# Бармен за стойкой: та же human-модель, что у гостей, но в белой рубашке с чёрным жилетом.
var pour: float = 0.0
var arm: Node3D

var _visual: Node3D = null
var _vis_base_y: float = -0.9
var _phase: float = 0.0


func _ready() -> void:
	add_to_group("bartender")
	# Коллайдер, чтобы сквозь бармена не ходили
	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(0.6, 1.8, 0.6)
	col.shape = shape
	add_child(col)

	var human: Node3D = NpcAppearance.BASE_HUMAN.instantiate()
	human.name = "VisualModel"
	human.position.y = -0.9
	human.rotation.y = -PI * 0.5  # лицом к залу (-X)
	add_child(human)
	_visual = human
	arm = human.find_child("Arm_R",true,false) as Node3D

	NpcAppearance._reparent_limb(human, "Hand_L", "Arm_L", Vector3(-0.02, -0.27, 0.0))
	NpcAppearance._reparent_limb(human, "Hand_R", "Arm_R", Vector3(0.02, -0.27, 0.0))
	NpcAppearance._reparent_limb(human, "Shoe_L", "Leg_L", Vector3(0.0, -0.4, 0.04))
	NpcAppearance._reparent_limb(human, "Shoe_R", "Leg_R", Vector3(0.0, -0.4, 0.04))

	# Плоское «нарисованное» лицо как у гостей
	for en: String in ["Eye_L", "Eye_R"]:
		var eye: MeshInstance3D = human.find_child(en, true, false) as MeshInstance3D
		if eye != null:
			eye.visible = false
	var skin: Color = Color(0.86, 0.66, 0.52)
	NpcAppearance._paint_parts(human, ["Head", "Neck", "Ear_L", "Ear_R", "Nose", "Hand_L", "Hand_R"], skin, false)
	NpcAppearance._build_face(human, false)

	# Белая рубашка, чёрные брюки и туфли
	var shirt: StandardMaterial3D = NpcAppearance._paint_parts(human, ["Torso", "Shoulders", "Arm_L", "Arm_R"], Color(0.88, 0.88, 0.85), true)
	var pants: StandardMaterial3D = NpcAppearance._paint_parts(human, ["Pelvis", "Leg_L", "Leg_R"], Color(0.07, 0.07, 0.08), true)
	NpcAppearance._paint_parts(human, ["Shoe_L", "Shoe_R"], Color(0.05, 0.05, 0.05), false)
	NpcAppearance._add_body_joints(human, shirt, pants)
	NpcAppearance._build_hair(human, false)

	# Чёрный жилет поверх рубашки
	var vest_mat: StandardMaterial3D = StandardMaterial3D.new()
	vest_mat.albedo_color = Color(0.08, 0.08, 0.09)
	vest_mat.roughness = 0.6
	var vest: MeshInstance3D = MeshInstance3D.new()
	var vest_box: BoxMesh = BoxMesh.new()
	vest_box.size = Vector3(0.5, 0.54, 0.36)
	vest.mesh = vest_box
	vest.position = Vector3(0.0, 1.12, 0.0)
	vest.material_override = vest_mat
	human.add_child(vest)

	# Бабочка на шее
	var bow_mat: StandardMaterial3D = StandardMaterial3D.new()
	bow_mat.albedo_color = Color(0.5, 0.05, 0.1)
	bow_mat.roughness = 0.5
	var bow: MeshInstance3D = MeshInstance3D.new()
	var bow_box: BoxMesh = BoxMesh.new()
	bow_box.size = Vector3(0.1, 0.045, 0.03)
	bow.mesh = bow_box
	bow.position = Vector3(0.0, 1.42, 0.1)
	bow.material_override = bow_mat
	human.add_child(bow)


func _process(delta: float) -> void:
	if _visual == null:
		return
	# Лёгкое дыхание, пока просто стоит
	if arm != null:
		arm.rotation.x = -1.55 * pour
	_phase += delta * 2.0
	_visual.position.y = _vis_base_y + sin(_phase) * 0.015
