extends CanvasLayer

signal modal_opened
var _loaded: bool = false
var frisk_label: Label
var prompt_label: Label
var pause_panel: PanelContainer
var music_slider: HSlider
var sfx_slider: HSlider
var _inspected_npc: Node3D = null
var passport_panel: PanelContainer = null
var _passport_photo: TextureRect = null
var _passport_text: Label = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	frisk_label = Label.new()
	frisk_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	frisk_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	frisk_label.position.y -= 60
	frisk_label.add_theme_font_size_override("font_size", 24)
	frisk_label.visible = false
	add_child(frisk_label)
	prompt_label = Label.new()
	prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	prompt_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt_label.position.y += 30
	prompt_label.add_theme_font_size_override("font_size", 18)
	prompt_label.visible = false
	add_child(prompt_label)
	_setup_audio_buses()
	_build_pause_menu()
	_build_passport_ui()
	_load_audio_settings()
	_loaded = true


func _setup_audio_buses() -> void:
	if AudioServer.get_bus_index("Music") == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.get_bus_count() - 1, "Music")
	if AudioServer.get_bus_index("SFX") == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.get_bus_count() - 1, "SFX")


func _build_pause_menu() -> void:
	pause_panel = PanelContainer.new()
	pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pause_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	pause_panel.custom_minimum_size = Vector2(360, 220)
	pause_panel.visible = false
	add_child(pause_panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	pause_panel.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	margin.add_child(vbox)

	var title: Label = Label.new()
	title.text = "НАСТРОЙКИ — КЛУБ «УБОЙНЫЙ»"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	vbox.add_child(title)

	var music_lbl: Label = Label.new()
	music_lbl.text = "Громкость музыки:"
	vbox.add_child(music_lbl)

	music_slider = HSlider.new()
	music_slider.min_value = 0.0
	music_slider.max_value = 1.0
	music_slider.step = 0.02
	music_slider.value = 0.7
	music_slider.value_changed.connect(_on_music_volume_changed)
	vbox.add_child(music_slider)

	var sfx_lbl: Label = Label.new()
	sfx_lbl.text = "Громкость звуков:"
	vbox.add_child(sfx_lbl)

	sfx_slider = HSlider.new()
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 1.0
	sfx_slider.step = 0.02
	sfx_slider.value = 1.0
	sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	vbox.add_child(sfx_slider)

	var resume_btn: Button = Button.new()
	resume_btn.text = "Продолжить [ESC]"
	resume_btn.pressed.connect(_toggle_pause_menu)
	vbox.add_child(resume_btn)


func _toggle_pause_menu() -> void:
	var show_menu: bool = not pause_panel.visible
	if show_menu:
		modal_opened.emit()
	get_tree().paused = show_menu
	pause_panel.visible = show_menu
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if show_menu else Input.MOUSE_MODE_CAPTURED


func _on_music_volume_changed(val: float) -> void:
	var idx: int = AudioServer.get_bus_index("Music")
	if idx != -1:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(val, 0.0001)))
		AudioServer.set_bus_mute(idx, val <= 0.01)
	if _loaded:
		_save_audio_settings()


func _on_sfx_volume_changed(val: float) -> void:
	var sfx_idx: int = AudioServer.get_bus_index("SFX")
	var db: float = linear_to_db(maxf(val, 0.0001))
	if sfx_idx != -1:
		AudioServer.set_bus_volume_db(sfx_idx, db)
		AudioServer.set_bus_mute(sfx_idx, val <= 0.01)
	if _loaded:
		_save_audio_settings()


func _save_audio_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.load("user://settings.cfg")
	cfg.set_value("audio", "music", music_slider.value)
	cfg.set_value("audio", "sfx", sfx_slider.value)
	cfg.save("user://settings.cfg")


func _load_audio_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load("user://settings.cfg") == OK:
		music_slider.value = float(cfg.get_value("audio", "music", 0.7))
		sfx_slider.value = float(cfg.get_value("audio", "sfx", 1.0))
	_on_music_volume_changed(music_slider.value)
	_on_sfx_volume_changed(sfx_slider.value)


func _build_passport_ui() -> void:
	passport_panel = PanelContainer.new()
	passport_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	passport_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	passport_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	passport_panel.custom_minimum_size = Vector2(540, 340)
	passport_panel.visible = false
	var cover: StyleBoxFlat = StyleBoxFlat.new()
	cover.bg_color = Color(0.38, 0.06, 0.09)
	cover.border_color = Color(0.75, 0.6, 0.25)
	cover.border_width_left = 3
	cover.border_width_top = 3
	cover.border_width_right = 3
	cover.border_width_bottom = 3
	cover.corner_radius_top_left = 8
	cover.corner_radius_top_right = 8
	cover.corner_radius_bottom_left = 8
	cover.corner_radius_bottom_right = 8
	cover.content_margin_left = 14
	cover.content_margin_top = 14
	cover.content_margin_right = 14
	cover.content_margin_bottom = 14
	passport_panel.add_theme_stylebox_override("panel", cover)
	add_child(passport_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	passport_panel.add_child(vbox)

	var pages: HBoxContainer = HBoxContainer.new()
	pages.add_theme_constant_override("separation", 6)
	vbox.add_child(pages)

	var page_style: StyleBoxFlat = StyleBoxFlat.new()
	page_style.bg_color = Color(0.92, 0.89, 0.82)
	page_style.corner_radius_top_left = 4
	page_style.corner_radius_top_right = 4
	page_style.corner_radius_bottom_left = 4
	page_style.corner_radius_bottom_right = 4
	page_style.content_margin_left = 12
	page_style.content_margin_top = 12
	page_style.content_margin_right = 12
	page_style.content_margin_bottom = 12

	var left_page: PanelContainer = PanelContainer.new()
	left_page.add_theme_stylebox_override("panel", page_style)
	pages.add_child(left_page)
	var left_vbox: VBoxContainer = VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 6)
	left_page.add_child(left_vbox)
	var photo_title: Label = Label.new()
	photo_title.text = "ФОТО ВЛАДЕЛЬЦА"
	photo_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	photo_title.add_theme_color_override("font_color", Color(0.25, 0.2, 0.15))
	photo_title.add_theme_font_size_override("font_size", 13)
	left_vbox.add_child(photo_title)
	var photo_bg: PanelContainer = PanelContainer.new()
	var photo_bg_style: StyleBoxFlat = StyleBoxFlat.new()
	photo_bg_style.bg_color = Color(0.76, 0.78, 0.80)
	photo_bg.add_theme_stylebox_override("panel", photo_bg_style)
	left_vbox.add_child(photo_bg)
	_passport_photo = TextureRect.new()
	_passport_photo.custom_minimum_size = Vector2(140, 170)
	_passport_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_passport_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_passport_photo.modulate = Color(0.82, 0.82, 0.78)
	_passport_photo.pivot_offset = Vector2(70, 85)
	photo_bg.add_child(_passport_photo)
	var stamp: Label = Label.new()
	stamp.text = "[ ПЕЧАТЬ ОВД • 1995 ]"
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp.add_theme_color_override("font_color", Color(0.65, 0.12, 0.1))
	stamp.add_theme_font_size_override("font_size", 13)
	left_vbox.add_child(stamp)

	var right_page: PanelContainer = PanelContainer.new()
	right_page.add_theme_stylebox_override("panel", page_style)
	right_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pages.add_child(right_page)
	_passport_text = Label.new()
	_passport_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	_passport_text.add_theme_color_override("font_color", Color(0.1, 0.12, 0.22))
	_passport_text.add_theme_font_size_override("font_size", 16)
	_passport_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_page.add_child(_passport_text)

	var close_btn: Button = Button.new()
	close_btn.text = "Убрать паспорт [Q]"
	close_btn.pressed.connect(close_passport_ui)
	vbox.add_child(close_btn)


func open_passport_ui(npc: Node3D, data: Dictionary) -> void:
	modal_opened.emit()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_inspected_npc = npc
	var sex: String = "МУЖ"
	if bool(data.get("is_female", false)):
		sex = "ЖЕН"
	_passport_text.text = "ФИО: %s\nГод рождения: %d г.\nПол: %s\nПрописка: %s" % [
		str(data.get("full_name", "")),
		int(data.get("birth_year", 1995)),
		sex,
		str(data.get("city", "")),
	]
	var saved_tex: Texture2D = data.get("photo_tex", null) as Texture2D
	_passport_photo.texture = saved_tex
	_passport_photo.rotation = 0.0
	passport_panel.visible = true


func close_passport_ui() -> void:
	passport_panel.visible = false
	_inspected_npc = null
	_passport_photo.texture = null
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func blocked() -> bool:
	return passport_panel.visible or pause_panel.visible

func _input(event: InputEvent) -> void:
	var cancel: bool = event.is_action_pressed("pause_menu")
	var q: bool = event.is_action_pressed("passport")
	if passport_panel.visible and (cancel or q):
		close_passport_ui()
	elif cancel:
		_toggle_pause_menu()
	else:
		return
	get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	if not passport_panel.visible:
		return
	if not is_instance_valid(_inspected_npc) or _inspected_npc.is_queued_for_deletion() or not _inspected_npc.is_inside_tree() or get_parent().global_position.distance_to(_inspected_npc.global_position) > 4.5:
		close_passport_ui()
	elif _passport_photo.texture == null:
		_passport_photo.texture = _inspected_npc.passport_data.get("photo_tex")

func _exit_tree() -> void:
	if pause_panel.visible:
		get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
