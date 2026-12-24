extends RigidBody3D

signal entered_club(npc_archetype: int, has_contraband: bool, was_bribed: bool)
signal thrown_out(npc_archetype: int, has_contraband: bool, is_violator: bool)
signal left_queue(npc: Node3D)
signal bribe_taken(amount: int)

enum Archetype { GOPNIK, MAJOR, DUSHNILA }
const Profile = preload("res://scripts/archetype_data.gd")
const Item = preload("res://scripts/item_data.gd")
const Machine = preload("res://scripts/npc/state_machine.gd")
const Movement = preload("res://scripts/npc/movement.gd")
const GuestAnimator = preload("res://scripts/npc/animation.gd")
const Dialogue = preload("res://scripts/npc/dialogue.gd")
const QueueManager = preload("res://scripts/queue_manager.gd")
const State = Machine.State

var machine: Machine = Machine.new(self)
var movement: Movement = Movement.new(self)
var animation: GuestAnimator = GuestAnimator.new(self)
var dialogue: Dialogue = Dialogue.new(self)
var line_manager: QueueManager
var profile: Profile
var archetype: Archetype
var state: Machine.State = State.ENTERING
var queue_target: Vector3 = Vector3(3.2, 1, -5.8)
var tambour_slot: Vector3 = Vector3(-0.85, 1.0, -1.0)
var dance_spot: Vector3 = Vector3(0, 1.0, 10.5)
var is_grabbed: bool = false:
	set(value):
		is_grabbed = value
		if value:
			_interrupt_route()
var stun_timer: float = 0.0
var _pass_after_gate: bool = false
var _in_queue: bool = true
var item_id: String = ""
var is_frisked: bool = false
var bribe_accepted: bool = false
var _bolted_complained: bool = false
var is_inside_vestibule: bool = false
var _has_entered_club: bool = false
var _dance_phase: float = 0.0
var in_toilet: bool = false
var is_toilet_violator: bool = false
var _toilet_stall: Node3D = null
var _toilet_path: Array[Vector3] = []
var _toilet_women: bool = true
var _yard_path: Array[Vector3] = []
var _yard_timer: float = 0.0
var _yard_chat_timer: float = 0.0
var _smoke_timer: float = randf_range(5.0, 20.0)
var is_female: bool = false
var passport_data: Dictionary = {}

func _ready() -> void:
	add_to_group("npc")
	archetype = (randi() % Archetype.size()) as Archetype
	profile = ClubData.ARCHETYPES[archetype]
	is_female = randf() < 0.5
	passport_data = PassportData.generate(is_female)
	NpcAppearance.apply_random_look(self, archetype, is_female)
	animation.bind_model()
	var phys_mat: PhysicsMaterial = PhysicsMaterial.new()
	phys_mat.friction = 0.0
	physics_material_override = phys_mat
	# Хитбокс из npc.tscn (радиус 0.5): уже, чтобы очередь не перекрывала прицел
	var col: CollisionShape3D = get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col != null and col.shape is CapsuleShape3D:
		var cap: CapsuleShape3D = col.shape as CapsuleShape3D
		if cap.radius > 0.3:
			cap.radius = 0.25
	if randf() < 0.6:
		var keys: Array = ClubData.ITEMS.keys()
		item_id = keys[randi() % keys.size()]
	dance_spot = Vector3(randf_range(-4.0, 4.0), 1.0, randf_range(6.5, 14.5))
	_dance_phase = randf() * TAU
	speak(ClubData.line(profile.greetings))

func can_respond() -> bool:
	return not is_queued_for_deletion() and not is_grabbed and stun_timer <= 0.0 and state in [State.ENTERING, State.TAMBOUR, State.ANGRY]

func _interrupt_route() -> void:
	_leave_queue()
	if state in [State.ENTERING, State.TAMBOUR]:
		is_inside_vestibule = false
		_set_state(State.LEAVING)
	elif state == State.TOILET:
		if is_instance_valid(_toilet_stall):
			_toilet_stall.release()
		_toilet_stall = null
		in_toilet = false
		_set_state(State.DANCING)

func stun(duration: float = 3.0) -> void:
	stun_timer = duration
	is_grabbed = false
	_interrupt_route()

func startle() -> void:
	in_toilet = false
	is_toilet_violator = true
	if is_instance_valid(_toilet_stall):
		var sp: Vector3 = _toilet_stall.get_stall_pos()
		_toilet_women = sp.z < 6.5
		var dz: float = 4.0 if _toilet_women else 8.75
		_toilet_path = [Vector3(9.6, 1.0, sp.z), Vector3(7.0, 1.0, dz), Vector3(5.0, 1.0, dz)]
	_toilet_stall = null
	_set_state(State.ANGRY)
	speak(ClubData.TOILET_EXCUSE)

func go_to_toilet(stall: Node3D) -> void:
	_toilet_stall = stall
	_toilet_path.clear()
	_set_state(State.TOILET)
	print("[NPC] Пошёл в туалет | Позиция: ", global_position)

func _physics_process(delta: float) -> void:
	if not in_toilet:
		animation.update(delta)
	if is_multiplayer_authority():
		machine.tick(delta)

func _set_state(next: Machine.State) -> void:
	machine._set_state(next)

func speak(phrase: String) -> void:
	dialogue.speak(phrase)

func react_to_voice(phrase: String) -> void:
	dialogue.react_to_voice(phrase)

func _reserve_slot() -> bool:
	return is_instance_valid(line_manager) and line_manager.reserve(self)

func get_prompt() -> String:
	return "[Уже обыскан]" if is_frisked else "[Зажать E] Обыскать"

func request_passport() -> void:
	if not bool(passport_data.get("has_passport", false)):
		speak(ClubData.line(profile.passport_lines))
		return
	speak(PassportData.SHOW_LINES[randi() % PassportData.SHOW_LINES.size()])
	var pl: Node = get_tree().get_first_node_in_group("player")
	if pl != null and pl.has_method("open_passport_ui"):
		pl.open_passport_ui(self, passport_data)

func _is_illegal() -> bool:
	var item: Item = ClubData.ITEMS.get(item_id)
	return item != null and item.illegal

func complete_frisk() -> void:
	if is_frisked:
		speak(ClubData.ALREADY_FRISKED_LINE)
		return
	is_frisked = true
	var item: Item = ClubData.ITEMS.get(item_id)
	if item == null:
		speak(ClubData.CLEAN_LINE)
		return
	if not item.illegal:
		speak("Это " + item.display_name + ". " + ClubData.ALLOWED_LINE)
		return
	var evidence: RigidBody3D = RigidBody3D.new()
	var box_mesh: BoxMesh = BoxMesh.new()
	box_mesh.size = Vector3(0.25, 0.12, 0.25)
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = box_mesh
	var purple: StandardMaterial3D = StandardMaterial3D.new()
	purple.albedo_color = Color.PURPLE
	mesh.material_override = purple
	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = box_mesh.size
	col.shape = shape
	var lbl: Label3D = Label3D.new()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.text = item.display_name
	lbl.position = Vector3(0, 0.35, 0)
	evidence.add_child(mesh)
	evidence.add_child(col)
	evidence.add_child(lbl)
	get_parent().add_child(evidence)
	evidence.global_position = global_position + Vector3(0.7, 0.3, 0)
	speak(ClubData.BRIBE_OFFER % [item.excuse, item.bribe])

func _leave_queue() -> void:
	if _in_queue:
		_in_queue = false
		left_queue.emit(self)

func _exit_tree() -> void:
	_leave_queue()

func force_pass() -> void:
	if can_respond() and not _has_entered_club:
		_approve_entry()

func _approve_entry() -> bool:
	if state == State.ENTERING:
		if not _reserve_slot():
			return false
		_set_state(State.TAMBOUR)
	if state == State.TAMBOUR and not is_inside_vestibule:
		_pass_after_gate = true
		_leave_queue()
		return true
	_leave_queue()
	is_inside_vestibule = false
	_set_state(State.PASSED)
	return true
