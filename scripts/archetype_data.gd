extends Resource

@export var rule_name: String
@export_range(0, 1) var aggression: float
@export var pitch: float
@export var rate: float
@export var greetings: PackedStringArray
@export var angry_lines: PackedStringArray
@export var leave_lines: PackedStringArray
@export var passport_lines: PackedStringArray

@export var wallet_min: int = 700
@export var wallet_max: int = 1500
