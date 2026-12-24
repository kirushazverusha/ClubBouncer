extends Node

signal shift_ended
signal started

const Style = preload("res://scripts/menu_style.gd")
const Career = preload("res://scripts/career.gd")
const DURATION: float = 360.0
var career: Career = Career.new()
var closing: bool = false
var active: bool = false
var money: int:
	get:
		return career.cash
var forbidden_archetype: int = 0
var remaining: float = DURATION
var event: int = 0
var arrivals: int = 0
var missed: int = 0
var admitted: int = 0
var tickets: int = 0
var drinks: int = 0
var rewards: int = 0
var fines: int = 0
var bribes: int = 0
var personal_fines: int = 0
var notice: String = ""
var notice_time: float = 0.0
var actor: int = 0
var ui_timer: float = 0.0
@onready var rule_label: Label = $"../CanvasLayer/RuleLabel"
@onready var money_label: Label = $"../CanvasLayer/MoneyLabel"

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		career.save_path = ""
	if not career.save_path.is_empty():
		var paths: Array[String] = Career.saves()
		if not paths.is_empty():
			career.save_path = paths[0]
	career.load_game()
	_panel(rule_label,false)
	_panel(money_label,true)

func _panel(label: Label, right: bool) -> void:
	var card: StyleBoxFlat = Style.box(Color("181419e6"),Color("83603e"))
	card.content_margin_top = 10
	card.content_margin_bottom = 10
	card.border_width_left = 4
	card.border_color = Color("cf9b54") if right else Color("dd5951")
	card.border_width_top = 0
	card.border_width_bottom = 0
	card.border_width_right = 0
	label.add_theme_stylebox_override("normal",card)
	label.add_theme_color_override("font_color",Color("ffe4b7") if right else Color("fff4df"))
	label.add_theme_constant_override("line_spacing",5)
	label.add_theme_font_size_override("font_size",17)
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT if right else Control.PRESET_TOP_LEFT)
	label.grow_horizontal = Control.GROW_DIRECTION_BEGIN if right else Control.GROW_DIRECTION_END
	label.offset_left = -18 if right else 18
	label.offset_right = label.offset_left
	label.offset_top = 16
	label.offset_bottom = 16
	label.minimum_size_changed.connect(label.reset_size)

func start_shift() -> void:
	if active or not multiplayer.is_server():
		return
	career.rest = false
	career.save_game()
	active = true
	event = career.schedule[career.day]
	remaining = DURATION
	forbidden_archetype = randi() % ClubData.ARCHETYPES.size()
	tickets = 0
	drinks = 0
	rewards = 0
	fines = 0
	bribes = 0
	personal_fines = 0
	arrivals = 0
	missed = 0
	admitted = 0
	notice = ""
	started.emit()
	_update_ui()

func has_upgrade(key: String) -> bool:
	return key in career.upgrades

func has_gear(key: String, slot: int = 0) -> bool:
	return key in career.gear[slot]

func capacity() -> int:
	return 33 if has_upgrade("space") else 25

func floor_full() -> bool:
	var dancers: int = 0
	for guest: Node in get_tree().get_nodes_in_group("npc"):
		if not guest.is_queued_for_deletion() and guest.state == guest.State.DANCING:
			dancers += 1
	return dancers >= (22 if has_upgrade("space") else 14)

func inside() -> int:
	var total: int = 0
	for guest: Node in get_tree().get_nodes_in_group("npc"):
		if not guest.is_queued_for_deletion() and guest._has_entered_club and guest.global_position.z > 2.0:
			total += 1
	return total

func _process(delta: float) -> void:
	if not active or not multiplayer.is_server():
		return
	if closing:
		ui_timer -= delta
		if ui_timer <= 0:
			ui_timer = 0.25
			var left: int = get_tree().get_node_count_in_group("npc")
			if left == 0:
				end_shift()
			else:
				rule_label.text = "05:00    •    Закрываемся\nОсталось гостей %d" % left
		return
	remaining = maxf(remaining-delta,0.0)
	notice_time -= delta
	ui_timer -= delta
	if ui_timer <= 0:
		ui_timer = 0.25
		_update_ui()
	if remaining <= 0:
		closing = true
		$"../NpcSpawner".set_process(false)
		$"../Player"._cancel_interactions()
		get_parent().network.held.clear()
		for group: String in ["door_street","door_hall","door_backyard","door_w","door_m"]:
			for door: Node in get_tree().get_nodes_in_group(group):
				door.bash_open()
		for gate: Node in get_tree().get_nodes_in_group("queue_gate"):
			if not gate.is_gate_open:
				gate.interact()
		for guest: Node in get_tree().get_nodes_in_group("npc"):
			if not guest.is_queued_for_deletion():
				guest.go_home()
		for stall: Node in get_tree().get_nodes_in_group("toilet_stall"):
			stall._set_door(true)
		rule_label.text = "05:00    •    Закрываемся, гости уходят"
		money_label.text = balance(0)

func _update_ui() -> void:
	var minutes: int = (21*60 + floori((1.0-remaining/DURATION)*480.0)) % 1440
	rule_label.text = "%02d:%02d   •   НЕД. %d   %s   •   %s\nНе пускать %s" % [floori(minutes/60.0),minutes%60,career.week,Career.DAYS[career.day],Career.EVENTS[event],ClubData.ARCHETYPES[forbidden_archetype].rule_name.to_lower()]
	money_label.text = balance(0)

func balance(slot: int) -> String:
	var wallet: int = career.pockets[slot]
	if closing:
		return "Касса %d ₽     Карман %d ₽" % [money,wallet]
	var result: String = "Касса %d / %d ₽     Карман %d ₽\nВ клубе %d / %d     Пришли %d / %d" % [money,career.quota(),wallet,inside(),capacity(),arrivals,career.traffic()]
	if notice_time > 0:
		result += "\n" + notice
	return result

func alert(text: String) -> void:
	notice = text
	notice_time = 4.0

func fine(amount: int, reason: String) -> void:
	if active and multiplayer.is_server():
		fines += amount
		career.cash -= amount
		alert("%s   −%d ₽" % [reason,amount])

func on_npc_entered(arch: int, contraband: bool, bribed: bool, guest: Node3D) -> void:
	if not active or not multiplayer.is_server():
		return
	admitted += 1
	tickets += guest.fee
	career.cash += guest.fee
	if guest.minor():
		fine(2000,"Несовершеннолетний")
	elif bribed:
		if randf() < (0.75 if event == 3 else 0.4):
			fine(1200,"Босс узнал о взятке")
			career.pockets[guest.bribe_slot] -= 500
			personal_fines += 500
	elif arch == forbidden_archetype or contraband:
		fine(1500,"Нарушение допуска")

func on_npc_thrown_out(arch: int, contraband: bool, violator: bool, guest: Node3D) -> void:
	if not active or not multiplayer.is_server():
		return
	if violator or arch == forbidden_archetype or contraband or guest.minor():
		reward(guest)
	else:
		fine(800,"Выгнали обычного гостя")

func reward(guest: Node3D) -> void:
	if closing or not active or guest.rewarded or not multiplayer.is_server():
		return
	guest.rewarded = true
	rewards += 300
	career.cash += 300

func on_bribe_taken(amount: int) -> void:
	if active and multiplayer.is_server():
		career.pockets[actor] += amount
		bribes += amount

func sale(price: int) -> void:
	if active and multiplayer.is_server():
		drinks += price
		career.cash += price

func end_shift() -> void:
	if not active or not multiplayer.is_server():
		return
	active = false
	closing = false
	career.finish("Пришли %d   •   Потеряно в очереди %d   •   Вошли %d\nВход +%d   Бар +%d   Нарушители +%d   Штрафы −%d ₽\nЛичные взятки +%d   Штрафы охраны −%d ₽" % [arrivals,missed,admitted,tickets,drinks,rewards,fines,bribes,personal_fines])
	shift_ended.emit()
