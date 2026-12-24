extends Node

var money: int = 1000
var forbidden_archetype: int = 0

@onready var rule_label: Label = $"../CanvasLayer/RuleLabel"
@onready var money_label: Label = $"../CanvasLayer/MoneyLabel"


func _ready() -> void:
	forbidden_archetype = randi() % 3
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
	money += amount
	print("[CASH] Причина: ", reason, " | Баланс: ", money)
	_update_ui()


func _update_ui() -> void:
	rule_label.text = "ПРАВИЛО СМЕНЫ: НЕ ПУСКАТЬ " + ClubData.RULE_NAMES[forbidden_archetype]
	money_label.text = "Касса: " + str(money) + " руб."
