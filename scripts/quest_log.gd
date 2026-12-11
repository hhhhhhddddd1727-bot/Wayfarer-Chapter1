extends Node
class_name QuestLog

signal changed
signal quest_completed(id: String, rewards: Dictionary, consume: Dictionary)
var definitions: Array = []
var completed: Array[String] = []
var active_index: int = 0
var objective_index: int = 0
var quantity: int = 0
var event_totals: Dictionary = {}
var reward_ledger: Dictionary = {}
var side_definitions: Array = []
var side_states: Dictionary = {}
var tracked_side := ""
var legacy_route := false

func _ready() -> void:
	definitions = JSON.parse_string(FileAccess.get_file_as_string("res://data/quests.json"))
	side_definitions = JSON.parse_string(FileAccess.get_file_as_string("res://data/side_quests.json"))

func side_definition(id: String) -> Dictionary:
	for entry in side_definitions:
		if entry.id==id: return entry
	return {}

func available_sides(npc_id: String) -> Array:
	var result: Array = []
	for entry in side_definitions:
		if entry.giver==npc_id and not side_states.has(entry.id) and entry.unlock in completed: result.append(entry)
	return result

func accept_side(id: String) -> bool:
	var entry := side_definition(id)
	if entry.is_empty() or side_states.has(id) or not entry.unlock in completed: return false
	side_states[id] = {"objective":0,"quantity":0,"completed":false}
	tracked_side = id
	seed_side(id)
	changed.emit()
	return true

func side_objective(id: String) -> Dictionary:
	if not side_states.has(id) or side_states[id].completed: return {}
	return side_definition(id).objectives[int(side_states[id].objective)]

func seed_side(id: String) -> void:
	var task := side_objective(id)
	if not task.is_empty() and task.kind in ["defeat","visit"]:
		side_states[id].quantity = mini(int(task.count),int(event_totals.get(task.kind+":"+task.target,0)))
		advance_side(id)

func advance_side(id: String) -> void:
	var task := side_objective(id)
	if task.is_empty() or int(side_states[id].quantity)<int(task.count): return
	var entry := side_definition(id)
	var state: Dictionary = side_states[id]
	state.objective += 1
	state.quantity = 0
	if int(state.objective)>=entry.objectives.size():
		state.completed = true
		reward_ledger[id] = entry.rewards.duplicate(true)
		quest_completed.emit(id,entry.rewards,entry.get("consume",{}))
	else: seed_side(id)
	changed.emit()

func tracked_text() -> String:
	var task := side_objective(tracked_side)
	if task.is_empty(): return ""
	return "%s\n%s (%d/%d)" % [tr(side_definition(tracked_side).title),tr(task.text),int(side_states[tracked_side].quantity),int(task.count)]

func current_quest() -> Dictionary:
	return definitions[active_index] if active_index<definitions.size() else {}

func main_route() -> Array:
	if legacy_route: return ["welcome","remedy","road","echoes","bells","guardian","homecoming","watchtower","forgotten_seal"]
	var result: Array = []
	for entry in definitions: result.append(entry.id)
	return result

func objective() -> Dictionary:
	var quest := current_quest()
	return quest.objectives[objective_index] if not quest.is_empty() else {}

func dialogue_key() -> String:
	var quest := current_quest()
	return "%s:%d" % [quest.id,objective_index] if not quest.is_empty() else "finished"

func record_event(kind: String, target: String, amount: int = 1) -> void:
	if amount<=0:
		return
	var key := kind+":"+target
	if kind in ["defeat","visit","collect"] and key in AdventureContent.event_keys():
		event_totals[key] = int(event_totals.get(key,0))+amount
	for id in side_states.keys():
		var side := side_objective(id)
		if not side.is_empty() and side.kind==kind and side.target==target:
			side_states[id].quantity = mini(int(side.count),int(side_states[id].quantity)+amount)
			advance_side(id)
	var task := objective()
	if task.is_empty() or task.kind!=kind or task.target!=target:
		changed.emit()
		return
	quantity = mini(int(task.count),quantity+amount)
	advance_if_ready()
	changed.emit()

func sync_items(items: Dictionary) -> void:
	for id in side_states.keys():
		var side := side_objective(id)
		while not side.is_empty() and side.kind=="collect":
			side_states[id].quantity = mini(int(side.count),int(items.get(side.target,0)))
			if int(side_states[id].quantity)<int(side.count): break
			advance_side(id)
			side = side_objective(id)
	var task := objective()
	if not task.is_empty() and task.kind=="collect":
		quantity = mini(int(task.count),int(items.get(task.target,0)))
		advance_if_ready()
		changed.emit()

func advance_if_ready() -> void:
	while not objective().is_empty() and quantity>=int(objective().count):
		objective_index += 1
		quantity = 0
		var quest := current_quest()
		if objective_index>=quest.objectives.size():
			var id: String = quest.id
			completed.append(id)
			var rewards: Dictionary = quest.get("rewards",{}).duplicate()
			reward_ledger[id] = rewards
			active_index = definitions.size()
			# Later legacy saves finish already-unlocked stages first; newly
			# inserted investigations follow without replaying old rewards.
			for next_id in main_route():
				if next_id in completed: continue
				for index in definitions.size():
					if definitions[index].id==next_id:
						active_index = index
						break
				break
			objective_index = 0
			quest_completed.emit(id,rewards,quest.get("consume",{}))
		var next := objective()
		if not next.is_empty() and next.kind in ["defeat","visit"]:
			quantity = mini(int(next.count),int(event_totals.get(next.kind+":"+next.target,0)))
	changed.emit()

func objective_text() -> String:
	var task := objective()
	if task.is_empty():
		return tr("Fernhollow chapter complete. Explore, or begin a new adventure from the main menu.")
	return "%s  (%d/%d)" % [tr(task.text),quantity,int(task.count)]

func journal_text() -> String:
	var result := ""
	var items: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	for index in definitions.size():
		var quest: Dictionary = definitions[index]
		var status := "COMPLETED" if quest.id in completed else ("TRACKED" if index==active_index else "LOCKED")
		result += "%s  /  %s\n%s\n" % [tr(quest.title),tr(status),tr(quest.description)]
		for step in quest.objectives.size():
			var done: bool = quest.id in completed or (index==active_index and step<objective_index)
			result += "  %s  %s\n" % ["✓" if done else "•",tr(quest.objectives[step].text)]
		result += tr("Rewards: ")
		for id in quest.rewards:
			result += "%s × %d   " % [tr(items[id].name),int(quest.rewards[id])]
		result += "\n\n"
	result += tr("OPTIONAL JOURNEYS")+"\n\n"
	for entry in side_definitions:
		var state: Dictionary = side_states.get(entry.id,{})
		var status := "COMPLETED" if state.get("completed",false) else "ACCEPTED" if not state.is_empty() else "AVAILABLE" if entry.unlock in completed else "LOCKED"
		result += "%s / %s\n%s\n" % [tr(entry.title),tr(status),tr(entry.description)]
		if not state.is_empty() and not state.completed:
			result += "%s (%d/%d)\n" % [tr(side_objective(entry.id).text),int(state.quantity),int(side_objective(entry.id).count)]
		result += "\n"
	return result
