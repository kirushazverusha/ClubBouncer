extends "res://scripts/rooms/room_base.gd"


func _ready() -> void:
	var asphalt: StandardMaterial3D = _make_mat(Color(0.07, 0.07, 0.08), 0.95, 3.0)
	var brick: StandardMaterial3D = _finish("kiln", 1.92, 0.9)
	var wood: StandardMaterial3D = _finish("walnut", 1.6, 0.9)
	var rusty: StandardMaterial3D = _make_mat(Color(0.45, 0.25, 0.12), 0.85, 3.0)
	var dark_metal: StandardMaterial3D = _make_mat(Color(0.12, 0.12, 0.13), 0.7, 1.5)

	# Курилка 90-х: X -6..6, Z 20..28, передняя стена — задняя стена зала
	_add_box(Vector3(0, -0.25, 24.2), Vector3(12.0, 0.5, 8.0), asphalt, true)
	_add_box(Vector3(-6.2, 1.9, 24.2), Vector3(0.4, 3.8, 8.4), brick, true)
	_add_box(Vector3(6.2, 1.9, 24.2), Vector3(0.4, 3.8, 8.4), brick, true)
	_add_box(Vector3(0, 1.9, 28.2), Vector3(12.8, 3.8, 0.4), brick, true)

	# Тусклый фонарь на задней стене
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = Vector3(0, 3.3, 27.6)
	lamp.light_color = Color(1.0, 0.8, 0.5)
	lamp.omni_range = 13.0
	lamp.light_energy = 1.1
	add_child(lamp)
	_add_box(Vector3(0, 3.4, 27.9), Vector3(0.3, 0.15, 0.3), dark_metal, false)

	# Ржавая бочка с тлеющими углями
	var barrel: CSGCylinder3D = CSGCylinder3D.new()
	barrel.position = Vector3(-2.2, 0.55, 24.5)
	barrel.radius = 0.4
	barrel.height = 1.1
	barrel.use_collision = true
	barrel.material = rusty
	add_child(barrel)
	var coals: CSGCylinder3D = CSGCylinder3D.new()
	coals.position = Vector3(-2.2, 1.06, 24.5)
	coals.radius = 0.32
	coals.height = 0.08
	var coal_mat: StandardMaterial3D = StandardMaterial3D.new()
	coal_mat.albedo_color = Color(1.0, 0.35, 0.05)
	coal_mat.emission_enabled = true
	coal_mat.emission = Color(1.0, 0.3, 0.05)
	coal_mat.emission_energy_multiplier = 2.0
	coals.material = coal_mat
	add_child(coals)
	var fire: OmniLight3D = OmniLight3D.new()
	fire.position = Vector3(-2.2, 1.3, 24.5)
	fire.light_color = Color(1.0, 0.45, 0.1)
	fire.omni_range = 4.5
	fire.light_energy = 1.6
	add_child(fire)

	# Потёртая лавочка у стены
	_add_box(Vector3(2.8, 0.45, 25.0), Vector3(1.8, 0.08, 0.45), wood, true)
	_add_box(Vector3(2.1, 0.22, 25.0), Vector3(0.08, 0.45, 0.4), wood, true)
	_add_box(Vector3(3.5, 0.22, 25.0), Vector3(0.08, 0.45, 0.4), wood, true)
	_add_box(Vector3(2.8, 0.72, 25.22), Vector3(1.8, 0.45, 0.07), wood, true)

	# Жестяная урна-пепельница у двери
	var urn: CSGCylinder3D = CSGCylinder3D.new()
	urn.position = Vector3(4.5, 0.4, 21.2)
	urn.radius = 0.18
	urn.height = 0.8
	urn.use_collision = true
	urn.material = dark_metal
	add_child(urn)

	# Стопка старых покрышек в дальнем углу
	for i: int in 3:
		var tire: CSGTorus3D = CSGTorus3D.new()
		tire.position = Vector3(-4.5, 0.12 + i * 0.22, 26.8)
		tire.inner_radius = 0.22
		tire.outer_radius = 0.42
		tire.use_collision = i == 0
		tire.material = dark_metal
		add_child(tire)
