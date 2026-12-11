extends RefCounted
class_name AdventureSessionState

static func vector(at: Vector3) -> Array:
	return [at.x,at.y,at.z]

static func to_vector(at: Array) -> Vector3:
	return Vector3(at[0],at[1],at[2])

static func capture(game: Node) -> Dictionary:
	var p: CharacterBody3D = game.player
	var q: QuestLog = game.quest_log
	var enemies: Dictionary = {}
	for enemy in game.get_tree().get_nodes_in_group("enemies"):
		if not enemy.dead and enemy.enemy_type!="warden" and game.is_ancestor_of(enemy):
			enemies[enemy.persistent_id] = {"position":vector(enemy.position),"health":enemy.health,"state":enemy.state,"clock":enemy.state_clock,"cooldown":enemy.attack_cooldown,"kind":enemy.attack_kind,"index":enemy.attack_index,"poise":enemy.poise_damage,"poise_clock":enemy.poise_clock,"strike_done":enemy.strike_done,"forward":vector(enemy.attack_forward)}
	return {"expedition":game.expedition.progress.duplicate(true) if game.expedition!=null else WindwardExpedition.default_state(),"chapter":game.chapter.progress.duplicate(true) if game.chapter!=null else default_chapter(),"region":"fernhollow","position":vector(p.position),"yaw":p.visual.rotation.y,
		"camera":[p.camera_pivot.rotation.x,p.camera_pivot.rotation.y],"health":p.health,"max_health":p.max_health,
		"stamina":p.stamina,"poise":p.actions.poise_damage,"poise_clock":p.actions.poise_clock,"regen_delay":p.actions.regen_clock,
		"inventory":game.inventory.items.duplicate(true),"equipment":game.inventory.equipment.duplicate(),"upgrades":game.inventory.upgrades.duplicate(),"collected":game.collected_ids.duplicate(),
		"defeated":game.defeated_ids.duplicate(),"enemies":enemies,
		"checkpoints":game.activated_checkpoints.duplicate(),"active_checkpoint":game.active_checkpoint,
		"quests":{"active":q.active_index,"objective":q.objective_index,"quantity":q.quantity,"legacy":q.legacy_route,"sides":q.side_states.duplicate(true),"tracked_side":q.tracked_side,
			"completed":q.completed.duplicate(),"events":q.event_totals.duplicate(true),"rewards":q.reward_ledger.duplicate(true)}}

static func number(value: Variant, low: float, high: float, integer: bool = false) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)>=low and float(value)<=high and (not integer or float(value)==floorf(float(value)))

static func position(value: Variant) -> bool:
	return value is Array and value.size()==3 and number(value[0],-64,64) and number(value[1],-5,50) and number(value[2],-180,64)

static func ids(value: Variant, allowed: Array) -> bool:
	if not value is Array:
		return false
	var unique: Array = []
	for id in value:
		if not id is String or not id in allowed or id in unique:
			return false
		unique.append(id)
	return true

static func valid(state: Dictionary, game: Node) -> bool:
	for field in ["region","position","yaw","camera","health","max_health","inventory","collected","defeated","enemies","checkpoints","active_checkpoint","quests"]:
		if not state.has(field):
			return false
	if state.region!="fernhollow" or not position(state.position) or not number(state.yaw,-100000,100000):
		return false
	if not state.camera is Array or state.camera.size()!=2 or not number(state.camera[0],-1.135,0.438) or not number(state.camera[1],-100000,100000):
		return false
	if not number(state.health,1,100,true) or state.max_health!=100 or not state.inventory is Dictionary:
		return false
	if not AdventureInventory.valid_equipment(state.inventory,state.get("equipment"),state.get("upgrades")): return false
	if not number(state.get("stamina"),0,120 if state.equipment.badge=="wayfarer_badge" else 100) or not number(state.get("poise"),0,game.player.combat_config.player_poise) or not number(state.get("poise_clock"),0,10) or not number(state.get("regen_delay"),0,10):
		return false
	for id in state.inventory:
		if not game.inventory.definitions.has(id) or not number(state.inventory[id],1,99999,true):
			return false
	if not ids(state.collected,AdventureContent.identities("pickups")) or not ids(state.defeated,AdventureContent.identities("enemies")):
		return false
	if not ids(state.checkpoints,AdventureContent.data().checkpoints.keys()) or not state.active_checkpoint in state.checkpoints:
		return false
	if not state.enemies is Dictionary or state.enemies.size()+state.defeated.size()!=AdventureContent.data().enemies.size():
		return false
	for id in state.enemies:
		if not id in AdventureContent.identities("enemies") or id in state.defeated:
			return false
		var enemy: Variant = state.enemies[id]
		if not enemy is Dictionary or not position(enemy.get("position")) or not number(enemy.get("health"),1,int(AdventureContent.enemy(id).health),true):
			return false
		if not enemy.get("state") in ["patrol","pursuit","return","windup","active","recover","stagger"] or not enemy.get("kind") in ["basic","heavy"] or not enemy.get("strike_done") is bool:
			return false
		var direction: Variant = enemy.get("forward")
		if not direction is Array or direction.size()!=3 or not number(direction[0],-1,1) or not number(direction[1],-1,1) or not number(direction[2],-1,1):
			return false
		for key in ["clock","cooldown","poise","poise_clock","index"]:
			if not number(enemy.get(key),-0.1 if key=="clock" else 0,99999 if key=="index" else 100,key=="index"):
				return false
	if not valid_chapter(state.get("chapter")): return false
	if not WindwardExpedition.valid(state.get("expedition")): return false
	var q: Variant = state.quests
	if not q is Dictionary:
		return false
	for key in ["active","objective","quantity","completed","events","rewards","legacy","sides","tracked_side"]:
		if not q.has(key):
			return false
	var definitions: Array = game.quest_log.definitions
	if not q.legacy is bool or not number(q.active,0,definitions.size(),true) or not q.completed is Array or q.completed.size()>definitions.size():
		return false
	var route: Array = ["welcome","remedy","road","echoes","bells","guardian","homecoming","watchtower","forgotten_seal"] if q.legacy else []
	if not q.legacy:
		for entry in definitions: route.append(entry.id)
	for i in q.completed.size():
		if q.completed[i]!=route[i]:
			return false
	if q.completed.size()<route.size():
		if int(q.active)>=definitions.size() or definitions[int(q.active)].id!=route[q.completed.size()]: return false
	elif int(q.active)!=definitions.size(): return false
	if not q.sides is Dictionary or not q.tracked_side is String or not q.rewards is Dictionary or not q.events is Dictionary: return false
	var side_completed := 0
	for id in q.sides:
		var entry: Dictionary = game.quest_log.side_definition(id)
		var side: Variant = q.sides[id]
		if entry.is_empty() or not side is Dictionary or not side.get("completed") is bool or not entry.unlock in q.completed: return false
		if side.completed:
			side_completed += 1
			if side.get("objective")!=entry.objectives.size() or side.get("quantity")!=0 or q.rewards.get(id)!=entry.rewards: return false
		else:
			if not number(side.get("objective"),0,entry.objectives.size()-1,true): return false
			var task: Dictionary = entry.objectives[int(side.objective)]
			if not number(side.get("quantity"),0,int(task.count)-1,true): return false
			if task.kind=="collect" and int(side.quantity)!=int(state.inventory.get(task.target,0)): return false
	if not q.tracked_side.is_empty() and not q.sides.has(q.tracked_side): return false
	if not q.rewards is Dictionary or q.rewards.size()!=q.completed.size()+side_completed or not q.events is Dictionary:
		return false
	for entry in definitions:
		if entry.id in q.completed and q.rewards.get(entry.id)!=entry.rewards: return false
	for key in q.events:
		if not key in AdventureContent.event_keys() or not number(q.events[key],0,99999,true):
			return false
	if int(q.active)==definitions.size():
		return q.objective==0 and q.quantity==0
	var quest: Dictionary = definitions[int(q.active)]
	if not number(q.objective,0,quest.objectives.size()-1,true):
		return false
	var objective: Dictionary = quest.objectives[int(q.objective)]
	if not number(q.quantity,0,int(objective.count)-1,true):
		return false
	if objective.kind=="collect" and int(q.quantity)!=int(state.inventory.get(objective.target,0)):
		return false
	return true

static func restore(game: Node, state: Dictionary) -> void:
	for enemy in game.get_tree().get_nodes_in_group("enemies"):
		if game.is_ancestor_of(enemy):
			enemy.free()
	for pickup in game.get_tree().get_nodes_in_group("pickups"):
		if game.is_ancestor_of(pickup):
			pickup.free()
	for effect in game.get_tree().get_nodes_in_group("transient_effects"):
		if game.is_ancestor_of(effect):
			effect.free()
	game.collected_ids.assign(state.collected)
	game.defeated_ids.assign(state.defeated)
	game.activated_checkpoints.assign(state.checkpoints)
	game.active_checkpoint = state.active_checkpoint
	var q: QuestLog = game.quest_log
	q.active_index = int(state.quests.active)
	q.objective_index = int(state.quests.objective)
	q.quantity = int(state.quests.quantity)
	q.completed.assign(state.quests.completed)
	q.event_totals = state.quests.events.duplicate(true)
	q.reward_ledger = state.quests.rewards.duplicate(true)
	q.legacy_route = state.quests.legacy
	q.side_states = state.quests.sides.duplicate(true)
	q.tracked_side = state.quests.tracked_side
	game.inventory.items = state.inventory.duplicate(true)
	game.inventory.equipment = state.equipment.duplicate()
	game.inventory.upgrades = state.upgrades.duplicate()
	for id in game.inventory.upgrades: game.inventory.upgrades[id] = int(game.inventory.upgrades[id])
	for id in game.inventory.items: game.inventory.items[id] = int(game.inventory.items[id])
	game.spawn_enemies()
	game.spawn_pickups()
	for enemy in game.get_tree().get_nodes_in_group("enemies"):
		if enemy.persistent_id in game.defeated_ids:
			enemy.free()
		else:
			var data: Dictionary = state.enemies[enemy.persistent_id]
			enemy.position = to_vector(data.position)
			enemy.health = int(data.health)
			enemy.state = data.state
			enemy.state_clock = float(data.clock)
			enemy.attack_cooldown = float(data.cooldown)
			enemy.attack_kind = data.kind
			enemy.attack_data = enemy.combat_config.heavy if data.kind=="heavy" else enemy.combat_config.basic
			enemy.attack_index = int(data.index)
			enemy.poise_damage = float(data.poise)
			enemy.poise_clock = float(data.poise_clock)
			enemy.strike_done = data.strike_done
			enemy.attack_forward = to_vector(data.forward)
			enemy.update_label()
	for pickup in game.get_tree().get_nodes_in_group("pickups"):
		if pickup.persistent_id in game.collected_ids:
			pickup.free()
	game.update_checkpoint()
	var p: CharacterBody3D = game.player
	p.position = to_vector(state.position)
	p.velocity = Vector3.ZERO
	p.dead = false
	p.visual.revive()
	p.actions.reset()
	p.targeting.clear()
	p.stamina = float(state.stamina)
	p.actions.poise_damage = float(state.poise)
	p.actions.poise_clock = float(state.poise_clock)
	p.actions.regen_clock = float(state.regen_delay)
	game.vfx.clear_effects()
	p.health = int(state.health)
	game.displayed_health = p.health
	game.damage_time = 0
	p.attack_windup = 0
	p.attack_cooldown = 0
	p.resolved_serial = p.attack_serial
	p.invulnerability = 1.0
	p.controls_enabled = not game.get_tree().paused
	p.visual.rotation.y = float(state.yaw)
	p.camera_pivot.rotation = Vector3(state.camera[0],state.camera[1],0)
	p.snap_camera_to_player()
	p.health_changed.emit(p.health,p.max_health)
	p.stamina_changed.emit(p.stamina,p.combat_config.max_stamina)
	if game.chapter!=null: game.chapter.restore(state.chapter)
	if game.expedition!=null: game.expedition.restore(state.expedition)
	q.changed.emit()
	game.inventory.changed.emit()

static func migrate_v1(original: Dictionary) -> Dictionary:
	var state := original.duplicate(true)
	state.stamina = 100.0
	state.poise = 0.0
	state.poise_clock = 0.0
	state.regen_delay = 0.0
	if state.get("enemies") is Dictionary:
		for enemy in state.enemies.values():
			if enemy is Dictionary:
				enemy.merge({"state":"return","clock":0.0,"cooldown":0.0,"kind":"basic","index":0,"poise":0.0,"poise_clock":0.0,"strike_done":true,"forward":[0,0,-1]})
	return state

static func default_chapter() -> Dictionary:
	return {"runes":[],"gate":false,"boss_dead":false,"heart":false,"shortcut":false,"treasures":[]}

static func migrate_chapter(original: Dictionary) -> Dictionary:
	var state := original.duplicate(true)
	state.chapter = default_chapter()
	return state

static func migrate_v4(original: Dictionary) -> Dictionary:
	var state := original.duplicate(true)
	state.expedition = WindwardExpedition.default_state()
	var old_ids := ["welcome","remedy","road","echoes","bells","guardian","homecoming"]
	var new_ids := ["welcome","remedy","road","echoes","watchtower","forgotten_seal","bells","guardian","homecoming"]
	if not state.get("quests") is Dictionary: return state
	var old_active := int(state.quests.get("active",0))
	state.quests.legacy = old_active>=4
	state.quests.sides = {}
	state.quests.tracked_side = ""
	state.quests.active = new_ids.find(old_ids[old_active]) if old_active<old_ids.size() else 4
	# Preserve the old reward ledger and progress. The new investigations follow
	# the already-unlocked story on later saves; finished stages never pay twice.
	if old_active>=old_ids.size():
		state.quests.objective = 0
		state.quests.quantity = 0
	if state.get("enemies") is Dictionary:
		var world: Node3D = load("res://scripts/world.gd").new()
		for entry in AdventureContent.data().enemies:
			if state.enemies.has(entry.id) or entry.id in state.get("defeated",[]): continue
			state.enemies[entry.id] = {"position":vector(world.point(entry.at[0],entry.at[1],0.2)),"health":int(entry.health),"state":"return","clock":0.0,"cooldown":0.0,"kind":"basic","index":0,"poise":0.0,"poise_clock":0.0,"strike_done":true,"forward":[0,0,-1]}
		world.free()
	return state

static func valid_chapter(data: Variant) -> bool:
	if not data is Dictionary: return false
	for field in ["gate","boss_dead","heart","shortcut"]:
		if not data.get(field) is bool: return false
	if not data.get("runes") is Array or data.runes.size()>3: return false
	for i in data.runes.size():
		if data.runes[i]!=["leaf","star","sun"][i]: return false
	return ids(data.get("treasures"),["smith_cache","supply_cache"]) and data.gate==(data.runes.size()==3) and (not data.boss_dead or data.gate) and (not data.heart or data.boss_dead)

static func migrate_v5(original: Dictionary) -> Dictionary:
	var state := original.duplicate(true)
	if not state.get("inventory") is Dictionary: return state
	state.inventory.traveller_sword = 1
	state.equipment = {"weapon":"windward_blade" if state.inventory.get("windward_blade",0)>0 else "traveller_sword","badge":"wayfarer_badge" if state.inventory.get("wayfarer_badge",0)>0 else ""}
	state.upgrades = {"traveller_sword":0,"windward_blade":0}
	return state
