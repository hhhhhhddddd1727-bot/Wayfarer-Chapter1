extends Node
class_name AdventureInventory

signal changed
signal item_added(id: String, amount: int)
var definitions: Dictionary = {}
var items: Dictionary = {}
var equipment := {"weapon":"traveller_sword","badge":""}
var upgrades := {"traveller_sword":0,"windward_blade":0}
var forge_rules: Dictionary = {}

func _ready() -> void:
	definitions = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	forge_rules = JSON.parse_string(FileAccess.get_file_as_string("res://data/forge.json"))
	items = {"traveller_sword":1}

func count(id: String) -> int:
	return int(items.get(id,0))

func add_item(id: String, amount: int = 1) -> bool:
	if amount<=0 or not definitions.has(id):
		return false
	var first := count(id)==0
	items[id] = count(id)+amount
	# Preserve first-acquisition behavior; later bag changes respect manual choice.
	if first and id=="windward_blade": equipment.weapon = id
	if first and id=="wayfarer_badge": equipment.badge = id
	changed.emit()
	item_added.emit(id,amount)
	return true

func remove_item(id: String, amount: int = 1) -> bool:
	if amount<=0 or count(id)<amount or id=="traveller_sword":
		return false
	items[id] = count(id)-amount
	if items[id]==0:
		items.erase(id)
		if equipment.weapon==id: equipment.weapon = "traveller_sword"
		if equipment.badge==id: equipment.badge = ""
	changed.emit()
	return true

func use_item(id: String, player: Node) -> bool:
	if count(id)<1 or not definitions.has(id):
		return false
	var healing := int(definitions[id].get("heal",0))
	if healing<=0 or not player.heal(healing):
		return false
	return remove_item(id,1)

func equipped(id: String) -> bool:
	return id in equipment.values()

func equip(id: String) -> bool:
	if count(id)<1 or definitions.get(id,{}).get("kind","")!="equipment": return false
	if id in ["traveller_sword","windward_blade"]: equipment.weapon = id
	elif id=="wayfarer_badge": equipment.badge = id
	else: return false
	changed.emit()
	return true

func unequip(id: String) -> bool:
	if id=="traveller_sword" or not equipped(id): return false
	if equipment.weapon==id: equipment.weapon = "traveller_sword"
	if equipment.badge==id: equipment.badge = ""
	changed.emit()
	return true

func weapon_multiplier() -> float:
	return multiplier_for(equipment.weapon,int(upgrades[equipment.weapon]))

func multiplier_for(id: String, level: int) -> float:
	return float(definitions[id].get("damage_multiplier",1.0))*float(forge_rules.damage_scales[level])

func weapon_poise() -> float:
	return float(definitions[equipment.weapon].get("poise_bonus",0))

static func valid_equipment(items: Dictionary, selected: Variant, levels: Variant) -> bool:
	if not selected is Dictionary or selected.size()!=2 or not levels is Dictionary or levels.size()!=2: return false
	if selected.get("weapon") not in ["traveller_sword","windward_blade"] or selected.get("badge") not in ["","wayfarer_badge"]: return false
	if int(items.get("traveller_sword",0))<1 or int(items.get(selected.weapon,0))<1: return false
	if selected.badge!="" and int(items.get(selected.badge,0))<1: return false
	for id in ["traveller_sword","windward_blade"]:
		if not AdventureSessionState.number(levels.get(id),0,3,true): return false
		if int(levels[id])>0 and int(items.get(id,0))<1: return false
	return true

func contents_text() -> String:
	if items.is_empty():
		return tr("Your satchel is empty.\n\nTalk to Esme at the Fox & Fern to begin your journey.")
	var result := ""
	for id in definitions:
		if count(id)>0:
			result += "%s  × %d\n%s\n\n" % [tr(definitions[id].name),count(id),tr(definitions[id].description)]
	return result
