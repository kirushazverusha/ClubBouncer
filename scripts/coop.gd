extends Node

const PORT: int = 1995
const Authority = preload("res://scripts/game_authority.gd")
const Guest = preload("res://scenes/npc.tscn")
var slot: int = 0
var slots: Dictionary = {1:0}
var ready_peers: Dictionary = {}
var avatars: Dictionary = {}
var replicas: Dictionary = {}
var held: Dictionary = {}
var tick: float = 0
var fixtures: Array[Node] = []
var running: bool = false
var ui: CanvasLayer
var shift: Node
var player: CharacterBody3D
var cmd: Node
var joining: bool = false

func _ready() -> void:
	shift = $"../ShiftManager"
	player = $"../Player"
	cmd = $"../GameAuthority"
	for group: String in ["door_street","door_hall","door_storage","door_boss","door_backyard","door_w","door_m","queue_gate","toilet_stall","dj_booth"]:
		fixtures.append_array(get_tree().get_nodes_in_group(group))
	multiplayer.peer_connected.connect(connected)
	multiplayer.peer_disconnected.connect(disconnected)
	multiplayer.connected_to_server.connect(joined)
	multiplayer.connection_failed.connect(failed)
	multiplayer.server_disconnected.connect(failed)
	shift.shift_ended.connect(report)

func solo() -> void:
	if not joining:
		launch()

func host() -> void:
	if joining:
		return
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	if peer.create_server(PORT,3) != OK:
		ui.status.text = "Порт занят"
		return
	multiplayer.multiplayer_peer = peer
	ui.waiting()

func join(ip: String) -> void:
	if joining or not ip.is_valid_ip_address():
		ui.status.text = "Укажите IP хозяина"
		return
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	if peer.create_client(ip,PORT) != OK:
		ui.status.text = "Не удалось подключиться"
		return
	joining = true
	ui.status.text = "Подключение…"
	multiplayer.multiplayer_peer = peer

func failed() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	joining = false
	running = false
	get_tree().reload_current_scene.call_deferred()

func joined() -> void:
	player.set_multiplayer_authority(multiplayer.get_unique_id())
	ui.waiting()
	register.rpc_id(1)

func connected(id: int) -> void:
	if not multiplayer.is_server():
		return
	if running:
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	for i: int in range(1,4):
		if i not in slots.values():
			slots[id] = i
			break

@rpc("any_peer","call_remote","reliable")
func register() -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and id in slots and not running:
		ready_peers[id] = true
		ui.status.text = "В команде %d / 4" % (ready_peers.size()+1)

func disconnected(id: int) -> void:
	ready_peers.erase(id)
	slots.erase(id)
	if id in held:
		if is_instance_valid(held[id]):
			cmd.release(held[id])
		held.erase(id)
	if id in avatars:
		avatars[id].queue_free()
		avatars.erase(id)
	if multiplayer.is_server() and not running and is_instance_valid(ui.status):
		ui.status.text = "В команде %d / 4" % (ready_peers.size()+1)

func launch() -> void:
	if slots.size() != ready_peers.size()+1:
		return
	running = true
	shift.career.crew = slots.size()
	shift.career.checkpoint.crew = slots.size()
	if shift.career.rest:
		player.position = Vector3(-8,1.5,7.5)
		get_parent().cleanup()
		report()
	else:
		next_day()

func next_day() -> void:
	if not multiplayer.is_server() or shift.active:
		return
	shift.start_shift()
	ui.play()
	broadcast_day()

func report() -> void:
	held.clear()
	ui.play()
	broadcast_day()

func broadcast_day() -> void:
	for id: int in ready_peers:
		day.rpc_id(id,slots[id],shift.career.snapshot(),shift.career.receipt,shift.active,shift.event)

@rpc("authority","call_remote","reliable")
func day(index: int, data: Dictionary, receipt: String, active: bool, event: int) -> void:
	var initial: bool = not running
	var was_active: bool = shift.active
	slot = index
	running = true
	shift.career.restore(data)
	shift.career.receipt = receipt
	shift.career.rest = not active
	shift.active = active
	shift.closing = false
	shift.event = event
	if active:
		get_parent().begin()
		player.position.x += index * 0.9
		ui.play()
	elif initial or was_active:
		if initial:
			player.position = Vector3(-8,1.5,7.5+index*0.65)
		get_parent().cleanup()
		replicas.clear()
		get_parent().bar.show_service([])
		ui.play()
	elif ui.visible:
		ui.shop()

func purchase(key: String) -> void:
	if not multiplayer.is_server():
		buy.rpc_id(1,key)
	elif shift.career.buy(key,0):
		ui.shop()
		broadcast_day()

@rpc("any_peer","call_remote","reliable")
func buy(key: String) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and id in ready_peers and id in avatars and avatars[id].position.distance_to(get_tree().get_first_node_in_group("terminal").global_position) < 5.6 and shift.career.buy(key,slots[id]):
		if ui.visible:
			ui.shop()
		broadcast_day()

func avatar(id: int, pos: Vector3, yaw: float) -> void:
	if id == multiplayer.get_unique_id():
		return
	if id not in avatars:
		var model: Node3D = NpcAppearance.BASE_HUMAN.instantiate()
		add_child(model)
		var tag: Label3D = Label3D.new()
		tag.text = "ОХРАНА"
		tag.position.y = 2
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		model.add_child(tag)
		avatars[id] = model
	avatars[id].global_position = pos
	avatars[id].rotation.y = yaw + PI

@rpc("any_peer","call_remote","unreliable_ordered",1)
func pose(pos: Vector3, yaw: float, hand: Vector3) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not running or id not in ready_peers or not pos.is_finite() or not hand.is_finite():
		return
	avatar(id,pos,yaw)
	if id in held and is_instance_valid(held[id]) and hand.distance_to(pos) < 5:
		cmd.pull(held[id],hand)

func send_action(action: int, target: Node, phrase: String = "", push: Vector3 = Vector3.ZERO) -> void:
	var key: int = target.spawn_id if target.is_in_group("npc") else -1-fixtures.find(target)
	if key != 0:
		command.rpc_id(1,action,key,phrase,push)

@rpc("any_peer","call_remote","reliable")
func command(action: int, key: int, phrase: String, push: Vector3) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or id not in ready_peers or id not in avatars or not running:
		return
	if (not shift.active or shift.closing) and action not in [0,1]:
		return
	var target: Node3D
	if key < 0 and -1-key < fixtures.size() and key >= -fixtures.size():
		target = fixtures[-1-key]
	else:
		for npc: Node in get_tree().get_nodes_in_group("npc"):
			if npc.spawn_id == key:
				target = npc
				break
	if not is_instance_valid(target) or target.is_queued_for_deletion():
		return
	if action == 11 and held.get(id) == target:
		held.erase(id)
		if push.is_finite():
			shift.actor = slots[id]
			cmd.release(target,push.limit_length(22))
			shift.actor = 0
		return
	if avatars[id].global_position.distance_to(target.global_position) > 5.6:
		return
	shift.actor = slots[id]
	if action == 10 and target is RigidBody3D and not is_instance_valid(held.get(id)) and cmd.grab(target):
		held[id] = target
	elif action >= 0 and action < Authority.Action.size() and phrase.length() <= 256:
		var method: String = ["interact","toggle_bolt","force_pass","complete_frisk","request_passport","react_to_voice"][action]
		if target.has_method(method):
			cmd.submit(action,target,phrase,avatars[id])
	shift.actor = 0

func _process(delta: float) -> void:
	if not running:
		return
	tick -= delta
	if tick > 0:
		return
	tick = 0.09
	if not multiplayer.is_server():
		pose.rpc_id(1,player.global_position,player.rotation.y,player.hold_point.global_position)
		return
	if ready_peers.is_empty():
		return
	var actors: Dictionary = {1:[player.global_position,player.rotation.y]}
	for id: int in avatars:
		actors[id] = [avatars[id].global_position,avatars[id].rotation.y-PI]
	var crowd: Dictionary = {}
	for n: Node in get_tree().get_nodes_in_group("npc"):
		if n.is_queued_for_deletion():
			continue
		var pass_data: Dictionary = n.passport_data.duplicate()
		pass_data.erase("photo_tex")
		crowd[n.spawn_id] = [n.position,n.linear_velocity,n.state,n.archetype,n.is_female,n.is_frisked,n.item_id,pass_data,n.seated,n.sip,n.drunk,n.get_node("Label3D").text,n.is_inside_vestibule,n.look,n.fee,n._has_entered_club,n.conflict]
	var alarm: bool = false
	for row: Array in crowd.values():
		if row[16] > 0:
			alarm = true
	var gates: Array = []
	for node: Node in fixtures:
		if "is_bolted" in node:
			gates.append([node.is_open,node.is_bolted])
		elif "is_gate_open" in node:
			gates.append([node.is_gate_open])
		elif "is_occupied" in node:
			gates.append([node.is_door_open,node.is_occupied,node._smoke.emitting])
		else:
			gates.append([])
	var service: Array = [get_parent().bar.presentation()]
	for worker: Node3D in get_parent().bar.staff:
		var bottle: Node3D = get_parent().bar.bottles[service.size()-1]
		service.append([worker.position,worker.pour,bottle.visible,bottle.position,bottle.rotation.z])
	for id: int in ready_peers:
		state.rpc_id(id,shift.active,shift.closing,actors,crowd,gates,service,shift.rule_label.text,shift.balance(slots[id]) + ("\nДебошир в зале!" if alarm and (shift.has_gear("radio",slots[id]) or shift.has_upgrade("camera")) else ""))

@rpc("authority","call_remote","unreliable_ordered",2)
func state(active: bool, closing: bool, actors: Dictionary, crowd: Dictionary, gates: Array, service: Array, rule: String, cash: String) -> void:
	if active != shift.active:
		return
	if closing and not shift.closing:
		player._cancel_interactions()
	shift.closing = closing
	if active:
		shift.rule_label.text = rule
		shift.money_label.text = cash
	for id: int in actors:
		avatar(id,actors[id][0],actors[id][1])
	for id: int in replicas.keys():
		if id not in crowd:
			replicas[id].queue_free()
			replicas.erase(id)
	for id: int in crowd:
		var data: Array = crowd[id]
		var n: Node3D = replicas.get(id)
		if n == null:
			n = Guest.instantiate()
			n.replica = true
			n.shift = shift
			n.spawn_id = id
			n.look = data[13]
			n.fee = data[14]
			n.archetype = data[3]
			n.profile = ClubData.ARCHETYPES[data[3]]
			n.is_female = data[4]
			n.passport_data = data[7]
			get_parent().add_child(n)
			replicas[id] = n
			if n.passport_data.has_passport:
				$"../NpcSpawner"._capture_photo(n,n.passport_data.fake_photo)
		n.position = data[0]
		n.linear_velocity = data[1]
		n.state = data[2]
		n.is_frisked = data[5]
		n.item_id = data[6]
		n.seated = data[8]
		n.sip = data[9]
		n.drunk = data[10]
		n.get_node("Label3D").text = data[11]
		n.is_inside_vestibule = data[12]
		n._has_entered_club = data[15]
		n.conflict = data[16]
	for i: int in fixtures.size():
		var node: Node = fixtures[i]
		var flags: Array = gates[i]
		match flags.size():
			1:
				if node.is_gate_open != flags[0]:
					node.interact()
			2:
				if node.is_bolted and not flags[1]:
					node.toggle_bolt()
				if node.is_open != flags[0]:
					node.interact()
				if not node.is_bolted and flags[1]:
					node.toggle_bolt()
			3:
				node._set_door(flags[0])
				node.is_occupied = flags[1]
				node._smoke.emitting = flags[2]
				node._update_sign()
	var bar: Node = get_parent().bar
	bar.show_service(service[0])
	for i: int in mini(service.size()-1,bar.staff.size()):
		var row: Array = service[i+1]
		bar.staff[i].position = row[0]
		bar.staff[i].pour = row[1]
		bar.bottles[i].visible = row[2]
		bar.bottles[i].position = row[3]
		bar.bottles[i].rotation.z = row[4]
