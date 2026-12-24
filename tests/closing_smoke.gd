extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world: Node = preload("res://scenes/world.tscn").instantiate()
	world.get_node("AudioStreamPlayer").autoplay = false
	world.get_node("CaptureStreamToText").recording = false
	root.add_child(world)
	current_scene = world
	var shift: Node = world.shift
	var player: CharacterBody3D = world.get_node("Player")
	assert(shift.rule_label.text.begins_with("21:00"))
	assert("res://" not in shift.rule_label.text)
	player.hud._toggle_pause_menu()
	player.hud._toggle_options()
	assert(player.hud.options.visible and not player.hud.actions.visible)
	player.hud._toggle_options()
	assert(player.hud.actions.visible and not player.hud.options.visible)
	player.hud._toggle_pause_menu()
	var spawn: Node = world.get_node("NpcSpawner")
	spawn.set_process(false)
	for pos: Vector3 in [Vector3(2,1,24),Vector3(9,1,4),Vector3(0,1,12)]:
		spawn._spawn_npc()
		var n: Node3D = get_nodes_in_group("npc").back()
		n._leave_queue()
		n._set_state(n.State.DANCING)
		n.global_position = pos
		if pos.x == 9:
			var stall: Node3D = get_first_node_in_group("toilet_stall")
			stall.reserve(n)
			n.go_to_toilet(stall)
			stall.on_guest_arrived(n)
		elif pos.z == 12:
			n.wallet = 3000
			n.position = Vector3(6.6,1,13.2)
			world.bar.request(n)
			world.bar.serve(n,world.bar.jobs[n],0.1)
			assert(n.seated)
	shift.remaining = 0.01
	shift._process(0.1)
	assert(shift.closing and not shift.career.rest)
	for frame: int in 2000:
		await physics_frame
		if not shift.active:
			break
	assert(shift.career.rest and not world.office.visible)
	assert(player.position.x > -5)
	for station: String in ["terminal","sofa"]:
		var item: Node3D = get_first_node_in_group(station)
		player.position = item.global_position + Vector3(0,0,1.4)
		player.position.y = 1
		for frame: int in 15:
			await physics_frame
		player.get_node("Head").look_at(item.global_position)
		player.ray.force_raycast_update()
		assert(player.ray.get_collider().is_in_group(station))
		Input.action_press("interact")
		await physics_frame
		await physics_frame
		Input.action_release("interact")
		if station == "terminal":
			assert(world.office.visible and not shift.active)
			world.office.play()
	assert(shift.active and shift.career.day == 1)
	print("CLOSING OK")
	quit()
