extends Node3D

var _voice_cooldown: float = 0.0
var _last_text: String = ""


func _ready() -> void:
	$NpcSpawner.npc_spawned.connect(_on_npc_spawned)
	$CaptureStreamToText.transcribed_msg.connect(_on_transcribed)
	await get_tree().process_frame
	if not $AudioStreamPlayer.playing:
		$AudioStreamPlayer.play()


func _process(delta: float) -> void:
	_voice_cooldown -= delta


func _on_npc_spawned(npc: Node3D) -> void:
	npc.entered_club.connect($ShiftManager.on_npc_entered)
	npc.thrown_out.connect($ShiftManager.on_npc_thrown_out)
	npc.bribe_taken.connect($ShiftManager.on_bribe_taken)


func _on_transcribed(is_complete: bool, new_text: String) -> void:
	if _voice_cooldown > 0.0:
		return
	var clean := new_text.strip_edges()
	if clean == "" or clean == _last_text:
		return
	var target: Node3D = $NpcSpawner.get_target_npc($Player/Head/RayCast3D)
	if target == null:
		return
	target.react_to_voice(clean)
	_voice_cooldown = 1.2
	if is_complete:
		_last_text = clean
