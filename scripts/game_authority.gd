extends Node

var shift: Node

func _ready() -> void:
	shift = $"../ShiftManager"
enum Action { INTERACT, BOLT, PASS, FRISK, PASSPORT, VOICE }

func _valid(target: Object) -> bool:
	return is_multiplayer_authority() and is_instance_valid(target) and target is Node and target.is_inside_tree() and not target.is_queued_for_deletion()

func submit(action: Action, target: Object, phrase: String = "", inspector: Node3D = null) -> void:
	if (not shift.active or shift.closing) and action not in [Action.INTERACT,Action.BOLT]:
		return
	if not multiplayer.is_server():
		if action == Action.PASSPORT or (action == Action.VOICE and phrase.to_lower().contains("паспорт") and target.has_method("request_passport")):
			target.request_passport()
		elif target is Node:
			$"../Coop".send_action(action,target,phrase)
		return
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
			target.complete_frisk(inspector if inspector != null else $"../Player")
		Action.PASSPORT:
			target.request_passport()
		Action.VOICE:
			target.react_to_voice(phrase)

func grab(body: RigidBody3D) -> bool:
	if shift.closing or not shift.active:
		return false
	if not multiplayer.is_server():
		$"../Coop".send_action(10,body)
		return true
	if not _valid(body) or get_tree().paused:
		return false
	if "is_grabbed" in body:
		if body.is_grabbed:
			return false
		if shift.has_gear("shock",shift.actor) and body.has_method("stun"):
			body.stun(3)
		body.is_grabbed = true
	return true

func pull(body: RigidBody3D, point: Vector3) -> void:
	if _valid(body):
		body.linear_velocity = (point - body.global_position) * 15.0

func release(body: RigidBody3D, impulse: Vector3 = Vector3.ZERO) -> void:
	if not multiplayer.is_server():
		$"../Coop".send_action(11,body,"",impulse)
		return
	if not _valid(body):
		return
	if "is_grabbed" in body:
		body.is_grabbed = false
	if not impulse.is_zero_approx():
		if body.has_method("stun"):
			body.stun(6.0 if shift.has_gear("spray",shift.actor) else 3.0)
		body.linear_velocity = impulse * (1.35 if shift.has_gear("bat",shift.actor) else 1.0)
