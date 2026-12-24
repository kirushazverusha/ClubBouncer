extends SceneTree

const Authority = preload("res://scripts/game_authority.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene: PackedScene = load("res://scenes/world.tscn")
	var world: Node = scene.instantiate()
	world.get_node("AudioStreamPlayer").autoplay = false
	world.get_node("CaptureStreamToText").recording = false
	root.add_child(world)
	await process_frame
	var sp: Node = world.get_node("NpcSpawner")
	var commands: Authority = world.get_node("GameAuthority")
	assert(world.get_node("ClubEnvironment/Hall").get_child_count() > 0)
	assert(world.get_node("ClubEnvironment/Office").get_child_count() > 0)
	assert(ClubData.ITEMS.size() == 9 and ClubData.ARCHETYPES.size() == 3)
	for action: String in ["move_left", "move_right", "move_forward", "move_back", "run", "jump", "passport", "grab", "throw_body", "interact", "bolt", "force_pass", "pause_menu"]:
		assert(InputMap.has_action(action) and not InputMap.action_get_events(action).is_empty())
	var shift: Node = world.get_node("ShiftManager")
	var player: Node = world.get_node("Player")
	for i: int in 5:
		sp._spawn_npc()
	assert(sp.line.waiting.size() == 4)
	var guest: Node3D = sp.line.waiting[0]
	player.open_passport_ui(guest, guest.passport_data)
	assert(not player.can_interact())
	guest.queue_free()
	player.hud._process(0.0)
	assert(player.can_interact())
	await process_frame
	assert(sp.line.waiting.size() == 3)
	guest = sp.line.waiting[0]
	guest.item_id = "kastet"
	guest.is_frisked = true
	commands.set_multiplayer_authority(2)
	commands.submit(Authority.Action.VOICE, guest, "бабки")
	assert(shift.money == 1000)
	commands.set_multiplayer_authority(1)
	player.global_position = Vector3(0, 1.5, -8)
	player.ray.enabled = false
	var voice: Node = world.get_node("VoiceManager")
	voice._on_transcribed(false, "бабки")
	assert(shift.money == 1000)
	voice._on_transcribed(true, "бабки")
	assert(shift.money == 1500)
	player.ray.enabled = true
	guest.react_to_voice("бабки")
	assert(shift.money == 1500)
	assert(sp.line.waiting.size() == 2)
	var second: Node3D = sp.line.waiting[0]
	commands.submit(Authority.Action.PASS, second)
	assert(sp.line.occupied() == 2 and guest.tambour_slot != second.tambour_slot)
	guest = sp.line.waiting[0]
	guest.force_pass()
	assert(sp.line.waiting.size() == 1)
	player.held_body = guest
	var grabbed: bool = commands.grab(guest)
	assert(grabbed)
	player.hud._toggle_pause_menu()
	assert(paused and not guest.is_grabbed)
	player.hud._toggle_pause_menu()
	assert(not paused and sp.line.waiting.is_empty())
	grabbed = commands.grab(guest)
	assert(grabbed)
	commands.release(guest, Vector3.FORWARD)
	assert(guest.stun_timer > 0.0)
	assert(not guest.can_respond())
	second.queue_free()
	await process_frame
	assert(sp.line.occupied() == 1)
	sp._spawn_npc()
	shift.end_shift()
	assert(sp.line.occupied() == 0)
	shift.on_bribe_taken(500)
	sp._spawn_npc()
	assert(shift.money == 1500 and sp.line.waiting.is_empty())
	await process_frame
	world.queue_free()
	await process_frame
	print("AUDIT OK")
	quit()
