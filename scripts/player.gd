extends CharacterBody3D

const SPEED = 5.0
const JUMP_VELOCITY = 4.5
const MOUSE_SENS = 0.002

@onready var head: Node3D = $Head
@onready var ray: RayCast3D = $Head/RayCast3D
@onready var hold_point: Marker3D = $Head/HoldPoint

var held_body: RigidBody3D = null
var frisk_progress: float = 0.0
var _waiting_e_release: bool = false
var _e_prev: bool = false
var _r_prev: bool = false
var _f_prev: bool = false
var frisk_label: Label
var prompt_label: Label
var pause_panel: PanelContainer
var music_slider: HSlider
var sfx_slider: HSlider


func _ready() -> void:
	add_to_group("player")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	collision_mask |= 4
	ray.target_position = Vector3(0, 0, -4.5)
	ray.collision_mask |= 8
	var canvas := CanvasLayer.new()
	add_child(canvas)
	frisk_label = Label.new()
	frisk_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	frisk_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	frisk_label.position.y -= 60
	frisk_label.add_theme_font_size_override("font_size", 24)
	frisk_label.visible = false
	canvas.add_child(frisk_label)
	prompt_label = Label.new()
	prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	prompt_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt_label.position.y += 30
	prompt_label.add_theme_font_size_override("font_size", 18)
	prompt_label.visible = false
	canvas.add_child(prompt_label)
	_setup_mirror_body()
	_setup_audio_buses()
	_build_pause_menu(canvas)
	_load_audio_settings()


func _process(_delta: float) -> void:
	if frisk_progress != 0.0 or pause_panel.visible:
		prompt_label.visible = false
		return
	var hit: Object = ray.get_collider()
	var src: Object = _with_method(hit, "get_prompt")
	if src != null:
		var txt: String = src.get_prompt()
		if _with_method(hit, "force_pass") != null:
			txt += "\n[F] Пропустить (тест)"
		prompt_label.text = txt
		prompt_label.visible = true
	elif _with_method(hit, "force_pass") != null:
		prompt_label.text = "[F] Пропустить (тест)"
		prompt_label.visible = true
	else:
		prompt_label.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_toggle_pause_menu()
		return
	if pause_panel.visible:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENS)
		head.rotate_x(-event.relative.y * MOUSE_SENS)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))
	elif event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if event.pressed and held_body == null and ray.is_colliding():
					var col: Object = ray.get_collider()
					if col is RigidBody3D:
						held_body = col
						if "is_grabbed" in held_body:
							held_body.is_grabbed = true
				elif not event.pressed:
					if held_body != null and "is_grabbed" in held_body:
						held_body.is_grabbed = false
					held_body = null
			MOUSE_BUTTON_RIGHT:
				if event.pressed and held_body != null:
					if "is_grabbed" in held_body:
						held_body.is_grabbed = false
					if held_body.has_method("stun"):
						held_body.stun(3.0)
					held_body.linear_velocity = -head.global_transform.basis.z * 22.0
					held_body = null


func _with_method(target: Object, method: String) -> Object:
	if target != null and target.has_method(method):
		return target
	var node: Node = target as Node
	for _i in 3:
		if node == null:
			break
		if node.has_method(method):
			return node
		node = node.get_parent()
	return null


func _physics_process(delta: float) -> void:
	if held_body != null:
		held_body.linear_velocity = (hold_point.global_position - held_body.global_position) * 15.0

	if pause_panel.visible:
		return

	var aim: Object = ray.get_collider()
	var e_now := Input.is_physical_key_pressed(KEY_E)
	if e_now and not _e_prev:
		var door: Object = _with_method(aim, "interact")
		if door != null:
			door.interact()
	_e_prev = e_now
	var r_now := Input.is_physical_key_pressed(KEY_R)
	if r_now and not _r_prev:
		var bolt: Object = _with_method(aim, "toggle_bolt")
		if bolt != null:
			bolt.toggle_bolt()
	_r_prev = r_now
	var f_now: bool = Input.is_physical_key_pressed(KEY_F)
	if f_now and not _f_prev:
		var npc_target: Object = _with_method(aim, "force_pass")
		if npc_target != null:
			npc_target.force_pass()
	_f_prev = f_now

	if _waiting_e_release:
		if not Input.is_physical_key_pressed(KEY_E):
			_waiting_e_release = false
	elif Input.is_physical_key_pressed(KEY_E):
		var hit: Object = aim
		if hit != null and hit.has_method("complete_frisk"):
			if "is_frisked" in hit and hit.is_frisked:
				var txt := "Уже обыскан!"
				var item: Dictionary = ClubData.ITEMS.get(hit.item_id, {})
				if item.get("illegal", false):
					txt += " (" + item["name"] + ")"
				frisk_label.text = txt
				frisk_label.visible = true
				frisk_progress = 0.0
			else:
				frisk_progress += delta
				if frisk_progress >= 1.5:
					hit.complete_frisk()
					frisk_progress = 0.0
					_waiting_e_release = true
					frisk_label.visible = false
				else:
					frisk_label.text = "Шмонаем... " + str(int(frisk_progress / 1.5 * 100)) + "%"
					frisk_label.visible = true
		else:
			frisk_progress = 0.0
			frisk_label.visible = false
	else:
		frisk_progress = 0.0
		frisk_label.visible = false

	if not is_on_floor():
		velocity += get_gravity() * delta

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var dir_x := 0.0
	var dir_y := 0.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_action_pressed("ui_up"):
		dir_y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_action_pressed("ui_down"):
		dir_y += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_action_pressed("ui_left"):
		dir_x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_action_pressed("ui_right"):
		dir_x += 1.0
	var input_dir := Vector2(dir_x, dir_y).limit_length(1.0)
	var spd := SPEED
	if Input.is_physical_key_pressed(KEY_SHIFT):
		spd = 8.5
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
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


func _setup_mirror_body() -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		cam.cull_mask &= ~(1 << 1)

	var body_mesh: MeshInstance3D = MeshInstance3D.new()
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = 0.32
	capsule.height = 1.75
	body_mesh.mesh = capsule
	body_mesh.position = Vector3(0.0, 0.9, 0.0)
	body_mesh.layers = 2

	var jacket_mat: StandardMaterial3D = StandardMaterial3D.new()
	jacket_mat.albedo_color = Color(0.12, 0.12, 0.14)
	body_mesh.material_override = jacket_mat
	add_child(body_mesh)


func _setup_audio_buses() -> void:
	if AudioServer.get_bus_index("Music") == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.get_bus_count() - 1, "Music")
	if AudioServer.get_bus_index("SFX") == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.get_bus_count() - 1, "SFX")


func _build_pause_menu(canvas: CanvasLayer) -> void:
	pause_panel = PanelContainer.new()
	pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause_panel.custom_minimum_size = Vector2(360, 220)
	pause_panel.visible = false
	canvas.add_child(pause_panel)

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
	pause_panel.visible = show_menu
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if show_menu else Input.MOUSE_MODE_CAPTURED


func _on_music_volume_changed(val: float) -> void:
	var idx: int = AudioServer.get_bus_index("Music")
	if idx != -1:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(val, 0.0001)))
		AudioServer.set_bus_mute(idx, val <= 0.01)
	_save_audio_settings()


func _on_sfx_volume_changed(val: float) -> void:
	var sfx_idx: int = AudioServer.get_bus_index("SFX")
	var db: float = linear_to_db(maxf(val, 0.0001))
	if sfx_idx != -1:
		AudioServer.set_bus_volume_db(sfx_idx, db)
		AudioServer.set_bus_mute(sfx_idx, val <= 0.01)
	_save_audio_settings()


func _save_audio_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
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
