extends RefCounted
class_name AdventureContent

# Stable identities shared by placement, navigation, persistence and map UI.
static var cached: Dictionary = {}
static func data() -> Dictionary:
	if cached.is_empty(): cached = JSON.parse_string(FileAccess.get_file_as_string("res://data/expansion.json"))
	return cached
static func identities(kind: String) -> Array:
	var result: Array = []
	for entry in data()[kind]: result.append(entry.id)
	return result
static func enemy(id: String) -> Dictionary:
	for entry in data().enemies:
		if entry.id==id: return entry
	return {}
static func event_keys() -> Array:
	var result: Array = []
	for file in ["quests.json","side_quests.json"]:
		for quest in JSON.parse_string(FileAccess.get_file_as_string("res://data/"+file)):
			for task in quest.objectives:
				var key: String = task.kind+":"+task.target
				if not key in result: result.append(key)
	return result
