class_name PassportData
extends RefCounted

const SHOW_LINES: Array = [
	"Вот, держи, только не мни",
	"Паспорт, как положено",
	"Смотри, всё чисто, начальник",
	"Пожалуйста, проверяй",
]

const FIRST_NAMES_M: Array = ["Сергей", "Андрей", "Дмитрий", "Алексей", "Игорь", "Владимир", "Максим", "Олег"]
const FIRST_NAMES_F: Array = ["Елена", "Ольга", "Наталья", "Татьяна", "Ирина", "Светлана", "Марина", "Анна"]
const LAST_NAMES: Array = ["Иванов", "Петров", "Сидоров", "Кузнецов", "Смирнов", "Волков", "Козлов", "Морозов"]
const REG_CITIES: Array = ["г. Москва (Местный)", "г. Люберцы", "г. Подольск", "г. Химки", "г. Мытищи", "г. Тверь", "г. Рязань"]

static func generate(is_female: bool) -> Dictionary:
	var first: String = FIRST_NAMES_F[randi() % FIRST_NAMES_F.size()] if is_female else FIRST_NAMES_M[randi() % FIRST_NAMES_M.size()]
	var last: String = LAST_NAMES[randi() % LAST_NAMES.size()]
	if is_female:
		last += "а"
	var age: int = randi_range(15, 34)
	var city: String = REG_CITIES[0] if randf() < 0.6 else REG_CITIES[randi() % REG_CITIES.size()]
	return {
		"full_name": last + " " + first,
		"birth_year": 1995 - age,
		"city": city,
		"is_female": is_female,
		"has_passport": randf() < 0.8,
		"fake_photo": randf() < 0.15,
	}