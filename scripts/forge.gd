extends RefCounted
class_name AdventureForge

var rules: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/forge.json"))

func cost(bag: AdventureInventory) -> Dictionary:
	var level := int(bag.upgrades[bag.equipment.weapon])
	return rules.costs[level] if level<int(rules.maximum_level) else {}

func unavailable_reason(bag: AdventureInventory) -> String:
	if bag.count(rules.permit_item)==0: return "Repair Bram’s forge through The Broken Forge."
	if int(bag.upgrades[bag.equipment.weapon])>=int(rules.maximum_level): return "This weapon is fully tempered."
	for item in cost(bag):
		if bag.count(item)<int(cost(bag)[item]): return "Not enough ore or coins. No resources spent."
	return ""

func upgrade(bag: AdventureInventory) -> Dictionary:
	var reason := unavailable_reason(bag)
	if not reason.is_empty(): return {"ok":false,"message":reason}
	var weapon: String = bag.equipment.weapon
	var next := bag.items.duplicate(true)
	for item in cost(bag):
		next[item] = int(next[item])-int(cost(bag)[item])
		if next[item]==0: next.erase(item)
	# Commit the whole transaction before emitting one update. UI/quest callbacks
	# never observe half a deduction or charge the same level twice.
	bag.items = next
	bag.upgrades[weapon] = int(bag.upgrades[weapon])+1
	bag.changed.emit()
	return {"ok":true,"weapon":weapon,"level":int(bag.upgrades[weapon])}
