class_name ClubData
extends RefCounted

const ENTRY_FEE: int = 500
const Item: GDScript = preload("res://scripts/item_data.gd")
const ITEMS: Dictionary[String, Item] = {
	"kastet": preload("res://data/items/kastet.tres"),
	"osa": preload("res://data/items/osa.tres"),
	"chekushka": preload("res://data/items/chekushka.tres"),
	"belyashi": preload("res://data/items/belyashi.tres"),
	"kasseta": preload("res://data/items/kasseta.tres"),
	"turbo": preload("res://data/items/turbo.tres"),
	"semechki": preload("res://data/items/semechki.tres"),
	"pager": preload("res://data/items/pager.tres"),
	"meloch": preload("res://data/items/meloch.tres"),
}

const Profile: GDScript = preload("res://scripts/archetype_data.gd")
const ARCHETYPES: Array[Profile] = [
	preload("res://data/archetypes/gopnik.tres"),
	preload("res://data/archetypes/major.tres"),
	preload("res://data/archetypes/dushnila.tres"),
]

const CLEAN_LINE: String = "Чисто, начальник, мамой клянусь!"
const ALLOWED_LINE: String = "Это разрешено, начальник!"
const ALREADY_FRISKED_LINE: String = "Да шмонал ты меня уже, начальник, пустой я!"
const GATE_CLOSED_LINE: String = "Отстегни ленту, начальник, не перепрыгну!"
const BOLTED_LINE: String = "Дверь на засове, начальник, открой!"
const TOILET_EXCUSE: String = "Э, дядь, я шнурки завязываю!"
const BRIBE_LINE: String = "Красава, начальник, я могила!"
const BRIBE_OFFER: String = "%s... Держи %d руб. и пусти по-братски!"
const PASS_LINES: Array = ["От души, начальник!", "Во, другой разговор, от души!"]


static func line(lines: PackedStringArray) -> String:
	return lines[randi() % lines.size()] if not lines.is_empty() else ""
