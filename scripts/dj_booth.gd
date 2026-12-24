extends StaticBody3D

const MUSIC_DIR: String = "res://assets/music/"
const EXTENSIONS: Array = ["mp3", "ogg", "wav"]
const NEXT_WORDS: Array = ["следующ", "смени", "переключи", "другую"]
const PLAY_WORDS: Array = ["поставь", "включи"]

var _player: AudioStreamPlayer3D
var _dj_body: Node3D
var _dj_base_y: float = 0.95
var _dj_arm_l: MeshInstance3D = null
var _dj_arm_r: MeshInstance3D = null
var _label: Label3D
var _playlist: Array[String] = []
var _track_index: int = -1
var _beat: float = 0.0


func _ready() -> void:
	add_to_group("dj_booth")
	_build_collider()
	_build_dj()
	_player = AudioStreamPlayer3D.new()
	if AudioServer.get_bus_index("Music") == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.get_bus_count() - 1, "Music")
	_player.bus = "Music"

	# max_distance больше самой дальней точки клуба (улица/очередь ~35м):
	# иначе за границей Godot глушит плеер и шлёт finished — треки чехардятся и музыки не слышно
	_player.max_distance = 60.0
	_player.unit_size = 20.0
	add_child(_player)
	_player.finished.connect(_on_track_finished)
	if DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().has("--silent-test"):
		_scan_music()
		_play_next()


func _process(delta: float) -> void:
	# Качается в такт биту и крутит пластинки
	_beat += delta * 6.0
	_dj_body.rotation.z = sin(_beat) * 0.06
	_dj_body.position.y = _dj_base_y + abs(sin(_beat * 2.0)) * 0.06
	if _dj_arm_l != null and _dj_arm_r != null:
		_dj_arm_l.rotation.x = -0.9 + sin(_beat * 2.0) * 0.25
		_dj_arm_r.rotation.x = -0.9 + sin(_beat * 2.0 + PI) * 0.25
	# Громкость по зоне игрока: танцпол — 0 дБ, тамбур/улица тише, за закрытыми дверями глухо
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	if cam.global_position.z > 2.0:
		_player.volume_db = -12.0
	else:
		_player.volume_db = -18.0 if _doors_open() else -27.0



func _doors_open() -> bool:
	for g: String in ["door_hall", "door_street"]:
		var d: Node = get_tree().get_first_node_in_group(g)
		if d != null and d.is_open:
			return true
	return false


func _build_collider() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	col.position = Vector3(0, 1.8, 0.9)
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(1.0, 1.6, 0.8)
	col.shape = shape
	add_child(col)


func _build_dj() -> void:
	# Обычный человечек (браток в пиджаке) с наушниками за пультом
	_dj_body = Node3D.new()
	_dj_body.position = Vector3(0, _dj_base_y, 0.9)
	add_child(_dj_body)
	NpcAppearance.apply_random_look(_dj_body, 1, false)
	var vm: Node3D = _dj_body.get_node_or_null("VisualModel")
	if vm != null:
		_dj_arm_l = vm.find_child("Arm_L", true, false) as MeshInstance3D
		_dj_arm_r = vm.find_child("Arm_R", true, false) as MeshInstance3D
		# Наушники: ободок поверх головы и две чашки на ушах
		var dark: StandardMaterial3D = StandardMaterial3D.new()
		dark.albedo_color = Color(0.05, 0.05, 0.06)
		dark.roughness = 0.4
		var band: MeshInstance3D = MeshInstance3D.new()
		var band_mesh: BoxMesh = BoxMesh.new()
		band_mesh.size = Vector3(0.42, 0.06, 0.1)
		band.mesh = band_mesh
		band.position = Vector3(0, 1.77, 0)
		band.material_override = dark
		vm.add_child(band)
		for sx: float in [-0.16, 0.16]:
			var ear: MeshInstance3D = MeshInstance3D.new()
			var ear_mesh: BoxMesh = BoxMesh.new()
			ear_mesh.size = Vector3(0.07, 0.16, 0.16)
			ear.mesh = ear_mesh
			ear.position = Vector3(sx, 1.62, 0)
			ear.material_override = dark
			vm.add_child(ear)
	# Реплики диджея, лицом к танцполу
	_label = Label3D.new()
	_label.position = Vector3(0, 1.2, 0)
	_label.rotation.y = PI
	_label.font_size = 28
	_label.pixel_size = 0.01
	_label.modulate = Color(1.0, 0.85, 0.3)
	_dj_body.add_child(_label)


func _scan_music() -> void:
	_playlist.clear()
	var dir: DirAccess = DirAccess.open(MUSIC_DIR)
	if dir == null:
		return
	for f: String in dir.get_files():
		if f.get_extension().to_lower() in EXTENSIONS:
			_playlist.append(MUSIC_DIR + f)
	_playlist.shuffle()


# Честный рандом: круг из перемешанных треков, по концу круга — новое перемешивание
func _play_next() -> void:
	if _playlist.is_empty():
		return
	_track_index += 1
	if _track_index >= _playlist.size():
		_track_index = 0
		_playlist.shuffle()
	_play_track(_playlist[_track_index])


func _play_track(path: String) -> void:
	var stream: AudioStream = load(path)
	if stream == null:
		return
	_player.stream = stream
	_player.play()
	print("[DJ] Играет трек: ", path.get_file())


func _on_track_finished() -> void:
	_play_next()


func react_to_voice(phrase: String) -> void:
	var p: String = phrase.to_lower()
	for w: String in NEXT_WORDS:
		if p.contains(w):
			_play_next()
			speak("Ща переключу, брат!")
			return
	for w: String in PLAY_WORDS:
		if p.contains(w):
			var found: String = _find_track(p)
			if found != "":
				_play_track(found)
				speak("Принято, ставлю " + found.get_file().get_basename() + "!")
			else:
				speak("Такого трека нет, брат!")
			return


func _find_track(phrase: String) -> String:
	for path: String in _playlist:
		var track_name: String = path.get_file().get_basename().to_lower()
		for word: String in phrase.split(" ", false):
			if word.length() > 3 and track_name.contains(word):
				return path
	return ""


func speak(phrase: String) -> void:
	_label.text = phrase
	DisplayServer.tts_stop()
	var voices: PackedStringArray = DisplayServer.tts_get_voices_for_language("ru")
	if voices.is_empty():
		for voice: Dictionary in DisplayServer.tts_get_voices():
			voices.append(str(voice["id"]))
	if voices.is_empty():
		return
	var cam: Camera3D = get_viewport().get_camera_3d()
	var vol: int = 100
	if cam != null:
		vol = clamp(int(100.0 - global_position.distance_to(cam.global_position) * 6.0), 30, 100)
	DisplayServer.tts_speak(phrase, voices[0], vol, 0.9, 1.0)

func set_night(enabled: bool) -> void:
	_player.stream_paused = not enabled
	set_process(enabled)
