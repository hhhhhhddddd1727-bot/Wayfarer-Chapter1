extends PanelContainer
class_name AdventureMinimap

const Style = preload("res://scripts/ui_style.gd")
const Canvas = preload("res://scripts/minimap_canvas.gd")
var game: Node3D
var canvas: Control
var title: Label
var markers: Array[Dictionary] = []
var terrain: Array[Dictionary] = []
var clock := 0.0
var world_radius := 38.0
var preferences: Node

func _ready() -> void:
	preferences = get_node("/root/Preferences")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var background := StyleBoxFlat.new()
	background.bg_color = Color("142d31")
	background.border_color = Color("8eaa82")
	background.set_border_width_all(1)
	background.set_corner_radius_all(8)
	background.set_content_margin_all(10)
	add_theme_stylebox_override("panel",background)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	title = Style.label("",14,Style.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	canvas = Canvas.new()
	canvas.map = self
	column.add_child(canvas)
	var legend := Style.label("◆ Quest  ● NPC  ◇ Rest",10,Style.MUTED)
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(legend)
	# Cache coarse height shading once; no second camera or continuous terrain work.
	for x in range(-64,64,8):
		for z in range(-180,64,8):
			var height: float = game.get_node("Courtyard").height_at(x+4,z+4)
			terrain.append({"at":Vector2(x,z),"span":Vector2(8,minf(8,64-z)),"color":Color("577356").lerp(Color("849266"),clampf((height+2)/10,0,1))})
	preferences.changed.connect(apply_preferences)
	game.quest_log.changed.connect(refresh)
	get_node("/root/Localisation").language_changed.connect(refresh)
	apply_preferences()
	refresh()

func apply_preferences() -> void:
	visible = preferences.values.get("minimap_visible",true)
	var width: float = preferences.values.get("minimap_size",220.0)
	canvas.custom_minimum_size = Vector2(width-20,width-20)
	custom_minimum_size.x = width
	size = Vector2.ZERO
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_left = -width-20
	offset_right = -20
	offset_bottom = -20
	offset_top = -width-70
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	canvas.queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree() or get_tree().paused: return
	clock += delta
	if clock>=0.1:
		clock = 0.0
		refresh()

func map_angle() -> float:
	return game.player.camera_pivot.rotation.y if preferences.values.get("minimap_rotate",false) else 0.0

func player_at() -> Vector2:
	return Vector2(game.player.global_position.x,game.player.global_position.z)

func world_to_map(at: Vector2) -> Vector2:
	return canvas.size*0.5+(at-player_at()).rotated(map_angle())*(canvas.size.x/(world_radius*2))

func marker(id: String, at: Vector2, kind: String, label: String = "") -> void:
	for entry in markers:
		if entry.id==id and entry.kind==kind: return
	markers.append({"id":id,"at":at,"kind":kind,"label":label})

func known_landmark(id: String) -> bool:
	return game.expedition!=null and id in game.expedition.progress.discovered

func refresh() -> void:
	if not is_instance_valid(canvas): return
	markers.clear()
	var zone := "Windward Forest"
	var closest := 26.0
	for entry in AdventureContent.data().landmarks:
		if not known_landmark(entry.id): continue
		var at := Vector2(entry.at[0],entry.at[1])
		marker(entry.id,at,"landmark",entry.name)
		var distance := player_at().distance_to(at)
		if distance<closest:
			zone = entry.name
			closest = distance
	for npc in get_tree().get_nodes_in_group("villagers"):
		if not game.is_ancestor_of(npc): continue
		if npc.position.z < -68 and not known_landmark("hunter" if npc.npc_id=="lark" else "river" if npc.npc_id=="oren" else "tower"): continue
		marker(npc.npc_id,Vector2(npc.global_position.x,npc.global_position.z),"forge" if npc.npc_id=="bram" else "npc",npc.display_name)
	for stone in get_tree().get_nodes_in_group("checkpoints"):
		if not game.is_ancestor_of(stone): continue
		if stone.checkpoint_id in game.activated_checkpoints or player_at().distance_to(Vector2(stone.position.x,stone.position.z))<18:
			marker(stone.checkpoint_id,Vector2(stone.global_position.x,stone.global_position.z),"checkpoint",stone.title)
	add_objective(game.quest_log.objective(),"main")
	add_objective(game.quest_log.side_objective(game.quest_log.tracked_side),"side")
	title.text = tr(zone)
	canvas.queue_redraw()

func add_objective(task: Dictionary, prefix: String) -> void:
	if task.is_empty(): return
	var target: String = task.target
	var kind: String = task.kind
	if kind=="talk":
		for npc in get_tree().get_nodes_in_group("villagers"):
			if game.is_ancestor_of(npc) and npc.npc_id==target:
				marker(prefix+":"+target,Vector2(npc.position.x,npc.position.z),"objective",task.text)
	elif kind=="collect":
		for pickup in get_tree().get_nodes_in_group("pickups"):
			if game.is_ancestor_of(pickup) and pickup.item_id==target:
				marker(prefix+":"+pickup.persistent_id,Vector2(pickup.position.x,pickup.position.z),"objective",task.text)
		var object_ids := {"oath_fragment":"oath","forge_core":"forge_cache","lost_relic":"relic_cache","windheart":"heart"}
		if object_ids.has(target): add_object_marker(object_ids[target],prefix,task.text)
	elif kind=="defeat":
		for enemy in get_tree().get_nodes_in_group("enemies"):
			var entry := AdventureContent.enemy(enemy.persistent_id)
			if game.is_ancestor_of(enemy) and not enemy.dead and (enemy.enemy_type==target or entry.get("event","")==target):
				marker(prefix+":"+enemy.persistent_id,Vector2(enemy.global_position.x,enemy.global_position.z),"objective",task.text)
	elif kind=="visit":
		if target=="shrine": marker(prefix+":shrine",Vector2(0,-52),"objective",task.text)
		elif target=="beacons" or target=="seal_open":
			var tower: bool = target=="beacons"
			var angles: Array = game.expedition.progress.tower_angles if tower else game.expedition.progress.season_angles
			var correct := [0,1,3] if tower else [1,2,3]
			for index in 3:
				if int(angles[index])!=correct[index]: add_object_marker(("beacon_" if tower else "season_")+str(index),prefix,task.text)
		elif target=="puzzle": marker(prefix+":puzzle",Vector2(8,-52),"objective",task.text)
		else: add_object_marker(target,prefix,task.text)

func add_object_marker(id: String, prefix: String, label: String) -> void:
	# A hidden reliquary is only revealed after its actual environmental clue.
	if id=="relic_cache" and not "relic_pool" in game.expedition.progress.notes: return
	for owner in [game.chapter,game.expedition]:
		if owner!=null and owner.objects.has(id):
			var object: Node3D = owner.objects[id]
			marker(prefix+":"+id,Vector2(object.global_position.x,object.global_position.z),"objective",label)
