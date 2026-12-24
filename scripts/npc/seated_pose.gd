extends Node3D

# Координаты в системе модели. Ось +Z направлена к стойке.
var upper: MeshInstance3D
var forearm: MeshInstance3D
var hand: MeshInstance3D
var originals: Array[MeshInstance3D] = []
var cup: Marker3D

func _piece(source: MeshInstance3D) -> MeshInstance3D:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.mesh = source.mesh
	piece.material_override = source.material_override
	add_child(piece)
	return piece

func _segment(piece: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var span: Vector3 = a - b
	var axes: Basis = Basis(Quaternion(Vector3.UP,span.normalized()))
	piece.transform = Transform3D(axes.scaled_local(Vector3(1,(span.length()+0.055)/piece.get_aabb().size.y,1)),(a+b)*0.5)

func build(model: Node3D) -> void:
	model.add_child(self)
	var skirt: MeshInstance3D = model.get_node_or_null("Skirt") as MeshInstance3D
	if skirt != null:
		originals.append(skirt)
		var lap: MeshInstance3D = _piece(skirt)
		lap.scale = Vector3(0.95,1.1,0.52)
		lap.rotation.x = -PI/2
		lap.position = Vector3(0,0.835,0.105)
	for side: int in [-1,1]:
		var suffix: String = "_L" if side < 0 else "_R"
		var leg: MeshInstance3D = model.find_child("Leg"+suffix,true,false) as MeshInstance3D
		var arm: MeshInstance3D = model.find_child("Arm"+suffix,true,false) as MeshInstance3D
		var shoe: MeshInstance3D = model.find_child("Shoe"+suffix,true,false) as MeshInstance3D
		var palm: MeshInstance3D = model.find_child("Hand"+suffix,true,false) as MeshInstance3D
		originals.append(leg)
		originals.append(arm)
		var hip: Vector3 = Vector3(0.11*side,0.82,0)
		var knee: Vector3 = Vector3(0.145*side,0.79,0.36)
		var ankle: Vector3 = Vector3(0.145*side,0.405,0.245)
		_segment(_piece(leg),hip,knee)
		_segment(_piece(leg),knee,ankle)
		_piece(shoe).position = ankle + Vector3(0,-0.035,0.04)
		if side < 0:
			var elbow: Vector3 = Vector3(-0.30,1.035,0.095)
			_segment(_piece(arm),Vector3(-0.27,1.28,0),elbow)
			_segment(_piece(arm),elbow,Vector3(-0.16,0.93,0.29))
			_piece(palm).position = Vector3(-0.16,0.93,0.29)
		else:
			upper = _piece(arm)
			forearm = _piece(arm)
			hand = _piece(palm)
	cup = Marker3D.new()
	add_child(cup)
	set_active(true)
	animate(0.0)

func set_active(enabled: bool) -> void:
	visible = enabled
	for limb: MeshInstance3D in originals:
		limb.visible = not enabled

func animate(sip: float) -> void:
	# Верхний край стакана касается губ. Дно приподнимается в конце глотка.
	var tilt: float = sip * 0.96
	var rim: Vector3 = Vector3(0.02,1.545,0.173)
	var lip: Vector3 = rim - Basis(Vector3.RIGHT,-0.96) * Vector3(0,0.08,-0.048)
	cup.position = Vector3(0.22,1.17,0.50).lerp(lip,sip) + Vector3(0,0.05*sin(PI*sip),0)
	cup.rotation.x = -tilt
	var shoulder: Vector3 = Vector3(0.27,1.28,0)
	var wrist: Vector3 = cup.position + Vector3(0.086,0,0)
	var axis: Vector3 = (wrist-shoulder).normalized()
	var bend: Vector3 = Vector3(0.6,-1,0.12).slide(axis).normalized()
	var elbow: Vector3 = (shoulder+wrist)*0.5 + bend*sqrt(maxf(0.0,0.28*0.28-shoulder.distance_squared_to(wrist)*0.25))
	_segment(upper,shoulder,elbow)
	_segment(forearm,elbow,wrist)
	hand.position = wrist
	hand.rotation.x = -tilt
