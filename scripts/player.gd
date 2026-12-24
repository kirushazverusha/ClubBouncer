extends CharacterBody3D

const Authority = preload("res://scripts/game_authority.gd")
@onready var commands: Authority = $"../GameAuthority"

const SPEED: float = 5.0
const JUMP_VELOCITY: float = 4.5
const MOUSE_SENS: float = 0.002

@onready var head: Node3D = $Head
@onready var ray: RayCast3D = $Head/RayCast3D
@onready var hold_point: Marker3D = $Head/HoldPoint

var lamp: SpotLight3D = SpotLight3D.new()
var held_body: RigidBody3D = null
var frisk_progress: float = 0.0
var _waiting_e_release: bool = false
var _e_prev: bool = false
var _r_prev: bool = false
var _f_prev: bool = false
const Item = preload("res://scripts/item_data.gd")
const Hud: GDScript = preload("res://scripts/player_hud.gd")
var hud: Hud
var _frisk_target: Object

func _ready() -> void:
	if not is_multiplayer_authority():
		process_mode = Node.PROCESS_MODE_DISABLED
		return
	hud = Hud.new()
	add_to_group("player")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	collision_mask |= 4
	ray.target_position = Vector3(0, 0, -4.5)
	ray.collision_mask |= 8
	head.add_child(lamp)
	lamp.spot_range = 6.0
	lamp.spot_angle = 24
	lamp.light_energy = 2.0
	lamp.hide()
	add_child(hud)
	hud.modal_opened.connect(_cancel_interactions)

func _release() -> void:
	if is_instance_valid(held_body):
		commands.release(held_body)
	held_body = null

func _cancel_interactions() -> void:
	_release()
	_frisk_target = null
	frisk_progress = 0.0
	_waiting_e_release = true
	_e_prev = true
	_r_prev = true
	_f_prev = true
	hud.frisk_label.hide()
	hud.prompt_label.hide()

func can_interact() -> bool:
	return is_multiplayer_authority() and is_instance_valid(hud) and not hud.blocked() and not is_instance_valid(held_body) and not hud.frisk_label.visible

func open_passport_ui(npc: Node3D, data: Dictionary) -> void:
	if can_interact():
		hud.open_passport_ui(npc, data)

func _process(_delta: float) -> void:
	if not can_interact():
		hud.prompt_label.visible = false
		return
	var hit: Object = ray.get_collider()
	var src: Object = _with_method(hit, "get_prompt")
	if hit is Node and (hit.is_in_group("terminal") or hit.is_in_group("sofa")):
		hud.prompt_label.visible = true
		hud.prompt_label.text = "Доступно после закрытия клуба"
		if get_parent().shift.career.rest:
			if hit.is_in_group("terminal"):
				hud.prompt_label.text = "[E] Отчёт и улучшения"
			else:
				hud.prompt_label.text = "[E] Отдохнуть до 21:00" if multiplayer.is_server() else "Смену начинает хозяин игры"
	elif src != null:
		var txt: String = src.get_prompt()
		if _with_method(hit, "force_pass") != null and hit.can_respond() and not hit._has_entered_club:
			txt += "\n[1] Пригласить / в зал    [2] Отказать"
			if hit.is_frisked and hit.can_frisk(self):
				txt += "    [3] Взятка"
		if _with_method(hit, "request_passport") != null and not hit._has_entered_club:
			txt += "\n[Q] Попросить паспорт"
		hud.prompt_label.text = txt
		hud.prompt_label.visible = true
	elif _with_method(hit, "force_pass") != null:
		hud.prompt_label.text = "[F] Пропустить (тест)"
		hud.prompt_label.visible = true
	else:
		hud.prompt_label.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if hud.blocked():
		return
	if can_interact() and (event.is_action_pressed("invite") or event.is_action_pressed("reject") or event.is_action_pressed("accept_bribe")):
		var target: Object = _with_method(ray.get_collider(), "react_to_voice")
		if target != null:
			var phrase: String = "заходи" if event.is_action_pressed("invite") else ("уходи" if event.is_action_pressed("reject") else "бабки")
			commands.submit(Authority.Action.VOICE,target,phrase)
		return
	if event.is_action_pressed("passport") and can_interact():
		var npc: Object = _with_method(ray.get_collider(), "request_passport")
		if npc != null:
			commands.submit(Authority.Action.PASSPORT, npc)
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENS)
		head.rotate_x(-event.relative.y * MOUSE_SENS)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))
	elif event.is_action_pressed("grab") and can_interact():
		var col: Object = ray.get_collider()
		if is_instance_valid(col) and col is RigidBody3D and commands.grab(col):
			held_body = col
	elif event.is_action_released("grab"):
		_release()
	elif event.is_action_pressed("throw_body") and is_instance_valid(held_body) and not held_body.is_queued_for_deletion():
		commands.release(held_body, -head.global_transform.basis.z * 22.0)
		held_body = null


func _with_method(target: Object, method: String) -> Object:
	if not is_instance_valid(target) or target.is_queued_for_deletion():
		return null
	var node: Node = target as Node
	for _i: int in 3:
		if not is_instance_valid(node) or node.is_queued_for_deletion():
			break
		if node.has_method(method):
			return node
		node = node.get_parent()
	return null


func _physics_process(delta: float) -> void:
	if hud.blocked():
		return
	if is_instance_valid(held_body) and not held_body.is_queued_for_deletion():
		if Input.is_action_pressed("grab"):
			commands.pull(held_body, hold_point.global_position)
			_waiting_e_release = true
		else:
			_release()
	else:
		held_body = null
	_update_interactions(delta)
	if not is_on_floor():
		velocity += get_gravity() * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var dir_x: float = 0.0
	var dir_y: float = 0.0
	if Input.is_action_pressed("move_forward"):
		dir_y -= 1.0
	if Input.is_action_pressed("move_back"):
		dir_y += 1.0
	if Input.is_action_pressed("move_left"):
		dir_x -= 1.0
	if Input.is_action_pressed("move_right"):
		dir_x += 1.0
	var input_dir: Vector2 = Vector2(dir_x, dir_y).limit_length(1.0)
	var spd: float = SPEED
	if Input.is_action_pressed("run"):
		spd = 8.5
	var direction: Vector3 = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * spd
		velocity.z = direction.z * spd
	else:
		velocity.x = move_toward(velocity.x, 0, spd)
		velocity.z = move_toward(velocity.z, 0, spd)

	move_and_slide()

	if global_position.y < -5.0:
		global_position = Vector3(0, 1.5, 0)
		velocity = Vector3.ZERO


func _update_interactions(delta: float) -> void:
	var aim: Object = ray.get_collider()
	if is_instance_valid(held_body) or not is_instance_valid(aim) or aim.is_queued_for_deletion():
		aim = null
	if not is_instance_valid(_frisk_target) or aim != _frisk_target:
		frisk_progress = 0.0
		hud.frisk_label.hide()
		_frisk_target = aim
	var e_now: bool = Input.is_action_pressed("interact")
	if not _waiting_e_release and e_now and not _e_prev:
		if aim is Node and get_parent().shift.career.rest:
			if aim.is_in_group("terminal"):
				_e_prev = true
				get_parent().office.shop()
				return
			if aim.is_in_group("sofa") and multiplayer.is_server():
				_e_prev = true
				get_parent().network.next_day()
				return
		var door: Object = _with_method(aim, "interact")
		if door != null:
			commands.submit(Authority.Action.INTERACT, door)
	_e_prev = e_now
	var r_now: bool = Input.is_action_pressed("bolt")
	if not e_now and r_now and not _r_prev:
		var bolt: Object = _with_method(aim, "toggle_bolt")
		if bolt != null:
			commands.submit(Authority.Action.BOLT, bolt)
	_r_prev = r_now
	var f_now: bool = Input.is_action_pressed("force_pass")
	if not e_now and not r_now and f_now and not _f_prev:
		var npc_target: Object = _with_method(aim, "force_pass")
		if npc_target != null:
			commands.submit(Authority.Action.PASS, npc_target)
	_f_prev = f_now

	if _waiting_e_release:
		if not Input.is_action_pressed("interact"):
			_waiting_e_release = false
	elif Input.is_action_pressed("interact"):
		var hit: Object = aim
		if hit != null and hit.has_method("complete_frisk") and hit.can_frisk(self):
			if "is_frisked" in hit and hit.is_frisked:
				var txt: String = "Уже обыскан!"
				var item: Item = ClubData.ITEMS.get(hit.item_id)
				if item != null and item.illegal:
					txt += " (" + item.display_name + ")"
				hud.frisk_label.text = txt
				hud.frisk_label.visible = true
				frisk_progress = 0.0
			else:
				frisk_progress += delta * (2.0 if $"../ShiftManager".has_upgrade("scan") else 1.0)
				if frisk_progress >= 1.5:
					commands.submit(Authority.Action.FRISK, hit)
					frisk_progress = 0.0
					_waiting_e_release = true
					hud.frisk_label.visible = false
				else:
					hud.frisk_label.text = "Шмонаем... " + str(int(frisk_progress / 1.5 * 100)) + "%"
					hud.frisk_label.visible = true
		else:
			frisk_progress = 0.0
			hud.frisk_label.visible = false
	else:
		frisk_progress = 0.0
		hud.frisk_label.visible = false
