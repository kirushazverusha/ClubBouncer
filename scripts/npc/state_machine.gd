extends RefCounted

var guest: RigidBody3D

func _init(body: RigidBody3D) -> void:
	guest = body

enum State { ENTERING, TAMBOUR, PASSED, DANCING, ANGRY, LEAVING, TOILET, BACKYARD, BAR }

func tick(delta: float) -> void:
	if guest.in_toilet:
		guest.linear_velocity.x = 0.0
		guest.linear_velocity.z = 0.0
		return
	# Флаг тамбура ставим только внутри тамбура (X ±3.3, Z -3.2..2.0), а не всему залу
	if guest.state in [State.ENTERING, State.TAMBOUR] and not guest.is_grabbed and guest.stun_timer <= 0.0 and not guest.is_inside_vestibule and guest.global_position.z > -3.2 and guest.global_position.z < 2.0 and abs(guest.global_position.x) < 3.3:
		guest._leave_queue()
		if guest.state == State.ENTERING:
			if not guest._reserve_slot():
				_set_state(State.LEAVING)
				return
			_set_state(State.TAMBOUR)
		guest.is_inside_vestibule = true
		if guest._pass_after_gate:
			guest._pass_after_gate = false
			guest.is_inside_vestibule = false
			_set_state(State.PASSED)


	if guest.stun_timer > 0.0:
		guest.stun_timer -= delta
	elif not guest.is_grabbed:
		match guest.state:
			State.ENTERING:
				var enter_target: Vector3 = guest.tambour_slot if guest.is_inside_vestibule else guest.queue_target
				if guest.global_position.distance_to(enter_target) < 0.45:
					guest.linear_velocity.x = 0.0
					guest.linear_velocity.z = 0.0
				else:
					guest.movement._move_to(enter_target, 2.0)
			State.TAMBOUR:
				if guest.is_inside_vestibule:
					if guest.global_position.distance_to(guest.tambour_slot) < 0.45:
						guest.linear_velocity.x = 0.0
						guest.linear_velocity.z = 0.0
					else:
						guest.movement._move_to(guest.tambour_slot, 2.0)
				else:
					# Строго по оси X=0 через дверь: точка перед дверью, затем за ней
					var target: Vector3 = Vector3(0, 1.0, -4.5)
					var stop_at_target: bool = false
					if guest.global_position.x >= 1.6:
						if guest.global_position.z < -6.1:
							target = Vector3(2.88, 1.0, -5.8)
						elif guest.movement._gate_open():
							target = Vector3(1.0, 1.0, -5.8)
						else:
							target = Vector3(2.88, 1.0, -5.8)
							stop_at_target = true
					elif guest.global_position.z >= -4.5:
						target = Vector3(0, 1.0, -2.9)
					if guest.movement._auto_door("door_street", Vector3(0, 1, -4.0)) or (stop_at_target and guest.global_position.distance_to(target) < 0.45):
						guest.linear_velocity.x = 0.0
						guest.linear_velocity.z = 0.0
					else:
						guest.movement._move_to(target, 2.0)
			State.BAR:
				return
			State.PASSED:
				if guest.shift.inside() >= guest.shift.capacity() or guest.shift.floor_full():
					guest.speak("Мест нет!")
					_set_state(State.LEAVING)
					return
				if guest.movement._auto_door("door_hall", Vector3(0, 1, 2.0)):
					guest.linear_velocity.x = 0.0
					guest.linear_velocity.z = 0.0
				else:
					# Строго по оси X=0: точка перед дверью зала, затем за ней
					var wp: Vector3 = guest.dance_spot
					if guest.global_position.z < 1.4:
						wp = Vector3(0, 1.0, 1.4)
					elif guest.global_position.z < 2.7:
						wp = Vector3(0, 1.0, 2.7)
					guest.movement._move_to(wp, 3.0)
				if guest.global_position.z >= 2.4 and not guest._has_entered_club:
					if not guest.try_pay(guest.fee):
						guest.speak("Не хватает на вход, я домой.")
						_set_state(State.LEAVING)
						return
					if guest.fee >= 1500 and guest.shift.has_upgrade("vip"):
						guest.dance_spot = Vector3(-4.45,1,randf_range(17.2,18.9))
					guest._has_entered_club = true
					guest.is_inside_vestibule = false
					print("[NPC] Прошёл на танцпол | Позиция: ", guest.global_position)
					guest.entered_club.emit(guest.archetype, guest._is_illegal(), guest.bribe_accepted)
					_set_state(State.DANCING)
			State.DANCING:
				if guest.global_position.distance_to(guest.dance_spot) > 0.8:
					guest.movement._move_to(guest.dance_spot, 2.2)
				else:
					guest.linear_velocity.x = 0.0
					guest.linear_velocity.z = 0.0
					guest._dance_phase += delta * 6.0
					if int(guest._dance_phase) % 25 == 0 and randf() < 0.02:
						guest.dance_spot = Vector3(randf_range(-4.0, 4.0), 1.0, randf_range(6.5, 14.5))
					guest._smoke_timer -= delta
					if guest._smoke_timer <= 0.0:
						guest._smoke_timer = randf_range(15.0, 20.0)
						if randf() < 0.25 and guest.movement._backyard_count() < 3:
							guest.movement._go_backyard()
			State.BACKYARD:
				if not guest._yard_path.is_empty():
					var d: Node = guest.get_tree().get_first_node_in_group("door_backyard")
					if d != null and d.is_bolted:
						_set_state(State.DANCING)
					else:
						guest.movement._auto_door_back()
						if guest.global_position.distance_to(guest._yard_path[0]) < 0.5:
							guest._yard_path.pop_front()
						else:
							guest.movement._move_to(guest._yard_path[0], 2.2)
				elif guest._yard_timer > 0.0:
					guest.linear_velocity.x = 0.0
					guest.linear_velocity.z = 0.0
					guest._yard_timer -= delta
					guest._yard_chat_timer -= delta
					if guest._yard_chat_timer <= 0.0:
						guest._yard_chat_timer = randf_range(3.0, 5.0)
						guest.speak(ClubData.line(guest.profile.greetings))
					if guest._yard_timer <= 0.0:
						guest._yard_path.assign([Vector3(3.6, 1.0, 20.8), Vector3(3.6, 1.0, 19.0)])
				else:
					_set_state(State.DANCING)
			State.TOILET:
				guest.movement._walk_to_toilet()
			State.ANGRY:
				if guest.drunk >= 4 and guest.conflict > 0:
					guest.linear_velocity = Vector3.ZERO
				elif not guest._toilet_path.is_empty():
					guest.movement._open_toilet_doors()
					if guest.global_position.distance_to(guest._toilet_path[0]) < 0.6:
						guest._toilet_path.pop_front()
					else:
						guest.movement._move_to(guest._toilet_path[0], 4.5)
				else:
					guest.movement._move_to(Vector3(0, 1, 0.5), 4.5)
			State.LEAVING:
				if not guest.exit_path.is_empty():
					var waypoint: Vector3 = guest.exit_path.front()
					if guest.global_position.distance_to(waypoint) < 0.48:
						guest.exit_path.pop_front()
					else:
						guest.movement._move_to(waypoint,3.0)
				elif guest.global_position.z > 1.0:
					var hall: Node = guest.get_tree().get_first_node_in_group("door_hall")
					if hall != null and guest.global_position.z < 4:
						hall.open()
					var align: bool = guest.global_position.z > 3.3 or (guest.global_position.z > 2.2 and absf(guest.global_position.x) > 0.22)
					guest.movement._move_to(Vector3(0,1,3.0 if align else 0.6),3.0)
				elif guest.global_position.x > 2.4 and guest.global_position.z < -5.0:
					# Возвращаемся по внешней стороне ограждения, не навстречу очереди.
					var back_z: float = guest.global_position.z if guest.global_position.x < 3.5 else -18.5
					guest.movement._move_to(Vector3(3.62, 1, back_z), 3.0)
				elif guest.global_position.z > -5.0:
					var street: Node = guest.get_tree().get_first_node_in_group("door_street")
					if street != null and guest.global_position.z < -2.5:
						street.open()
					var center: bool = guest.global_position.z > -3.9 and absf(guest.global_position.x) > 0.22
					guest.movement._move_to(Vector3(0,1,-3.1 if center else -5.2),3.0)
				else:
					guest.movement._move_to(Vector3(0, 1, -18.5), 3.0)

	var far_out: bool = guest.global_position.y < -1.5 or guest.global_position.z < -16.5 or (guest.global_position.z < -4.0 and (guest.global_position.x < -5.0 or guest.global_position.x > 5.0))
	if guest.stun_timer > 0.0 and far_out and (not guest._has_entered_club or guest.is_toilet_violator or guest.drunk >= 3):
		print("[NPC] Выброшен на улицу | Позиция: ", guest.global_position)
		guest.thrown_out.emit(guest.archetype, guest._is_illegal(), guest.is_toilet_violator or guest.drunk >= 3)
		guest.queue_free()
	elif guest.state == State.LEAVING and not guest.is_grabbed and guest.global_position.z < -16.5:
		guest.queue_free()
	elif guest.global_position.y < -10.0:
		guest.queue_free()

func _set_state(new_state: State) -> void:
	if guest.state == State.TAMBOUR and new_state != State.TAMBOUR and is_instance_valid(guest.line_manager):
		guest.line_manager.release(guest)
	if guest.state == State.LEAVING and new_state == State.LEAVING:
		return
	if new_state == State.LEAVING and guest.refused and not guest._has_entered_club:
		guest.shift.reward(guest)
	guest.state = new_state
	print("[NPC] Смена состояния: ", State.keys()[guest.state], " | Позиция: ", guest.global_position)
