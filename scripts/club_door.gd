extends AnimatableBody3D

var is_open: bool = false
var is_bolted: bool = false
var _target_rot_y: float = 0.0
var _bolt_mat: StandardMaterial3D

func _ready() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	col.position = Vector3(0.575, 1.125, 0)
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(1.15, 2.25, 0.1)
	col.shape = shape
	add_child(col)

	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.position = Vector3(0.575, 1.125, 0)
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(1.15, 2.25, 0.1)
	mesh.mesh = box
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.24, 0.14, 0.11)
	mat.roughness = 0.7
	mesh.material_override = mat
	add_child(mesh)

	var bolt_mesh: MeshInstance3D = MeshInstance3D.new()
	bolt_mesh.position = Vector3(0.95, 1.15, 0)
	var bolt_box: BoxMesh = BoxMesh.new()
	bolt_box.size = Vector3(0.16, 0.07, 0.14)
	bolt_mesh.mesh = bolt_box
	_bolt_mat = StandardMaterial3D.new()
	_bolt_mat.albedo_color = Color.GREEN
	bolt_mesh.material_override = _bolt_mat
	add_child(bolt_mesh)

func _physics_process(delta: float) -> void:
	rotation.y = lerpf(rotation.y, _target_rot_y, minf(delta * 10.0, 1.0))

func open() -> void:
	if not is_bolted and not is_open:
		is_open = true
		_target_rot_y = deg_to_rad(-92.0)
		collision_layer = 8  # слой только для луча прицела: физика не видит открытую створку, но E/R работают

func interact() -> void:
	if is_bolted:
		print("[DOOR] Закрыто на засов!")
		return
	is_open = not is_open
	_target_rot_y = deg_to_rad(-92.0) if is_open else 0.0
	collision_layer = 8 if is_open else 1

func toggle_bolt() -> void:
	if is_open:
		return
	is_bolted = not is_bolted
	_bolt_mat.albedo_color = Color.RED if is_bolted else Color.GREEN

func bash_open() -> void:
	is_bolted = false
	_bolt_mat.albedo_color = Color.GREEN
	is_open = true
	_target_rot_y = deg_to_rad(-92.0)
	collision_layer = 8

func get_prompt() -> String:
	if is_bolted:
		return "[R] Снять засов"
	return "[E] Закрыть дверь" if is_open else "[E] Открыть дверь / [R] Засов"
