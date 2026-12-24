extends SceneTree

const Career = preload("res://scripts/career.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var c: Career = Career.new()
	c.save_path = "user://career_test_%d.cfg" % OS.get_process_id()
	c.crew = 2
	c.cash = 10000
	c.monday()
	assert(c.quota() == 55000 and c.traffic() == 20)
	c.finish("test")
	var bought: bool = c.buy("ads",0)
	assert(bought and c.cash == 5000)
	c.rest = false
	c.finish("test")
	bought = c.buy("light",1)
	assert(bought and c.pockets[1] == 300)
	c.load_game()
	assert("light" in c.gear[1] and c.day == 2 and c.rest)
	for i: int in 5:
		c.rest = false
		c.finish("test")
	assert(c.week == 1 and c.day == 0 and c.cash == 10000 and c.upgrades.is_empty() and c.gear[1].is_empty())
	c.cash = 60000
	for i: int in 7:
		c.rest = false
		c.finish("test")
	assert(c.week == 2 and c.cash == 5000 and c.pockets[1] == 4800)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(c.save_path))
	var world: Node = preload("res://scenes/world.tscn").instantiate()
	world.get_node("AudioStreamPlayer").autoplay = false
	world.get_node("CaptureStreamToText").recording = false
	root.add_child(world)
	await process_frame
	var sp: Node = world.get_node("NpcSpawner")
	sp._spawn_npc()
	var n: Node3D = sp.line.waiting[0]
	n._leave_queue()
	n._set_state(n.State.DANCING)
	n.passport_data.birth_year = 1970
	n.wallet = 1500
	n.position = Vector3(6.6,1,13.2)
	world.bar.request(n)
	var cost: int = world.bar.price(world.bar.jobs[n].drink)
	for i: int in 180:
		world.bar._physics_process(0.1)
	assert(world.bar.jobs.is_empty() and not n.freeze and not n.seated)
	assert(n.wallet == 1500-cost and world.shift.money == 1000+cost)
	n.passport_data.birth_year = 1980
	n._set_state(n.State.DANCING)
	world.bar.request(n)
	assert(world.bar.jobs[n].drink <= 1)
	world.bar.cancel(n)
	world.shift._process(361)
	assert(world.shift.career.rest and world.office.visible)
	await process_frame
	world.network.next_day()
	await process_frame
	assert(world.shift.active and world.shift.career.day == 1 and sp.line.available())
	print("CAREER OK")
	quit()
