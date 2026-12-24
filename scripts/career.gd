extends RefCounted

const DAYS: Array[String] = ["Пн","Вт","Ср","Чт","Пт","Сб","Вс"]
const EVENTS: Array[String] = ["Разминка","Контрабанда","Студенты","Милиция","Аншлаг","Дебоширы","VIP-вечер"]
const FLOW: Array[int] = [20,22,25,28,38,45,32]
const QUOTAS: Array[int] = [55000,65000,77000,90000,105000,120000]
const GOODS: Dictionary = {
	"ads":["Афиши · +15% гостей",5000],
	"menu":["Ассортимент · +25% цены",8000],
	"sound":["Акустика · +50 ₽ за вход",12000],
	"camera":["Камеры · тревоги в зале",15000],
	"scan":["Металлодетектор · быстрый обыск",20000],
	"vip":["VIP-зона · билеты по 1500 ₽",35000],
	"guard":["Охранник · гасит конфликты",45000],
	"space":["Расширение · +30% мест",70000],
	"seats":["Два барных стула",6000],
	"fridge":["Холодильник · подача быстрее",9500],
	"premium":["Премиальная карта напитков",14000],
	"staff":["Второй бармен",18000]
}
const GEAR: Dictionary = {
	"light":["Фонарик · свет при досмотре",500],
	"radio":["Рация · сообщения о ЧП",1000],
	"bat":["Дубинка · сильнее бросок",1500],
	"spray":["Баллончик · дольше оглушение",2000],
	"shock":["Шокер · обезвредить при захвате",4000],
	"vest":["Жилет · защита от толчков",6000]
}
var week: int = 1
var day: int = 0
var cash: int = 1000
var crew: int = 1
var pockets: Array = [0,0,0,0]
var gear: Array = [[],[],[],[]]
var upgrades: Array = []
var checkpoint: Dictionary = {}
var receipt: String = ""
var rest: bool = false
var schedule: Array = []
const ORIGINAL: String = "user://uboyny_career.cfg"
var save_path: String = ORIGINAL

func snapshot() -> Dictionary:
	return {"week":week,"day":day,"cash":cash,"crew":crew,"pockets":pockets,"gear":gear,"upgrades":upgrades,"schedule":schedule}.duplicate(true)

func restore(data: Dictionary) -> void:
	week = data.week
	day = data.day
	cash = data.cash
	crew = data.crew
	pockets = data.pockets.duplicate()
	gear = data.gear.duplicate(true)
	upgrades = data.upgrades.duplicate()
	schedule = data.schedule.duplicate()

func monday() -> void:
	day = 0
	schedule = [0,1,2,3,4,5,6]
	if week > 1:
		var mid: Array = [1,2,3]
		mid.shuffle()
		for i: int in 3:
			schedule[i+1] = mid[i]
	checkpoint = snapshot()

static func saves() -> Array[String]:
	var paths: Array[String] = []
	for file: String in DirAccess.get_files_at("user://"):
		if (file.begins_with("uboyny_career_") or file == "uboyny_career.cfg") and file.ends_with(".cfg"):
			paths.append("user://"+file)
	paths.sort_custom(func(a: String,b: String) -> bool: return FileAccess.get_modified_time(a) > FileAccess.get_modified_time(b))
	return paths

func new_game() -> void:
	if not save_path.is_empty():
		save_path = "user://uboyny_career_%d.cfg" % int(Time.get_unix_time_from_system()*1000)
	monday()

func load_game() -> bool:
	var cfg: ConfigFile = ConfigFile.new()
	if not save_path.is_empty() and cfg.load(save_path) == OK and cfg.get_value("game","version",0) == 1:
		restore(cfg.get_value("game","current"))
		checkpoint = cfg.get_value("game","monday")
		rest = cfg.get_value("game","rest")
		receipt = cfg.get_value("game","receipt")
		return true
	monday()
	return false

func save_game() -> void:
	if save_path.is_empty():
		return
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("game","version",1)
	cfg.set_value("game","current",snapshot())
	cfg.set_value("game","monday",checkpoint)
	cfg.set_value("game","receipt",receipt)
	cfg.set_value("game","rest",rest)
	if cfg.save(save_path) != OK:
		push_error("Не удалось сохранить карьеру")

func bar_markup() -> float:
	# На поздних неделях престиж даёт способ покрыть растущую квоту.
	return 1.0 + 0.12 * mini(maxi(week-2,0),floori(upgrades.size()/3.0))

func rank_name() -> String:
	var names: Array[String] = ["Подвальная дискотека","Районный клуб","Популярный клуб","Элитный клуб","Легенда города"]
	return names[mini(4,floori(upgrades.size()/3.0))]

func quota() -> int:
	var base: int = QUOTAS[mini(week,6)-1]
	if week > 6:
		base += roundi(40000.0 * (1.0 - pow(0.87,week-6)))
	return roundi(base * float([0.65,1.0,1.35,1.7][crew-1]))

func traffic() -> int:
	return roundi(FLOW[day] * float([0.7,1.0,1.4,1.8][crew-1]) * (1.15 if "ads" in upgrades else 1.0))

func buy(key: String, slot: int) -> bool:
	if not rest or slot < 0 or slot >= crew:
		return false
	if GOODS.has(key) and key not in upgrades and cash >= GOODS[key][1]:
		cash -= int(GOODS[key][1])
		upgrades.append(key)
	elif GEAR.has(key) and key not in gear[slot] and pockets[slot] >= GEAR[key][1]:
		pockets[slot] -= int(GEAR[key][1])
		gear[slot].append(key)
	else:
		return false
	save_game()
	return true

func finish(summary: String) -> void:
	if rest:
		return
	rest = true
	receipt = "НЕДЕЛЯ %d   /   %s     •     Касса %d из %d ₽\n%s" % [week,DAYS[day],cash,quota(),summary]
	for i: int in crew:
		pockets[i] += 400
	receipt += "\nЗарплата каждому 400 ₽"
	if day < 6:
		day += 1
	elif cash >= quota():
		cash -= quota()
		for i: int in crew:
			pockets[i] += 2000
		receipt += "   •   План сдан! Премия 2000 ₽ каждому"
		week += 1
		monday()
	else:
		restore(checkpoint)
		monday()
		receipt += "\nУвольнение. Восстановлен понедельник этой недели."
	save_game()
