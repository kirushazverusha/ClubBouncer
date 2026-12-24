extends Node

# Локальная точка обработки команд. Сетевой транспорт пока не подключён.
enum Action { INTERACT, BOLT, PASS, FRISK, PASSPORT, VOICE }

func _valid(target: Object) -> bool:
	return is_multiplayer_authority() and is_instance_valid(target) and target is Node and target.is_inside_tree() and not target.is_queued_for_deletion()

func submit(action: Action, target: Object, phrase: String = "") -> void:
	if not _valid(target) or get_tree().paused:
		return
	match action:
		Action.INTERACT:
			target.interact()
		Action.BOLT:
			target.toggle_bolt()
		Action.PASS:
			target.force_pass()
		Action.FRISK:
			target.complete_frisk()
		Action.PASSPORT:
			target.request_passport()
		Action.VOICE:
			target.react_to_voice(phrase)

func grab(body: RigidBody3D) -> bool:
	if not _valid(body) or get_tree().paused:
		return false
	if "is_grabbed" in body:
		if body.is_grabbed:
			return false
		body.is_grabbed = true
	return true

func pull(body: RigidBody3D, point: Vector3) -> void:
	if _valid(body):
		body.linear_velocity = (point - body.global_position) * 15.0

func release(body: RigidBody3D, impulse: Vector3 = Vector3.ZERO) -> void:
	if not _valid(body):
		return
	if "is_grabbed" in body:
		body.is_grabbed = false
	if not impulse.is_zero_approx():
		if body.has_method("stun"):
			body.stun(3.0)
		body.linear_velocity = impulse
