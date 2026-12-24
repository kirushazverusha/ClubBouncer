extends CanvasLayer

const Style = preload("res://scripts/menu_style.gd")
var backdrop: Camera3D
var gradient: TextureRect
var outer: MarginContainer
var scroll: ScrollContainer
const Career = preload("res://scripts/career.gd")
var shift: Node
var network: Node
var shade: ColorRect
var panel: VBoxContainer
var status: Label
var address: LineEdit
var lobby: bool = false

func _ready() -> void:
	layer = 20
	shift = $"../ShiftManager"
	network = $"../Coop"
	shade = ColorRect.new()
	shade.color = Color(0.045,0.015,0.065,0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	gradient = Style.curtain()
	shade.add_child(gradient)
	backdrop = Camera3D.new()
	get_parent().add_child(backdrop)
	backdrop.global_position = Vector3(-4.7,1.62,-11.0)
	backdrop.look_at(Vector3(2.6,2.14,-4),Vector3.UP)
	backdrop.fov = 50
	backdrop.current = false
	outer = MarginContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["top","bottom","left","right"]:
		outer.add_theme_constant_override("margin_"+side,22)
	shade.add_child(outer)
	scroll = ScrollContainer.new()
	outer.add_child(scroll)
	get_viewport().size_changed.connect(_layout)
	panel = VBoxContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_theme_constant_override("separation",10)
	scroll.add_child(panel)
	hide()

func title(text: String, size: int = 20) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if lobby else HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",Color("ffd483") if size > 20 else Color("f6e7ff"))
	panel.add_child(label)
	return label

func button(parent: Container, text: String, action: Callable) -> Button:
	var btn: Button = Button.new()
	btn.text = text
	Style.decorate(btn)
	if lobby:
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size.y = 43 if lobby else 36
	btn.pressed.connect(action)
	parent.add_child(btn)
	return btn

func _layout() -> void:
	gradient.visible = lobby
	shade.color = Color.TRANSPARENT if lobby else Color("120e10dc")
	var width: float = get_viewport().get_visible_rect().size.x
	outer.add_theme_constant_override("margin_left",int(width*0.065) if lobby else 22)
	outer.add_theme_constant_override("margin_right",maxi(20,int(width*0.935)-405) if lobby else 22)
	var h: int = int(get_viewport().get_visible_rect().size.y)
	outer.add_theme_constant_override("margin_top",maxi(18,floori((h-475)*0.5)) if lobby else 22)

func clear() -> void:
	_layout()
	scroll.scroll_vertical = 0
	if lobby:
		backdrop.make_current()
	for child: Node in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	$"../Player".hud.intermission = true

func welcome() -> void:
	lobby = true
	clear()
	var paths: Array[String] = []
	if not shift.career.save_path.is_empty():
		paths = Career.saves()
	title("К Л У Б    /    1 9 9 5",15)
	title("УБОЙНЫЙ",49)
	title("СЛУЖБА ОХРАНЫ     •     НОЧНАЯ СМЕНА",14)
	var first: Button = button(panel,"Начать игру",start_new)
	Style.decorate(first,true)
	var resume: Button = button(panel,"Продолжить",resume_latest.bind(paths))
	resume.disabled = paths.is_empty()
	button(panel,"Загрузить сохранение",load_list).disabled = paths.is_empty()
	button(panel,"Сетевая игра",online)
	button(panel,"Управление",controls)
	button(panel,"Выйти из игры",get_tree().quit)
	status = title("Карьера сохраняется после каждой смены",14)
	first.grab_focus()

func controls() -> void:
	clear()
	title("УПРАВЛЕНИЕ",26)
	title("WASD   •   движение      Shift   •   бег\nE   •   двери и цепочка\nQ   •   проверить паспорт\nЗажать E   •   обыск в тамбуре\n1   •   пригласить или пропустить\n2   •   отказать      3   •   взять взятку\nЛКМ   •   схватить      ПКМ   •   бросить\nEsc   •   пауза и настройки",17)
	button(panel,"Назад",welcome).grab_focus()

func start_new() -> void:
	var fresh: Career = Career.new()
	if shift.career.save_path.is_empty():
		fresh.save_path = ""
	fresh.new_game()
	shift.career = fresh
	network.solo()

func resume_latest(paths: Array[String]) -> void:
	if not paths.is_empty():
		load_slot(paths[0])

func load_slot(path: String) -> void:
	var selected: Career = Career.new()
	selected.save_path = path
	if not selected.load_game():
		status.text = "Сохранение недоступно"
		return
	shift.career = selected
	network.solo()

func load_list() -> void:
	clear()
	title("АРХИВ СМЕН",30)
	button(panel,"←  Главное меню",welcome).grab_focus()
	status = title("Карьеры по дате последней записи",15)
	for path: String in Career.saves():
		var slot: Career = Career.new()
		slot.save_path = path
		if not slot.load_game():
			continue
		var stamp: String = Time.get_datetime_string_from_unix_time(FileAccess.get_modified_time(path),true).left(16)
		var desc: String = "Нед. %d   •   %s   •   %d ₽\n%s UTC   /   %s" % [slot.week,Career.DAYS[slot.day],slot.cash,stamp,"Подсобка" if slot.rest else "Начало смены"]
		button(panel,desc,load_slot.bind(path))

func online() -> void:
	clear()
	title("СЕТЕВАЯ ИГРА",28)
	title("До четырёх игроков   •   UDP 1995",16)
	button(panel,"Открыть клуб для друзей",network.host)
	address = LineEdit.new()
	address.placeholder_text = "IP хозяина игры · LAN / Hamachi"
	address.alignment = HORIZONTAL_ALIGNMENT_CENTER
	address.custom_minimum_size.y = 42
	panel.add_child(address)
	button(panel,"Войти по IP",join)
	button(panel,"Назад",back)
	status = title("Хозяин продолжает последнюю карьеру",14)

func back() -> void:
	if network.joining or not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		network.failed()
	else:
		welcome()

func join() -> void:
	network.join(address.text.strip_edges())

func waiting() -> void:
	clear()
	title("СБОР ОХРАНЫ",32)
	status = title("Клуб открыт")
	if multiplayer.is_server():
		button(panel,"Начать с текущим составом",network.launch)
	else:
		title("Ожидаем начала смены")
	button(panel,"В главное меню",back)

func shop() -> void:
	$"../Player/Head/Camera3D".make_current()
	lobby = false
	clear()
	var c: RefCounted = shift.career
	title("ПОДСОБКА   /   " + c.rank_name(),28)
	title(c.receipt,17)
	title("Далее   •   Неделя %d   %s   /   Касса %d из %d ₽   /   Карман %d ₽" % [c.week,Career.DAYS[c.day],c.cash,c.quota(),c.pockets[network.slot]],19)
	button(panel,"Встать из-за компьютера",play)
	for personal: bool in [false,true]:
		var catalog: Dictionary = Career.GEAR if personal else Career.GOODS
		title("ЛИЧНОЕ СНАРЯЖЕНИЕ" if personal else "ОБЩАЯ КАССА   •   покупки уменьшают остаток на квоту",16)
		var grid: GridContainer = GridContainer.new()
		grid.columns = 3 if get_viewport().get_visible_rect().size.x > 1050 else 2
		panel.add_child(grid)
		for key: String in catalog:
			var owned: bool = key in (c.gear[network.slot] if personal else c.upgrades)
			var cost: int = catalog[key][1]
			var btn: Button = button(grid,str(catalog[key][0]) + ("   ✓" if owned else "   %d ₽" % cost),network.purchase.bind(key))
			btn.add_theme_font_size_override("font_size",14)
			btn.disabled = owned or (c.pockets[network.slot] if personal else c.cash) < cost

func play() -> void:
	$"../Player/Head/Camera3D".make_current()
	lobby = false
	hide()
	$"../Player".hud.intermission = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _input(event: InputEvent) -> void:
	if visible and not lobby and shift.career.rest and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		play()
