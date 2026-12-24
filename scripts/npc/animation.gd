extends RefCounted

const Seated = preload("res://scripts/npc/seated_pose.gd")
var pose: Seated
var guest: RigidBody3D

func _init(body: RigidBody3D) -> void:
	guest = body

const State = preload("res://scripts/npc/state_machine.gd").State

var _visual: Node3D = null
var _vis_base_y: float = -0.9
var _leg_l: MeshInstance3D = null
var _leg_r: MeshInstance3D = null
var _arm_l: MeshInstance3D = null
var _arm_r: MeshInstance3D = null
var _anim_phase: float = 0.0
var _mouth: MeshInstance3D = null
var _lip_base: Color = Color(0.6, 0.28, 0.28)
var _talk_timer: float = 0.0

func bind_model() -> void:
	_visual = guest.get_node_or_null("VisualModel")
	if _visual != null:
		_vis_base_y = _visual.position.y
		_leg_l = _visual.find_child("Leg_L", true, false) as MeshInstance3D
		_leg_r = _visual.find_child("Leg_R", true, false) as MeshInstance3D
		_arm_l = _visual.find_child("Arm_L", true, false) as MeshInstance3D
		_arm_r = _visual.find_child("Arm_R", true, false) as MeshInstance3D
		_mouth = _visual.find_child("Mouth", true, false) as MeshInstance3D
		if _mouth != null and _mouth.material_override != null:
			var lip_mat: StandardMaterial3D = _mouth.material_override as StandardMaterial3D
			if lip_mat != null:
				_lip_base = lip_mat.albedo_color
# Процедурная анимация: разворот лицом по движению, маятник ходьбы, дыхание, танец.
# Лицо модели base_human.glb смотрит вдоль локального +Z (Nose на z=+0.158).
func update(delta: float) -> void:
	if _visual == null:
		return
	var hvel: Vector2 = Vector2(guest.linear_velocity.x, guest.linear_velocity.z)
	var speed: float = hvel.length()
	if speed > 0.15:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(hvel.x, hvel.y), clamp(delta * 6.0, 0.0, 1.0))
	_visual.rotation.z = sin(Time.get_ticks_msec() * 0.004) * 0.045 * guest.drunk if guest.drunk >= 2 else 0.0
	if pose != null and not guest.seated and pose.visible:
		pose.set_active(false)
	if guest.drunk >= 4 and guest.conflict > 0 and not guest.is_grabbed:
		_visual.rotation.z = 1.45
		_visual.position.y = -0.7
	elif guest.seated:
		seat_transform()
	elif guest.state == State.DANCING and speed <= 0.15:
		# Танец: подпрыгивает и активно машет руками
		_anim_phase += delta * (8.0 + guest.drunk)
		_visual.position.y = _vis_base_y + abs(sin(_anim_phase)) * 0.12
		_visual.rotation.y += delta * 0.8
		if _arm_l != null and _arm_r != null:
			_arm_l.rotation.x = -2.3 + sin(_anim_phase * 2.0) * 0.5
			_arm_r.rotation.x = -2.3 + sin(_anim_phase * 2.0 + PI) * 0.5
		if _leg_l != null and _leg_r != null:
			_leg_l.rotation.x = sin(_anim_phase) * 0.25
			_leg_r.rotation.x = -sin(_anim_phase) * 0.25
	elif speed > 0.15:
		# Ходьба: ноги и руки качаются в противофазе, шаг спокойный
		_anim_phase += delta * speed * 2.6
		var sw: float = sin(_anim_phase)
		_visual.position.y = _vis_base_y + abs(sw) * 0.02
		if _leg_l != null and _leg_r != null:
			_leg_l.rotation.x = sw * 0.4
			_leg_r.rotation.x = -sw * 0.4
		if _arm_l != null and _arm_r != null:
			_arm_l.rotation.x = -sw * 0.3
			_arm_r.rotation.x = sw * 0.3
	else:
		# Стоит (очередь/танцпол/двор): лёгкое покачивание корпуса — дыхание
		_anim_phase += delta * 2.0
		_visual.position.y = _vis_base_y + sin(_anim_phase) * 0.015
		if _leg_l != null and _leg_r != null:
			_leg_l.rotation.x = 0.0
			_leg_r.rotation.x = 0.0
		if _arm_l != null and _arm_r != null:
			_arm_l.rotation.x = sin(_anim_phase) * 0.05
			_arm_r.rotation.x = -sin(_anim_phase) * 0.05
	# «Нарисованный» рот: плашка открывается (scale) и темнеет, пока говорит
	if _mouth != null:
		if _talk_timer > 0.0:
			_talk_timer -= delta
			var open: float = abs(sin(_talk_timer * 25.0))
			_mouth.scale.y = 1.0 + open * 2.2
			var lip_mat: StandardMaterial3D = _mouth.material_override as StandardMaterial3D
			if lip_mat != null:
				lip_mat.albedo_color = _lip_base.lerp(Color(0.2, 0.06, 0.06), open)
		else:
			_mouth.scale.y = 1.0


func seat_transform() -> Transform3D:
	_visual.rotation = Vector3(0,PI/2,0)
	_visual.position.y = 0.07 - guest.global_position.y
	if pose == null:
		pose = Seated.new()
		pose.build(_visual)
	elif not pose.visible:
		pose.set_active(true)
	pose.animate(guest.sip)
	return pose.cup.global_transform
