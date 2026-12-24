extends StaticBody3D

var is_gate_open: bool = false
var _target_rot_x: float = 0.0

func _physics_process(delta: float) -> void:
	rotation.x = lerpf(rotation.x, _target_rot_x, minf(delta * 12.0, 1.0))

func interact() -> void:
	is_gate_open = not is_gate_open
	if is_gate_open:
		_target_rot_x = deg_to_rad(-82.0)
		collision_layer = 8
		print("[GATE] Цепочка открыта")
	else:
		_target_rot_x = 0.0
		collision_layer = 1
		print("[GATE] Цепочка закрыта")

func get_prompt() -> String:
	return "[E] Закрыть цепочку" if is_gate_open else "[E] Открыть цепочку"
