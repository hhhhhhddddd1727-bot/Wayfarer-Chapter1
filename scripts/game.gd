extends Node3D

const Style = preload("res://scripts/ui_style.gd")
@onready var player: CharacterBody3D = $Player
var pause_panel: Control
var resume_button: Button
var status_label: Label
var hud: Control
var interaction_label: Label
var dialogue_panel: PanelContainer
var dialogue_name: Label
var dialogue_text: Label
var dialogue_counter: Label
var dialogue_offers: VBoxContainer
var side_tracks: HFlowContainer
var dialogue_lines: Array = []
var dialogue_index: int = 0
var talking_to: Node3D
var note_finished: Callable
var chapter: AdventureChapter
var expedition: WindwardExpedition
var nearest_interactable: Node3D
var quest_log: QuestLog
var objective_label: Label
var journal_panel: PanelContainer
var journal_label: Label
var toast_label: Label
var toast_time: float = 0.0
var toast_source := ""
var toast_arguments: Array = []
var toast_loot: Array = []
var dialogue_title_source := ""
var health_bar: ProgressBar
var damage_feedback: ColorRect
var damage_time := 0.0
var displayed_health := 100
var stamina_bar: ProgressBar
var target_bar: ProgressBar
var target_status: Label
var vfx: CombatVFX
var death_panel: PanelContainer
var inventory: AdventureInventory
var inventory_panel: PanelContainer
var inventory_label: Label
var inventory_view: AdventureSatchel
var forge_panel: PanelContainer
var forge_view: AdventureForgeUI
var minimap: AdventureMinimap
var pause_menu: AdventurePauseMenu
var save_store := AdventureSaveStore.new()
var collected_ids: Array[String] = []
var defeated_ids: Array[String] = []
var activated_checkpoints: Array[String] = ["village"]
var active_checkpoint := "village"
var last_saved_snapshot := ""
var CHECKPOINTS: Dictionary = {}
@export var populate_adventure: bool = true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	$Courtyard.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("game_session")
	quest_log = QuestLog.new()
	add_child(quest_log)
	inventory = AdventureInventory.new()
	add_child(inventory)
	build_ui()
	build_dialogue_ui()
	build_quest_ui()
	build_health_ui()
	build_inventory_ui()
	build_forge_ui()
	vfx = CombatVFX.new()
	vfx.player = player
	add_child(vfx)
	player.stamina_changed.connect(update_stamina)
	player.combat_feedback.connect(combat_effect)
	inventory.changed.connect(on_inventory_changed)
	player.health_changed.connect(update_health)
	player.died.connect(show_death)
	quest_log.changed.connect(refresh_quests)
	quest_log.quest_completed.connect(on_quest_completed)
	for id in AdventureContent.data().checkpoints:
		var at: Array = AdventureContent.data().checkpoints[id]
		CHECKPOINTS[id] = Vector2(at[0],at[1])
	if populate_adventure:
		spawn_villagers()
		spawn_shrine_trigger()
		spawn_enemies()
		spawn_pickups()
		spawn_checkpoints()
		chapter = AdventureChapter.new()
		chapter.game = self
		add_child(chapter)
		expedition = WindwardExpedition.new()
		expedition.game = self
		add_child(expedition)
		var navigation := ForestNavigation.new()
		navigation.world = $Courtyard
		add_child(navigation)
		AudioDirector.build_ambience($Courtyard)
	Localisation.language_changed.connect(refresh_language)
	Preferences.changed.connect(apply_preferences)
	apply_preferences()
	set_paused(false)
	refresh_quests()
	update_health(player.health,player.max_health)
	on_inventory_changed()
	if populate_adventure:
		minimap = AdventureMinimap.new()
		minimap.game = self
		hud.add_child(minimap)
	AudioDirector.world_update(self,0.0)
	if get_tree().has_meta("wayfarer_load_on_start"):
		get_tree().remove_meta("wayfarer_load_on_start")
		call_deferred("load_from_menu")

func spawn_pickups() -> void:
	for entry in AdventureContent.data().pickups:
		var pickup: Area3D = load("res://scenes/pickup.tscn").instantiate()
		pickup.persistent_id = entry.id
		pickup.item_id = entry.item
		pickup.position = $Courtyard.point(entry.at[0],entry.at[1],0.07)
		pickup.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(pickup)

func build_inventory_ui() -> void:
	inventory_panel = modal_panel(Vector2(-520,-310),Vector2(1040,620))
	inventory_view = AdventureSatchel.new()
	inventory_view.game = self
	inventory_panel.add_child(inventory_view)
	inventory_label = inventory_view.summary
	inventory_panel.hide()

func on_inventory_changed() -> void:
	player.weapon_multiplier = inventory.weapon_multiplier()
	player.weapon_poise_bonus = inventory.weapon_poise()
	player.combat_config.max_stamina = 120.0 if inventory.equipment.badge=="wayfarer_badge" else 100.0
	player.stamina = minf(player.stamina,player.combat_config.max_stamina)
	update_stamina(player.stamina,player.combat_config.max_stamina)
	inventory_view.refresh()
	quest_log.sync_items(inventory.items)

func open_inventory() -> void:
	AudioDirector.play_sfx(hud,"inventory")
	set_paused(true)
	pause_panel.hide()
	inventory_view.refresh()
	inventory_panel.show()
	inventory_view.close_button.grab_focus()

func close_inventory() -> void:
	AudioDirector.play_sfx(hud,"ui_cancel")
	inventory_panel.hide()
	set_paused(false)

func build_forge_ui() -> void:
	forge_panel = modal_panel(Vector2(-420,-250),Vector2(840,500))
	forge_view = AdventureForgeUI.new()
	forge_view.game = self
	forge_panel.add_child(forge_view)
	forge_panel.hide()

func open_forge(npc: Node3D) -> void:
	if not is_instance_valid(npc) or npc.npc_id!="bram" or not can_interact(npc): return
	close_dialogue()
	set_paused(true)
	pause_panel.hide()
	forge_view.feedback_source = ""
	forge_view.feedback_arguments = []
	forge_view.refresh()
	forge_panel.show()
	forge_view.close_button.grab_focus()

func close_forge() -> void:
	forge_panel.hide()
	set_paused(false)

func drink_tonic() -> bool:
	if inventory.count("tonic")>0 and player.health<player.max_health and not player.dead and player.actions.state=="move" and player.is_on_floor():
		player.actions.reset("heal")
		player.actions.duration = 0.85
		notify("Drinking tonic… damage interrupts healing")
		return true
	notify("Need a tonic, missing health, and a safe moment on the ground")
	return false

func finish_tonic() -> void:
	if player.actions.state=="heal" and inventory.use_item("tonic",player):
		notify("Healing tonic: +40 health")

func build_health_ui() -> void:
	damage_feedback = ColorRect.new()
	hud.add_child(damage_feedback)
	hud.move_child(damage_feedback,0)
	damage_feedback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	damage_feedback.color = Color(0.75,0.10,0.07,0)
	damage_feedback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	health_bar = ProgressBar.new()
	health_bar.show_percentage = false
	hud.add_child(health_bar)
	health_bar.position = Vector2(28,55)
	health_bar.custom_minimum_size = Vector2(250,16)
	health_bar.size = Vector2(250,16)
	var health_background := StyleBoxFlat.new()
	health_background.bg_color = Color("172f32")
	health_background.set_corner_radius_all(4)
	var health_fill := StyleBoxFlat.new()
	health_fill.bg_color = Color("c76162")
	health_fill.set_corner_radius_all(4)
	health_bar.add_theme_stylebox_override("background",health_background)
	health_bar.add_theme_stylebox_override("fill",health_fill)
	health_bar.add_theme_color_override("font_color",Color.WHITE)
	health_bar.add_theme_color_override("font_outline_color",Color("172f32"))
	health_bar.add_theme_constant_override("outline_size",2)
	health_bar.add_theme_font_size_override("font_size",14)
	health_bar.max_value = player.max_health
	health_bar.show_percentage = false
	stamina_bar = ProgressBar.new()
	stamina_bar.show_percentage = false
	hud.add_child(stamina_bar)
	stamina_bar.position = Vector2(28,76)
	stamina_bar.custom_minimum_size = Vector2(250,10)
	stamina_bar.size = Vector2(250,10)
	stamina_bar.show_percentage = false
	stamina_bar.add_theme_stylebox_override("background",health_background)
	var stamina_fill := health_fill.duplicate()
	stamina_fill.bg_color = Color("99bb7c")
	stamina_bar.add_theme_stylebox_override("fill",stamina_fill)
	update_stamina(player.stamina,player.combat_config.max_stamina)
	target_bar = ProgressBar.new()
	target_bar.show_percentage = false
	hud.add_child(target_bar)
	target_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	target_bar.offset_left = -150
	target_bar.offset_right = 150
	target_bar.offset_top = 58
	target_bar.offset_bottom = 68
	target_bar.show_percentage = false
	target_bar.add_theme_stylebox_override("background",health_background)
	target_bar.add_theme_stylebox_override("fill",health_fill)
	target_status = Style.label("",18,Style.GOLD)
	hud.add_child(target_status)
	target_status.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	target_status.offset_left = -180
	target_status.offset_right = 180
	target_status.offset_top = 28
	target_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_panel = modal_panel(Vector2(-280,-170),Vector2(560,340))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",16)
	death_panel.add_child(column)
	column.add_child(Style.label("A moment to recover",32,Style.GOLD))
	column.add_child(Style.label("Recover at your last checkpoint with full health.\nYour quest progress and bag are kept.",18))
	column.add_child(Style.button("Return to checkpoint",retry_after_death))
	column.add_child(Style.button("Main menu",func():
		death_panel.hide()
		pause_panel.show()
		pause_menu.request_exit(false)))
	death_panel.hide()

func update_health(current: int, maximum: int) -> void:
	health_bar.max_value = maximum
	health_bar.value = current
	status_label.text = tr("Health  %d / %d") % [current,maximum]
	if current<displayed_health:
		damage_time = 0.35
	displayed_health = current

func update_stamina(current: float, maximum: float) -> void:
	stamina_bar.max_value = maximum
	stamina_bar.value = current

func combat_effect(kind: String, at: Vector3, strong: bool = false) -> void:
	if kind=="footstep":
		var surface := "step_dirt" if $Courtyard.has_method("near_path") and $Courtyard.near_path(at.x,at.z) else "step_grass"
		if at.x>12 and at.x<34 and at.z < -43: surface = "step_stone"
		AudioDirector.play_sfx(player,surface)
		return
	if is_instance_valid(vfx):
		vfx.play(kind,at,strong)
	if kind in ["swing","heavy","dodge","landing","footstep","hurt","heal","exhausted","jump"]:
		CombatAudio.play(player,kind)
	if kind in ["impact","stagger"]:
		player.camera_shake = (0.075 if strong else 0.022)*float(Preferences.values.shake)
	if kind=="exhausted":
		notify("Not enough stamina")

func show_death() -> void:
	AudioDirector.play_sfx(hud,"death")
	set_paused(true)
	pause_panel.hide()
	death_panel.show()

func retry_after_death() -> void:
	death_panel.hide()
	player.respawn()
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy.dead:
			enemy.global_position = enemy.home
			enemy.health = enemy.max_health
			enemy.state = "patrol"
			enemy.attack_cooldown = 0
			enemy.poise_damage = 0
			enemy.poise_clock = 0
			enemy.hit_pause = 0
			enemy.attack_index = 0
			enemy.velocity = Vector3.ZERO
			enemy.update_label()
	set_paused(false)
	notify("Recovered at your checkpoint")

func spawn_enemies() -> void:
	for entry in AdventureContent.data().enemies:
		var enemy: CharacterBody3D = load("res://scenes/enemy.tscn").instantiate()
		enemy.persistent_id = entry.id
		enemy.enemy_type = entry.type
		enemy.max_health = int(entry.health)
		enemy.position = $Courtyard.point(entry.at[0],entry.at[1],0.2)
		enemy.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(enemy)

func enemy_defeated(type: String, at: Vector3, persistent_id: String = "") -> void:
	if type=="warden":
		chapter.defeated()
		return
	if not persistent_id.is_empty():
		if persistent_id in defeated_ids:
			return
		defeated_ids.append(persistent_id)
	quest_log.record_event("defeat",type)
	var entry := AdventureContent.enemy(persistent_id)
	if not entry.get("event","").is_empty(): quest_log.record_event("defeat",entry.event)
	for item in entry.get("loot",{"coin":2}): inventory.add_item(item,int(entry.get("loot",{"coin":2})[item]))
	notify("%s defeated",[str(load("res://scripts/enemy.gd").NAMES.get(type,type))])
	var effect := Node3D.new()
	add_child(effect)
	effect.add_to_group("transient_effects")
	effect.process_mode = Node.PROCESS_MODE_PAUSABLE
	effect.position = at+Vector3.UP*0.6
	var tween := effect.create_tween().set_parallel(true)
	for i in 8:
		var leaf := VillageGeo.faceted(effect,Vector3.ZERO,Vector3(0.09,0.18,0.07),Color("b6c377"),i%3)
		var angle := i*TAU/8
		tween.tween_property(leaf,"position",Vector3(cos(angle),0.7,sin(angle))*1.3,0.55)
		tween.tween_property(leaf,"scale",Vector3.ZERO,0.55)
	tween.chain().tween_callback(effect.queue_free)

func spawn_shrine_trigger() -> void:
	var area := Area3D.new()
	area.name = "ShrineTrigger"
	area.collision_layer = 0
	area.collision_mask = 2
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 4
	shape.shape = sphere
	area.add_child(shape)
	add_child(area)
	area.position = $Courtyard.point(0,-52,1)
	area.body_entered.connect(func(body: Node3D):
		if body==player:
			quest_log.record_event("visit","shrine"))

func modal_panel(at: Vector2, size: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	hud.get_parent().add_child(panel)
	panel.theme = hud.theme
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = at.x
	panel.offset_top = at.y
	panel.offset_right = at.x+size.x
	panel.offset_bottom = at.y+size.y
	var style := StyleBoxFlat.new()
	style.bg_color = Color("203c40")
	style.border_color = Style.GOLD
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel",style)
	return panel

func build_quest_ui() -> void:
	var tracker := PanelContainer.new()
	hud.add_child(tracker)
	tracker.anchor_left = 1
	tracker.anchor_right = 1
	tracker.offset_left = -286
	tracker.offset_right = -24
	tracker.offset_top = 20
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05,0.12,0.14,0.9)
	style.set_content_margin_all(12)
	tracker.add_theme_stylebox_override("panel",style)
	var column := VBoxContainer.new()
	tracker.add_child(column)
	column.add_child(Style.label("YOUR JOURNEY",13,Style.GOLD))
	objective_label = Style.label("",16)
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_label.custom_minimum_size.x = 238
	column.add_child(objective_label)
	toast_label = Style.label("",20,Style.GOLD)
	hud.add_child(toast_label)
	toast_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast_label.offset_top = 155
	toast_label.offset_left = -370
	toast_label.offset_right = 370
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	journal_panel = modal_panel(Vector2(-410,-290),Vector2(820,580))
	var journal_column := VBoxContainer.new()
	journal_panel.add_child(journal_column)
	journal_column.add_child(Style.label("Your journey",32,Style.GOLD))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(770,440)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	journal_column.add_child(scroll)
	journal_label = Style.label("",18)
	journal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	journal_label.custom_minimum_size.x = 730
	var journal_content := VBoxContainer.new()
	journal_content.custom_minimum_size.x = 730
	scroll.add_child(journal_content)
	journal_content.add_child(journal_label)
	journal_column.add_child(Style.button("Close journal",close_journal))
	side_tracks = HFlowContainer.new()
	side_tracks.add_theme_constant_override("h_separation",8)
	side_tracks.add_theme_constant_override("v_separation",6)
	journal_content.add_child(side_tracks)
	journal_content.move_child(side_tracks,0)
	journal_panel.hide()

func refresh_quests() -> void:
	if is_instance_valid(objective_label):
		# Completion stays in the journal; the celebration toast expires normally.
		objective_label.get_parent().get_parent().visible = not quest_log.current_quest().is_empty()
		objective_label.text = (tr(quest_log.current_quest().get("title", "Journey complete"))+"\n"+quest_log.objective_text())
		var side := quest_log.tracked_text()
		if not side.is_empty(): objective_label.text += "\n\n"+side
		objective_label.get_parent().get_parent().visible = not quest_log.current_quest().is_empty() or not side.is_empty()
		journal_label.text = quest_log.journal_text()
		if chapter!=null and expedition!=null:
			var total := 2
			for entry in AdventureContent.data().objects:
				if entry.kind in ["treasure","relic"]: total += 1
			journal_label.text += "\n"+tr("Treasures opened: %d / %d") % [chapter.progress.treasures.size()+expedition.progress.opened.size(),total]
		if is_instance_valid(side_tracks):
			for child in side_tracks.get_children():
				side_tracks.remove_child(child)
				child.queue_free()
			for id in quest_log.side_states:
				if quest_log.side_states[id].completed: continue
				var button := Style.button(tr("Track: %s") % tr(quest_log.side_definition(id).title),func():
					quest_log.tracked_side = id
					refresh_quests())
				button.add_theme_font_size_override("font_size",12)
				button.custom_minimum_size = Vector2(175,40)
				side_tracks.add_child(button)

func on_quest_completed(id: String, _rewards: Dictionary, _consume: Dictionary) -> void:
	AudioDirector.play_sfx(hud,"quest_complete")
	for item in _consume:
		inventory.remove_item(item,int(_consume[item]))
	for item in _rewards:
		inventory.add_item(item,int(_rewards[item]))
	var completed_title := id.capitalize()
	for entry in quest_log.definitions+quest_log.side_definitions:
		if entry.id==id: completed_title = entry.title
	if id=="homecoming": notify("CHAPTER 1 COMPLETE\nThe bells sing again.")
	else: notify("Completed: %s",[completed_title])
	if id=="homecoming":
		AudioDirector.victory()
		toast_time = 7.0

func notify(message: String, arguments: Array = []) -> void:
	toast_source = Localisation.source_key(message)
	toast_arguments = arguments
	toast_loot = []
	toast_label.text = Localisation.format_text(toast_source,arguments)
	toast_time = 4.0

func notify_loot(found: Array) -> void:
	toast_loot = found
	refresh_toast()
	toast_time = 4.0

func refresh_toast() -> void:
	if toast_loot.is_empty():
		toast_label.text = Localisation.format_text(toast_source,toast_arguments)
	else:
		var parts: Array[String] = []
		for item in toast_loot: parts.append("%s × %d" % [tr(item[0]),item[1]])
		toast_label.text = tr("Found: ")+"  ".join(parts)

func refresh_language() -> void:
	refresh_quests()
	on_inventory_changed()
	update_health(player.health,player.max_health)
	refresh_toast()
	if dialogue_panel.visible:
		dialogue_name.text = tr(talking_to.display_name)+"  /  "+tr(talking_to.definition.role) if is_instance_valid(talking_to) else tr(dialogue_title_source)
		show_dialogue_line()
		for button in dialogue_offers.get_children():
			if button.has_meta("side_id"):
				button.text = tr("Accept: %s") % tr(quest_log.side_definition(button.get_meta("side_id")).title)
	update_interaction()

func open_journal() -> void:
	refresh_quests()
	set_paused(true)
	pause_panel.hide()
	journal_panel.show()

func close_journal() -> void:
	journal_panel.hide()
	set_paused(false)

func spawn_villagers() -> void:
	var positions := {"esme":Vector3(-9,0,1),"bram":Vector3(8,0,-4),"mira":Vector3(-3,0,-16)}
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/npcs.json"))
	for id in data:
		if data[id].has("at"): positions[id] = $Courtyard.point(data[id].at[0],data[id].at[1])
	for id in positions:
		var npc: StaticBody3D = load("res://scenes/npc.tscn").instantiate()
		npc.npc_id = id
		npc.position = positions[id]
		npc.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(npc)

func build_dialogue_ui() -> void:
	interaction_label = Style.label("",21,Style.GOLD)
	hud.add_child(interaction_label)
	interaction_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	interaction_label.offset_left = -260
	interaction_label.offset_right = 260
	interaction_label.offset_top = -75
	interaction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dialogue_panel = PanelContainer.new()
	hud.get_parent().add_child(dialogue_panel)
	dialogue_panel.theme = hud.theme
	dialogue_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	dialogue_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dialogue_panel.offset_left = -440
	dialogue_panel.offset_right = 440
	dialogue_panel.offset_top = -280
	dialogue_panel.offset_bottom = -35
	var style := StyleBoxFlat.new()
	style.bg_color = Color("203c40")
	style.border_color = Style.GOLD
	style.set_border_width_all(2)
	style.set_content_margin_all(25)
	style.set_corner_radius_all(8)
	dialogue_panel.add_theme_stylebox_override("panel",style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",12)
	dialogue_panel.add_child(column)
	dialogue_name = Style.label("",24,Style.GOLD)
	column.add_child(dialogue_name)
	dialogue_text = Style.label("",22)
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_text.custom_minimum_size = Vector2(820,60)
	column.add_child(dialogue_text)
	dialogue_counter = Style.label("",16,Style.MUTED)
	column.add_child(dialogue_counter)
	dialogue_offers = VBoxContainer.new()
	column.add_child(dialogue_offers)
	var actions := HBoxContainer.new()
	column.add_child(actions)
	actions.add_child(Style.button("Continue",advance_dialogue))
	actions.add_child(Style.button("Leave",close_dialogue))
	dialogue_panel.hide()

func can_interact(target: Node3D) -> bool:
	if not is_instance_valid(target) or player.global_position.distance_to(target.global_position)>2.8:
		return false
	var from := player.global_position+Vector3(0,1.2,0)
	var to := target.global_position+Vector3(0,1.2,0)
	var query := PhysicsRayQueryParameters3D.create(from,to,1)
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider==target or target.is_ancestor_of(hit.collider)

func update_interaction() -> void:
	nearest_interactable = null
	var best := 2.8
	for target in get_tree().get_nodes_in_group("interactable"):
		var distance: float = player.global_position.distance_to(target.global_position)
		if distance<best and can_interact(target):
			nearest_interactable = target
			best = distance
	interaction_label.text = nearest_interactable.prompt() if nearest_interactable!=null else ""

func open_dialogue(npc: Node3D) -> void:
	if not can_interact(npc):
		return
	if npc.npc_id=="lark" and not ("hunter_0" in defeated_ids and "hunter_1" in defeated_ids):
		notify("Drive off the two creatures around Lark’s camp first.")
		return
	talking_to = npc
	var facing := player.global_position-npc.global_position
	npc.rotation.y = atan2(-facing.x,-facing.z)
	dialogue_lines = npc.definition.lines.duplicate()
	var key := quest_log.dialogue_key()
	if npc.definition.quest_lines.has(key):
		dialogue_lines = npc.definition.quest_lines[key].duplicate()
	for child in dialogue_offers.get_children():
		dialogue_offers.remove_child(child)
		child.queue_free()
	for entry in quest_log.available_sides(npc.npc_id):
		var button := Style.button(tr("Accept: %s") % tr(entry.title),func(): accept_side_quest(entry.id))
		button.set_meta("side_id",entry.id)
		button.custom_minimum_size = Vector2(320,40)
		button.add_theme_font_size_override("font_size",17)
		dialogue_offers.add_child(button)
		dialogue_lines.append(entry.offer)
	if npc.npc_id=="bram":
		var forge_button := Style.button("Open forge",func(): open_forge(npc))
		forge_button.name = "OpenForgeButton"
		forge_button.custom_minimum_size = Vector2(320,40)
		forge_button.add_theme_font_size_override("font_size",17)
		dialogue_offers.add_child(forge_button)
	if npc.definition.has("lore"):
		var lore_button := Style.button("Ask about the past",func():
			open_text(npc.display_name,npc.definition.lore.duplicate(),Callable()))
		lore_button.custom_minimum_size = Vector2(320,40)
		lore_button.add_theme_font_size_override("font_size",17)
		dialogue_offers.add_child(lore_button)
	dialogue_index = 0
	dialogue_name.text = tr(npc.display_name) + "  /  " + tr(npc.definition.role)
	set_paused(true)
	pause_panel.hide()
	dialogue_panel.show()
	show_dialogue_line()

func open_text(title: String, lines: Array, completed: Callable) -> void:
	for child in dialogue_offers.get_children():
		dialogue_offers.remove_child(child)
		child.queue_free()
	talking_to = null
	note_finished = completed
	dialogue_lines = lines.map(func(line: String): return Localisation.source_key(line))
	dialogue_index = 0
	dialogue_title_source = Localisation.source_key(title)
	dialogue_name.text = tr(dialogue_title_source)
	set_paused(true)
	pause_panel.hide()
	dialogue_panel.show()
	show_dialogue_line()

func accept_side_quest(id: String) -> void:
	if not is_instance_valid(talking_to) or not quest_log.side_definition(id).get("giver","")==talking_to.npc_id: return
	if quest_log.accept_side(id):
		quest_log.sync_items(inventory.items)
		close_dialogue()
		AudioDirector.play_sfx(hud,"quest_accept")
		notify("Accepted: %s",[quest_log.side_definition(id).title])

func show_dialogue_line() -> void:
	dialogue_text.text = tr(dialogue_lines[dialogue_index])
	dialogue_counter.text = tr("%d / %d    •    %s Continue    Esc Leave") % [dialogue_index+1,dialogue_lines.size(),ControlBindings.binding_text("interact")]

func advance_dialogue() -> void:
	dialogue_index += 1
	if dialogue_index>=dialogue_lines.size():
		var id: String = talking_to.npc_id if is_instance_valid(talking_to) else ""
		var completed := note_finished
		var upgrading := id=="bram" and quest_log.dialogue_key()=="homecoming:0"
		close_dialogue()
		if upgrading and inventory.count("windward_blade")==0: inventory.add_item("windward_blade",1)
		if not id.is_empty():
			var previous := quest_log.dialogue_key()
			quest_log.record_event("talk",id)
			if previous!=quest_log.dialogue_key(): AudioDirector.play_sfx(hud,"quest_accept")
		elif completed.is_valid(): completed.call()
	else:
		show_dialogue_line()

func close_dialogue() -> void:
	dialogue_panel.hide()
	talking_to = null
	note_finished = Callable()
	set_paused(false)

func build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Control.new()
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.theme = Style.make_theme()
	var top_backing := ColorRect.new()
	hud.add_child(top_backing)
	top_backing.position = Vector2(20,18)
	top_backing.size = Vector2(266,77)
	top_backing.color = Color(0.05,0.12,0.14,0.9)
	top_backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := VBoxContainer.new()
	hud.add_child(top)
	top.position = Vector2(28,25)
	status_label = Style.label("",14,Style.MUTED)
	top.add_child(status_label)
	pause_menu = AdventurePauseMenu.new()
	pause_menu.game = self
	layer.add_child(pause_menu)
	pause_panel = pause_menu
	resume_button = pause_menu.resume_button

func _process(_delta: float) -> void:
	toast_label.visible = toast_time>0
	if not get_tree().paused:
		AudioDirector.world_update(self,_delta)
		toast_time = maxf(0,toast_time-_delta)
		damage_time = maxf(0,damage_time-_delta)
		damage_feedback.color.a = damage_time*0.6
		update_interaction()
		var target: Node3D = player.targeting.target
		if chapter!=null and is_instance_valid(chapter.guardian) and not chapter.guardian.dead and player.global_position.distance_to(chapter.guardian.global_position)<14:
			target = chapter.guardian
		target_bar.visible = is_instance_valid(target) and not target.dead
		target_status.visible = target_bar.visible
		if target_bar.visible:
			target_bar.max_value = target.max_health
			target_bar.value = target.health
			target_status.text = tr(str(target.NAMES[target.enemy_type]))+"  /  "+tr("STAGGERED" if target.state=="stagger" else "HEAVY STRIKE" if target.state=="windup" and target.attack_kind=="heavy" else "TARGET LOCKED")
		if player.health<=25:
			damage_feedback.color.a = maxf(damage_feedback.color.a,0.05+sin(Time.get_ticks_msec()*0.004)*0.025)

func _unhandled_input(event: InputEvent) -> void:
	if death_panel.visible:
		get_viewport().set_input_as_handled()
		return
	if get_tree().paused and pause_panel.visible:
		if event.is_action_pressed("pause"):
			pause_menu.handle_escape()
			get_viewport().set_input_as_handled()
		return
	if inventory_panel.visible:
		if event.is_action_pressed("pause") or event.is_action_pressed("inventory"):
			close_inventory()
		get_viewport().set_input_as_handled()
		return
	if forge_panel.visible:
		if event.is_action_pressed("pause"): close_forge()
		get_viewport().set_input_as_handled()
		return
	if journal_panel.visible:
		if event.is_action_pressed("pause") or event.is_action_pressed("journal"):
			close_journal()
		get_viewport().set_input_as_handled()
		return
	if dialogue_panel.visible:
		if event.is_action_pressed("pause"):
			close_dialogue()
		elif event.is_action_pressed("interact"):
			advance_dialogue()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("journal") and not get_tree().paused:
		open_journal()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("inventory") and not get_tree().paused:
		open_inventory()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("heal") and not get_tree().paused:
		drink_tonic()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact") and not get_tree().paused and nearest_interactable!=null:
		nearest_interactable.interact(self)
		get_viewport().set_input_as_handled()
	if event.is_action_pressed("pause"):
		set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()

func set_paused(value: bool) -> void:
	if not is_instance_valid(pause_panel):
		return
	get_tree().paused = value
	player.controls_enabled = not value
	ControlBindings.release_actions()
	pause_panel.visible = value
	hud.visible = not value
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED
	if value:
		pause_menu.show_main()
		resume_button.grab_focus()

func return_to_menu() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func apply_preferences() -> void:
	player.config.mouse_sensitivity = Preferences.values.sensitivity
	player.config.follow_distance = Preferences.values.camera_distance
	if populate_adventure:
		Preferences.apply_world($Courtyard)

func spawn_checkpoints() -> void:
	for id in CHECKPOINTS:
		var marker: Node3D = load("res://scenes/checkpoint.tscn").instantiate()
		marker.checkpoint_id = id
		marker.title = id.capitalize()+" waystone"
		marker.position = $Courtyard.point(CHECKPOINTS[id].x,CHECKPOINTS[id].y)
		marker.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(marker)
	update_checkpoint()

func update_checkpoint() -> void:
	for marker in get_tree().get_nodes_in_group("checkpoints"):
		if not is_ancestor_of(marker):
			continue
		marker.set_active(marker.checkpoint_id==active_checkpoint)
		if marker.checkpoint_id==active_checkpoint:
			var at: Vector3 = marker.respawn_position
			player.spawn_position = $Courtyard.point(at.x,at.z,0.03)

func activate_checkpoint(marker: Node3D) -> void:
	if not can_interact(marker) or player.dead:
		return
	AudioDirector.play_sfx(marker,"checkpoint")
	active_checkpoint = marker.checkpoint_id
	if not active_checkpoint in activated_checkpoints:
		activated_checkpoints.append(active_checkpoint)
	update_checkpoint()
	player.heal(player.max_health)
	save_game()
	notify("%s: %s",[marker.title,save_store.last_message])

func snapshot() -> Dictionary:
	return AdventureSessionState.capture(self)

func has_unsaved_progress() -> bool:
	return last_saved_snapshot.is_empty() or JSON.stringify(snapshot())!=last_saved_snapshot

func safe_position(at: Vector3, chapter_state: Dictionary = {}, expedition_state: Dictionary = {}) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.32
	shape.height = 1.74
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY,at+Vector3.UP*0.9)
	query.collision_mask = 1
	query.exclude = [player.get_rid()]
	if chapter!=null:
		if chapter_state.get("gate",false): query.exclude.append(chapter.gate.get_rid())
		if chapter_state.get("shortcut",false): query.exclude.append(chapter.shortcut.get_rid())
	if expedition!=null and expedition_state.get("seal_open",false): query.exclude.append(expedition.ward_gate.get_rid())
	for floor_body in get_tree().get_nodes_in_group("solid_terrain"):
		query.exclude.append(floor_body.get_rid())
	if not get_world_3d().direct_space_state.intersect_shape(query).is_empty():
		return false
	var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.2,at-Vector3.UP*0.7,1)
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func save_game() -> bool:
	if player.dead or not player.is_on_floor() or dialogue_panel.visible or player.actions.state!="move" or player.attack_windup>0 or player.attack_cooldown>0:
		save_store.last_message = "Rest on solid ground and finish your attack or conversation before saving."
		return false
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy.dead and enemy.global_position.distance_to(player.global_position)<7.0:
			save_store.last_message = "Move away from enemies before saving."
			return false
	var data := snapshot()
	if not AdventureSessionState.valid(data,self) or not safe_position(player.position):
		save_store.last_message = "This position cannot be saved safely."
		return false
	var saved := save_store.write(data)
	if saved:
		last_saved_snapshot = JSON.stringify(data)
	notify(save_store.last_message)
	return saved

func load_game() -> bool:
	var state := save_store.read_latest()
	if state.is_empty():
		return false
	state = relocate_boundary_save(state)
	if not AdventureSessionState.valid(state,self) or not safe_position(AdventureSessionState.to_vector(state.position),state.get("chapter",{}),state.get("expedition",{})):
		state = save_store.decode(save_store.path+".bak")
		state = relocate_boundary_save(state)
		if state.is_empty() or not AdventureSessionState.valid(state,self) or not safe_position(AdventureSessionState.to_vector(state.position),state.get("chapter",{}),state.get("expedition",{})):
			save_store.last_message = "Save data is incompatible or has an unsafe position. Current journey kept."
			return false
		save_store.last_message = "Recovered the previous valid save."
	for panel in [dialogue_panel,journal_panel,inventory_panel,forge_panel,death_panel]:
		panel.hide()
	talking_to = null
	nearest_interactable = null
	AdventureSessionState.restore(self,state)
	AudioDirector.world_update(self,0.0)
	last_saved_snapshot = JSON.stringify(snapshot())
	notify(save_store.last_message)
	return true

func relocate_boundary_save(state: Dictionary) -> Dictionary:
	# Old saves may stand exactly where the new perimeter cliffs were installed.
	# Preserve all progression, relocating only that obsolete standing position.
	if state.is_empty() or not AdventureSessionState.valid(state,self): return state
	var at := AdventureSessionState.to_vector(state.position)
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.8
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY,at+Vector3.UP*0.9)
	query.collision_mask = 1
	for hit in get_world_3d().direct_space_state.intersect_shape(query):
		if hit.collider.is_in_group("solid_boundary"):
			var replacement := state.duplicate(true)
			# The original village spawn is a stable, clear migration landing point.
			var spawn: Vector3 = get_node("Courtyard").point(0,14,0.05)
			replacement.position = [spawn.x,spawn.y,spawn.z]
			save_store.last_message = "Loaded progress; moved an old map-edge position safely into the village."
			return replacement
	return state

func load_from_menu() -> void:
	set_paused(true)
	load_game()
	pause_menu.feedback.text = save_store.last_message
