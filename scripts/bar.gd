extends Node3D

# Название, цена, секунды, крепость, цвет.
const MENU: Array = [
	["Минералка",50,2,0,Color.SKY_BLUE],["Лимонад",80,2,0,Color.YELLOW],
	["Пиво",150,4,1,Color.GOLD],["Водка",200,3,2,Color.WHITE],
	["Джин-тоник",300,5,1,Color.LIME_GREEN],["Отвёртка",350,6,2,Color.ORANGE],
	["Коньяк",500,4,2,Color.CHOCOLATE],["Виски",750,5,2,Color.DARK_ORANGE]
]
const SEATS: Array[float] = [13.2,14.7,16.2,17.7,12.45,18.45]
var shift: Node
var jobs: Dictionary = {}
var staff: Array[Node3D] = []
var bottles: Array[Node3D] = []
var extras: Array[Node3D] = []
var board: Label3D

func prop(at: Vector3, size: Vector3, color: Color, round_shape: bool = false) -> MeshInstance3D:
	var obj: MeshInstance3D = MeshInstance3D.new()
	if round_shape:
		var cylinder: CylinderMesh = CylinderMesh.new()
		cylinder.top_radius = size.x / 2
		cylinder.bottom_radius = size.x / 2
		cylinder.height = size.y
		obj.mesh = cylinder
	else:
		var box: BoxMesh = BoxMesh.new()
		box.size = size
		obj.mesh = box
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	obj.material_override = mat
	obj.position = at
	add_child(obj)
	return obj

func _ready() -> void:
	shift = $"../ShiftManager"
	staff.append($"../ClubEnvironment/Wings/Bartender")
	# Прейскурант на кирпичной стене, выше верхней полки.
	prop(Vector3(11.72,3.48,15.5),Vector3(0.13,1.65,5.92),Color("633b20"))
	prop(Vector3(11.645,3.48,15.5),Vector3(0.03,1.53,5.8),Color("cca35b"))
	prop(Vector3(11.62,3.48,15.5),Vector3(0.03,1.48,5.75),Color("152520"))
	board = Label3D.new()
	board.position = Vector3(11.59,3.48,15.5)
	board.rotation.y = -PI/2
	board.font_size = 32
	board.pixel_size = 0.0065
	board.outline_size = 0
	board.modulate = Color("ffe6ad")
	var typeface: SystemFont = SystemFont.new()
	typeface.font_names = PackedStringArray(["Consolas","DejaVu Sans Mono"])
	board.font = typeface
	add_child(board)
	refresh()

func price(index: int) -> int:
	return roundi(float(MENU[index][1]) * shift.career.bar_markup() * (1.25 if shift.has_upgrade("menu") else 1.0))

func decorate() -> void:
	var gold: Color = Color("dcad54")
	if shift.has_upgrade("vip"):
		extras.append(prop(Vector3(-4.5,0.035,18),Vector3(2.4,0.04,2.6),Color("76233d")))
		extras.append(prop(Vector3(-5.3,0.25,18),Vector3(0.7,0.5,2.2),Color("47152d")))
		extras.append(prop(Vector3(-5.62,0.63,18),Vector3(0.15,0.78,2.2),Color("47152d")))
		for z: float in [16.8,19.2]:
			extras.append(prop(Vector3(-3.4,0.5,z),Vector3(0.08,1,0.08),gold,true))
		var sign_node: Label3D = Label3D.new()
		sign_node.text = "★  V I P  ★"
		sign_node.font_size = 80
		sign_node.modulate = gold
		sign_node.position = Vector3(-5.76,2.35,18)
		sign_node.rotation.y = PI/2
		add_child(sign_node)
		extras.append(sign_node)
	if shift.has_upgrade("ads"):
		var ad: Label3D = Label3D.new()
		ad.text = "ДИСКОТЕКА\nКАЖДЫЙ ВЕЧЕР"
		ad.modulate = Color.HOT_PINK
		ad.font_size = 46
		ad.rotation.y = PI
		ad.position = Vector3(-2,1.9,-4.25)
		add_child(ad)
		extras.append(ad)
	if shift.has_upgrade("sound"):
		for x: float in [-2.4,2.4]:
			extras.append(prop(Vector3(x,2.1,18.3),Vector3(1,0.75,0.52),Color("171620")))
			extras.append(prop(Vector3(x,2.1,18),Vector3(0.9,0.06,0.06),gold))
	if shift.has_upgrade("camera"):
		for x: float in [-5.55,5.55]:
			extras.append(prop(Vector3(x,3.1,10.6),Vector3(0.24,0.2,0.45),Color.SILVER))
			extras.append(prop(Vector3(x,3.1,10.85),Vector3(0.12,0.12,0.09),Color.BLACK))
	if shift.has_upgrade("scan"):
		for x: float in [-0.74,0.74]:
			extras.append(prop(Vector3(x,1.15,0.7),Vector3(0.12,2.3,0.25),Color.DIM_GRAY))
		extras.append(prop(Vector3(0,2.3,0.7),Vector3(1.6,0.15,0.25),Color.TEAL))
	if shift.has_upgrade("fridge"):
		extras.append(prop(Vector3(10.8,1.0,19.1),Vector3(0.8,2,0.8),Color.PALE_TURQUOISE))
	if shift.has_upgrade("guard"):
		var guard: Node3D = NpcAppearance.BASE_HUMAN.instantiate()
		guard.position = Vector3(5.4,0,11.9)
		guard.rotation.y = -PI/2
		add_child(guard)
		extras.append(guard)

func refresh() -> void:
	for obj: Node3D in extras:
		obj.queue_free()
	extras.clear()
	decorate()
	if shift.has_upgrade("seats"):
		for z: float in [12.45,18.45]:
			extras.append(prop(Vector3(7.2,0.72,z),Vector3(0.45,0.1,0.45),Color.CRIMSON,true))
			extras.append(prop(Vector3(7.2,0.35,z),Vector3(0.12,0.7,0.12),Color.GRAY,true))
	for i: int in (6 if shift.has_upgrade("seats") else 4):
		var z: float = SEATS[i]
		extras.append(prop(Vector3(7.34,0.36,z),Vector3(0.28,0.035,0.035),Color("a38b64")))
		extras.append(prop(Vector3(7.48,0.36,z),Vector3(0.035,0.035,0.43),Color("a38b64")))
	if shift.has_upgrade("staff") and staff.size() == 1:
		var worker: StaticBody3D = preload("res://scripts/bartender.gd").new()
		worker.position = Vector3(9.5,0.9,13)
		add_child(worker)
		staff.append(worker)
	elif not shift.has_upgrade("staff") and staff.size() > 1:
		staff.pop_back().queue_free()
		bottles.pop_back().queue_free()
	while bottles.size() < staff.size():
		var bottle: MeshInstance3D = prop(Vector3.ZERO,Vector3(0.1,0.29,0.1),Color.DARK_GREEN,true)
		bottle.hide()
		bottles.append(bottle)
	board.text = "◆   Б А Р    « У Б О Й Н Ы Й »   •   РУБ.   ◆"
	for i: int in 4:
		var left: String = "%-12s %4d" % [MENU[i][0],price(i)]
		var right: String = "%-12s %4d" % [MENU[i+4][0],price(i+4)] if i < 3 or shift.has_upgrade("premium") else "     •  1995  •  "
		board.text += "\n%s   │   %s" % [left,right]
	var warm: OmniLight3D = get_node_or_null("BarLight") as OmniLight3D
	if warm == null:
		warm = OmniLight3D.new()
		warm.name = "BarLight"
		warm.position = Vector3(7.0,2.75,15.4)
		warm.light_color = Color("ffce94")
		warm.light_energy = 1.85
		warm.omni_range = 5.4
		add_child(warm)

func request(guest: Node3D) -> void:
	if guest.state != guest.State.DANCING or guest in jobs or not shift.active:
		return
	var available: Array[int] = []
	for i: int in (8 if shift.has_upgrade("premium") else 7):
		if price(i) <= guest.wallet and (not guest.minor() or MENU[i][3] == 0):
			available.append(i)
	if available.is_empty():
		guest.visit = 0.0
		return
	var occupied: Array[int] = []
	for job: Dictionary in jobs.values():
		occupied.append(job.seat)
	for seat: int in (6 if shift.has_upgrade("seats") else 4):
		if seat in occupied:
			continue
		var drink: int = available.pick_random()
		jobs[guest] = {"seat":seat,"drink":drink,"stage":0,"elapsed":0.0,"worker":-1,"glass":null,"stream":null}
		guest._set_state(guest.State.BAR)
		guest.tree_exiting.connect(cancel.bind(guest),CONNECT_ONE_SHOT)
		return

func free_worker(job: Dictionary) -> void:
	if job.worker >= 0:
		bottles[job.worker].hide()
		staff[job.worker].pour = 0
		job.worker = -1

func cancel(guest: Node3D) -> void:
	if not jobs.has(guest):
		return
	var job: Dictionary = jobs[guest]
	free_worker(job)
	for key: String in ["glass","stream"]:
		if is_instance_valid(job[key]):
			job[key].queue_free()
	jobs.erase(guest)
	if guest.tree_exiting.is_connected(cancel.bind(guest)):
		guest.tree_exiting.disconnect(cancel.bind(guest))
	if guest.seated:
		guest.freeze = false
		guest.global_position = Vector3(6.55,1,SEATS[job.seat])
		guest.seated = false
		guest.sip = 0
	if guest.state == guest.State.BAR:
		guest._set_state(guest.State.DANCING)

func _physics_process(delta: float) -> void:
	if not shift.active or not multiplayer.is_server():
		return
	for guest: Node3D in jobs.keys():
		serve(guest,jobs[guest],delta)

func serve(guest: Node3D, job: Dictionary, delta: float) -> void:
	var z: float = SEATS[job.seat]
	var drink: Array = MENU[job.drink]
	var counter: Vector3 = Vector3(7.70,1.24,z-0.22)
	job.elapsed += delta
	match job.stage:
		0:
			var dest: Vector3 = Vector3(6.6,1,z)
			if guest.global_position.z < 11.9 and guest.global_position.x < 5.8:
				dest = Vector3(5.1,1,12.4)
			if job.elapsed > 22:
				cancel(guest)
			elif guest.global_position.distance_to(dest) > 0.38:
				guest.movement._move_to(dest,2.7)
			else:
				guest.linear_velocity = Vector3.ZERO
				guest.freeze = true
				guest.global_position = Vector3(7.2,0.96,z)
				guest.global_rotation = Vector3.ZERO
				guest.seated = true
				guest.speak("%s, пожалуйста!" % drink[0])
				job.stage = 1
		1:
			for i: int in staff.size():
				var busy: bool = false
				for other: Dictionary in jobs.values():
					if other.worker == i:
						busy = true
				if busy:
					continue
				job.worker = i
				job.stage = 2
				job.elapsed = 0.0
				break
		2:
			var worker: Node3D = staff[job.worker]
			var bottle: Node3D = bottles[job.worker]
			var point: Vector3 = Vector3(9.08 + job.worker * 0.5,0.9,z)
			worker.position = worker.position.move_toward(point,delta*2.6)
			if worker.position.distance_to(point) < 0.02:
				job.glass = prop(Vector3(8.55,1.24,z),Vector3(0.105,0.16,0.105),drink[4],true)
				job.stream = prop(Vector3(8.55,1.39,z),Vector3(0.015,0.17,0.015),drink[4],true)
				bottle.show()
				job.stage = 3
				job.elapsed = 0.0
		3:
			var t: float = minf(1.0,job.elapsed/(float(drink[2]) * (0.7 if shift.has_upgrade("fridge") else 1.0)))
			var tilt: float = clampf(minf(t,1-t)*5,0,1)
			var bottle: Node3D = bottles[job.worker]
			staff[job.worker].pour = tilt
			bottle.rotation.z = tilt*1.95
			bottle.position = Vector3(8.95-tilt*0.26,1.4+tilt*0.15,z)
			job.stream.visible = tilt > 0.9
			job.glass.scale.y = maxf(t,0.12)
			job.glass.position = Vector3(8.55,1.16+t*0.08,z).lerp(counter,smoothstep(0.8,1.0,t))
			if t >= 1:
				var cost: int = price(job.drink)
				if not guest.try_pay(cost):
					cancel(guest)
					return
				shift.sale(cost)
				free_worker(job)
				job.stage = 4
				job.elapsed = 0.0
		4:
			guest.sip = smoothstep(0.0,0.95,sin(job.elapsed * TAU / 3.0 - PI/2))
			job.glass.global_transform = guest.animation.seat_transform()
			if job.elapsed >= 6:
				guest.drunk += int(drink[3])
				cancel(guest)
				if guest.drunk >= 3 or (shift.event == 5 and guest.drunk >= 2):
					guest.trouble()
				elif guest.wallet < 50:
					guest.visit = 0


# Передаём клиентам только видимые предметы обслуживания.
var remote_props: Array[Node3D] = []

func presentation() -> Array:
	var result: Array = []
	for job: Dictionary in jobs.values():
		for key: String in ["glass","stream"]:
			var obj: Node3D = job[key]
			if is_instance_valid(obj) and obj.visible:
				result.append([obj.position,obj.rotation.z,obj.scale,key == "stream",MENU[job.drink][4]])
	return result

func show_service(items: Array) -> void:
	while remote_props.size() > items.size():
		remote_props.pop_back().queue_free()
	for i: int in items.size():
		var data: Array = items[i]
		if remote_props.size() <= i:
			remote_props.append(prop(Vector3.ZERO,Vector3(0.105,0.16,0.105),data[4],true))
		var obj: MeshInstance3D = remote_props[i] as MeshInstance3D
		obj.position = data[0]
		obj.rotation.z = data[1]
		obj.scale = Vector3(0.14,1,0.14) if data[3] else data[2]
		obj.material_override.albedo_color = data[4]
