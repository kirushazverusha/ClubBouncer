extends Node

signal shift_ended

var active: bool = true
var money: int = 1000
var forbidden_archetype: int = 0

@onready var rule_label: Label = $"../CanvasLayer/RuleLabel"
@onready var money_label: Label = $"../CanvasLayer/MoneyLabel"


func _ready() -> void:
	if is_multiplayer_authority():
		forbidden_archetype = randi() % ClubData.ARCHETYPES.size()
	_update_ui()


func on_npc_entered(arch: int, has_contraband: bool, was_bribed: bool) -> void:
	if was_bribed:
		if randf() < 0.4:
			_change(-1200, "СПАЛИЛИ ВЗЯТКУ! Штраф")
		else:
			print("[CASH] Причина: Взятка прокатила | Баланс: ", money)
	elif arch == forbidden_archetype or has_contraband:
		_change(-1200, "Пропустил запрещённого")
	else:
		_change(500, "Легальный гость прошёл")


func on_npc_thrown_out(arch: int, has_contraband: bool, is_violator: bool = false) -> void:
	if is_violator:
		_change(500, "Поймал нарушителя в кабинке")
	elif arch == forbidden_archetype or has_contraband:
		_change(600, "Выброшен запрещённый")
	else:
		_change(-800, "ШТРАФ! Выкинул нормального гостя")


func on_bribe_taken(amount: int) -> void:
	_change(amount, "Взятка от гостя")


func _change(amount: int, reason: String) -> void:
	if not is_multiplayer_authority() or not active:
		return
	money += amount
	print("[CASH] Причина: ", reason, " | Баланс: ", money)
	_update_ui()


func _update_ui() -> void:
	rule_label.text = "ПРАВИЛО СМЕНЫ: НЕ ПУСКАТЬ " + ClubData.ARCHETYPES[forbidden_archetype].rule_name
	money_label.text = "Касса: " + str(money) + " руб."


func end_shift() -> void:
	if not is_multiplayer_authority() or not active:
		return
	active = false
	rule_label.text = "СМЕНА ОКОНЧЕНА"
	shift_ended.emit()
