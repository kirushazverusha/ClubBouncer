extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world: Node = preload("res://scenes/world.tscn").instantiate()
	world.get_node("AudioStreamPlayer").autoplay = false
	world.get_node("CaptureStreamToText").recording = false
	root.add_child(world)
	current_scene = world
	var net: Node = world.network
	world.office.online()
	var server: bool = "--host" in OS.get_cmdline_user_args()
	if server:
		net.host()
	else:
		net.join("127.0.0.1")
	var checked: bool = false
	for frame: int in 900:
		await process_frame
		if server and net.ready_peers.size() == 1 and not net.running:
			net.launch()
			world.shift.career.pockets[1] = 765
		if server and net.avatars.size() == 1:
			if world.shift.active and not get_nodes_in_group("npc").is_empty():
				var guest: Node = get_nodes_in_group("npc")[0]
				if not checked and frame > 70:
					assert(not guest.is_frisked)
					guest.global_position = Vector3(0,1,-1)
					guest.machine.tick(0.016)
					checked = true
				if checked and guest.is_frisked:
					world.shift.end_shift()
					await create_timer(0.45).timeout
					print("HOST OK")
					quit()
					return
		elif not server and net.running:
			if world.shift.career.rest:
				assert(world.shift.career.day == 1 and net.slot == 1)
				print("CLIENT OK")
				quit()
				return
			if net.replicas.size() > 0:
				assert("Карман 765 ₽" in world.shift.money_label.text)
				assert("res://" not in world.shift.rule_label.text)
				var target: Node3D = net.replicas.values()[0]
				net.player.global_position = target.position + Vector3(0,0,2)
				if frame % 10 == 0:
					net.send_action(3,target)
	print("COOP TIMEOUT ",server,net.running,net.slots,net.ready_peers,net.avatars.size(),net.replicas.size(),net.ui.status.text)
	quit(1)
