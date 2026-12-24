extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	seed(1995)
	var world: Node = preload("res://scenes/world.tscn").instantiate()
	world.get_node("AudioStreamPlayer").autoplay = false
	world.get_node("CaptureStreamToText").recording = false
	root.add_child(world)
	world.get_node("Player").position = Vector3(-2,1,-6)
	get_first_node_in_group("queue_gate").interact()
	var line: Node = world.get_node("QueueManager")
	var shift: Node = world.shift
	var rush: bool = "--rush" in OS.get_cmdline_user_args()
	if rush:
		shift.career.crew = 4
		shift.career.day = 5
		shift.event = 5
		shift.career.upgrades = shift.Career.GOODS.keys()
		world.bar.refresh()
	var week: bool = not rush and "--week" in OS.get_cmdline_user_args()
	if week:
		shift.career.crew = 2
		shift.career.monday()
	for d: int in (7 if week else 1):
		var timer: float = 360.0
		while shift.active:
			await physics_frame
			if shift.remaining > timer:
				continue
			timer = shift.remaining-(1.1 if rush else (2.0 if week else 3.0))
			for guest: Node in get_nodes_in_group("npc"):
				if guest.state == guest.State.TAMBOUR and guest.is_inside_vestibule:
					guest.react_to_voice("в зал")
				elif guest.state == guest.State.ANGRY and not guest._has_entered_club:
					guest.react_to_voice("уходи")
			if line.waiting.size() > 0 and line.occupied() < 2:
				var first: Node3D = line.waiting[0]
				if first.position.z > -7:
					if first.minor() or first.archetype == shift.forbidden_archetype or first._is_illegal():
						first.react_to_voice("уходи")
					else:
						first.react_to_voice("заходи")
		print("NIGHT ",shift.career.receipt)
		await process_frame
		assert(shift.admitted > 0 and shift.drinks > 0)
		if week and d < 6:
			world.network.next_day()
	if week:
		assert(shift.career.week == 2)
	else:
		assert(shift.arrivals == (93 if rush else 14))
	print("NIGHT OK")
	quit()
