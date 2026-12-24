extends Node3D

const Bar = preload("res://scripts/bar.gd")
var bar: Bar
var network: Node
var office: CanvasLayer
@onready var shift: Node = $ShiftManager

func _ready() -> void:
	bar = Bar.new()
	bar.name = "Bar"
	add_child(bar)
	$NpcSpawner.npc_spawned.connect(_on_npc_spawned)
	shift.shift_ended.connect($NpcSpawner.stop_spawning)
	shift.shift_ended.connect(cleanup)
	shift.started.connect(begin)
	network = preload("res://scripts/coop.gd").new()
	network.name = "Coop"
	add_child(network)
	office = preload("res://scripts/office_ui.gd").new()
	office.name = "Office"
	add_child(office)
	network.ui = office
	if get_tree().has_meta("restart_shift"):
		get_tree().remove_meta("restart_shift")
		network.solo()
	elif DisplayServer.get_name() == "headless" and not "--lobby" in OS.get_cmdline_user_args():
		network.solo()
	else:
		$CanvasLayer.hide()
		office.welcome()

func _night(enabled: bool) -> void:
	get_tree().call_group("night_lights","set_night",enabled)
	get_tree().call_group("dj_booth","set_night",enabled)

func begin() -> void:
	_night(true)
	$CanvasLayer.show()
	$Player.global_position = Vector3(0,1.5,0)
	$Player.velocity = Vector3.ZERO
	bar.refresh()
	$Player.lamp.visible = shift.has_gear("light",network.slot)
	if $Player.hud.pause_panel.visible:
		$Player.hud._toggle_pause_menu()
	$Player.hud.intermission = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func cleanup() -> void:
	_night(false)
	$CanvasLayer.show()
	shift.rule_label.text = "05:00    •    Клуб закрыт\nИдите в подсобку охраны"
	shift.money_label.text = "Компьютер — отчёт и покупки\nДиван — следующая смена"
	for group: String in ["door_street","door_hall","door_backyard","door_w","door_m"]:
		for door: Node in get_tree().get_nodes_in_group(group):
			if door.is_open:
				door.interact()
	for gate: Node in get_tree().get_nodes_in_group("queue_gate"):
		if gate.is_gate_open:
			gate.interact()
	if $Player.hud.pause_panel.visible:
		$Player.hud._toggle_pause_menu()
	$Player._cancel_interactions()
	if $Player.hud.passport_panel.visible:
		$Player.hud.close_passport_ui()
	$Player.hud.intermission = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for group: String in ["npc","evidence"]:
		for obj: Node in get_tree().get_nodes_in_group(group):
			obj.queue_free()
	for stall: Node in get_tree().get_nodes_in_group("toilet_stall"):
		stall.release()

func _on_npc_spawned(npc: Node3D) -> void:
	npc.entered_club.connect(shift.on_npc_entered.bind(npc))
	npc.thrown_out.connect(shift.on_npc_thrown_out.bind(npc))
	npc.bribe_taken.connect(shift.on_bribe_taken)
