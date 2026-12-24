extends Node3D

func _ready() -> void:
	$NpcSpawner.npc_spawned.connect(_on_npc_spawned)
	$ShiftManager.shift_ended.connect($NpcSpawner.stop_spawning)

func _on_npc_spawned(npc: Node3D) -> void:
	npc.entered_club.connect($ShiftManager.on_npc_entered)
	npc.thrown_out.connect($ShiftManager.on_npc_thrown_out)
	npc.bribe_taken.connect($ShiftManager.on_bribe_taken)
