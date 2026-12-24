extends RefCounted

var guest: RigidBody3D

func _init(body: RigidBody3D) -> void:
	guest = body

const State = preload("res://scripts/npc/state_machine.gd").State

func speak(phrase: String) -> void:
	guest.get_node("Label3D").text = phrase
	guest.animation._talk_timer = clamp(phrase.length() * 0.08, 0.6, 3.0)
	DisplayServer.tts_stop()
	var voices: PackedStringArray = DisplayServer.tts_get_voices_for_language("ru")
	if voices.is_empty():
		for voice: Dictionary in DisplayServer.tts_get_voices():
			voices.append(str(voice["id"]))
	if voices.is_empty():
		return
	var player: Node3D = guest.get_parent().get_node_or_null("Player")
	var vol: int = 100
	if player != null:
		var pz: float = player.global_position.z
		var nz: float = guest.global_position.z
		var same_zone: bool = (pz < -4.0 and nz < -4.0) or (pz >= -4.0 and pz <= 2.0 and nz >= -4.0 and nz <= 2.0) or (pz > 2.0 and nz > 2.0)
		if same_zone:
			vol = clamp(int(100.0 - guest.global_position.distance_to(player.global_position) * 6.0), 30, 100)
		else:
			var door_group: String = "door_street" if (pz < -4.0 or nz < -4.0) else "door_hall"
			var door: Node = guest.get_tree().get_first_node_in_group(door_group)
			vol = 50 if (door != null and door.is_open) else 10
	var voice_id: String = voices[0]
	var p0: float = guest.profile.pitch
	var p1: float = guest.profile.rate
	if guest.is_female:
		p0 += 0.35
		p1 += 0.25
	DisplayServer.tts_speak(phrase, voice_id, vol, p0, p1)

func react_to_voice(phrase: String) -> void:
	if not guest.can_respond() or guest._pass_after_gate or guest._has_entered_club:
		return
	phrase = phrase.to_lower()
	if not guest.bribe_accepted and guest._is_illegal() and guest.is_frisked and _contains(phrase, ["давай", "гони", "бабки", "деньги", "договорились", "взятк"]):
		var price: int = guest.bribe_price()
		if guest.wallet < guest.fee + price:
			speak("На билет тогда не хватит!")
			return
		if not guest._approve_entry() or not guest.try_pay(price):
			return
		guest.bribe_slot = guest.shift.actor
		guest.bribe_accepted = true
		guest.bribe_taken.emit(price)
		speak(ClubData.BRIBE_LINE)
	elif _contains(phrase, ["выйди", "вон", "уходи", "пошел", "пошёл", "вали", "нахуй", "бля"]):
		guest.is_inside_vestibule = false
		if guest.minor() or guest._is_illegal() or guest.archetype == guest.shift.forbidden_archetype:
			guest.refused = true
		if guest.state != State.ANGRY and randf() < guest.profile.aggression:
			guest._set_state(State.ANGRY)
			guest._leave_queue()
			speak(ClubData.line(guest.profile.angry_lines))
		else:
			guest._set_state(State.LEAVING)
			guest._leave_queue()
			speak(ClubData.line(guest.profile.leave_lines))
	elif _contains(phrase, ["паспорт", "документы", "возраст", "лет"]):
		guest.request_passport()
	elif guest.state == State.ENTERING and not guest.is_inside_vestibule and _contains(phrase, ["проход", "заход", "можно", "давай", "пускай", "вперёд", "вперед", "тамбур"]):
		if not guest.movement._gate_open():
			speak(ClubData.GATE_CLOSED_LINE)
		elif not guest._reserve_slot():
			speak("Тамбур битком, начальник, подожду!")
		else:
			guest._set_state(State.TAMBOUR)
			guest._leave_queue()
			speak(ClubData.PASS_LINES[0])
	elif (guest.state == State.TAMBOUR or guest.state == State.ANGRY or guest.is_inside_vestibule) and guest.global_position.z > -3.5 and _contains(phrase, ["зал", "танцпол", "заход", "проход", "можно", "давай"]):
		var cooled: bool = guest.state == State.ANGRY
		guest.is_inside_vestibule = false
		guest._set_state(State.PASSED)
		speak(ClubData.PASS_LINES[1] if cooled else ClubData.PASS_LINES[0])

func _contains(phrase: String, words: Array) -> bool:
	for w: String in words:
		if w in phrase:
			return true
	return false
