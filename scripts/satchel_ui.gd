extends VBoxContainer
class_name AdventureSatchel

const Style = preload("res://scripts/ui_style.gd")
const Icon = preload("res://scripts/item_icon.gd")
const CATEGORIES := {"all":"All","equipment":"Equipment","consumable":"Consumables","quest":"Quest items","material":"Materials","currency":"Currency"}
var game: Node3D
var selected := "traveller_sword"
var category := "all"
var summary: Label
var grid: GridContainer
var empty_label: Label
var details: VBoxContainer
var selected_icon: Control
var selected_name: Label
var description: Label
var quantity_label: Label
var stats: Label
var feedback: Label
var use_button: Button
var equip_button: Button
var close_button: Button
var item_buttons: Dictionary = {}
var category_buttons: Dictionary = {}

func _ready() -> void:
	add_theme_constant_override("separation",10)
	add_child(Style.label("Your satchel",30,Style.GOLD))
	summary = Style.label("",15,Style.MUTED)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(summary)
	var categories := HFlowContainer.new()
	categories.add_theme_constant_override("h_separation",6)
	add_child(categories)
	for id in CATEGORIES:
		var button := small_button(CATEGORIES[id],func(): category = id; refresh())
		button.custom_minimum_size = Vector2(125,38)
		categories.add_child(button)
		category_buttons[id] = button
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation",18)
	add_child(body)
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.custom_minimum_size = Vector2(548,310)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 530
	scroll.add_child(list)
	grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	list.add_child(grid)
	empty_label = Style.label("No items in this category.",17,Style.MUTED)
	list.add_child(empty_label)
	details = VBoxContainer.new()
	details.custom_minimum_size.x = 390
	details.add_theme_constant_override("separation",9)
	body.add_child(details)
	selected_icon = Icon.new()
	selected_icon.custom_minimum_size = Vector2(70,70)
	selected_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	details.add_child(selected_icon)
	selected_name = Style.label("",24,Style.GOLD)
	selected_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	selected_name.custom_minimum_size.x = 390
	details.add_child(selected_name)
	quantity_label = Style.label("",16,Style.MUTED)
	details.add_child(quantity_label)
	description = Style.label("",18)
	description.custom_minimum_size.x = 390
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(description)
	stats = Style.label("",17,Style.GOLD)
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats.custom_minimum_size.x = 390
	details.add_child(stats)
	feedback = Style.label("",16,Style.MUTED)
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback.custom_minimum_size.x = 390
	details.add_child(feedback)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation",12)
	add_child(actions)
	use_button = small_button("Use item",use_selected)
	equip_button = small_button("Equip",equip_selected)
	close_button = small_button("Close satchel",game.close_inventory)
	for button in [use_button,equip_button,close_button]:
		button.custom_minimum_size = Vector2(300,46)
		actions.add_child(button)
	refresh()

func small_button(text: String, callback: Callable) -> Button:
	var button := Style.button(text,callback)
	button.add_theme_font_size_override("font_size",16)
	button.add_theme_color_override("font_hover_color",Style.INK)
	button.add_theme_color_override("font_pressed_color",Style.INK)
	for state in ["normal","hover","pressed","focus"]:
		var style: StyleBoxFlat = game.hud.theme.get_stylebox(state,"Button").duplicate()
		if state=="hover": style.bg_color = Color("34575a")
		elif state=="pressed": style.bg_color = Color("426767")
		style.content_margin_top = 8
		style.content_margin_bottom = 8
		style.content_margin_left = 10
		style.content_margin_right = 10
		button.add_theme_stylebox_override(state,style)
	return button

func refresh() -> void:
	if not is_instance_valid(grid): return
	var bag: AdventureInventory = game.inventory
	summary.text = tr("Weapon: %s +%d  •  Healing tonic × %d  •  Coins: %d") % [tr(bag.definitions[bag.equipment.weapon].name),int(bag.upgrades[bag.equipment.weapon]),bag.count("tonic"),bag.count("coin")]
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	item_buttons.clear()
	var order: Array = bag.definitions.keys()
	var priorities := {"equipment":0,"consumable":1,"material":2,"quest":3,"key":3,"currency":4}
	order.sort_custom(func(a,b): return priorities[bag.definitions[a].kind]<priorities[bag.definitions[b].kind])
	for id in order:
		var definition: Dictionary = bag.definitions[id]
		if bag.count(id)==0 or (category!="all" and ("quest" if definition.kind=="key" else definition.kind)!=category): continue
		var button := small_button("",func(): select_item(id))
		button.custom_minimum_size = Vector2(126,116)
		grid.add_child(button)
		var margin := MarginContainer.new()
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(margin)
		margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		margin.offset_left = 6
		margin.offset_right = -6
		margin.offset_top = 6
		margin.offset_bottom = -6
		var content := VBoxContainer.new()
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_child(content)
		var icon := Icon.new()
		icon.item_id = id
		icon.custom_minimum_size = Vector2(42,42)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		content.add_child(icon)
		var name_label := Style.label(tr(definition.name),13)
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.custom_minimum_size.x = 110
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(name_label)
		var amount := Style.label(("✓  " if bag.equipped(id) else "")+"× "+str(bag.count(id)),13,Style.GOLD)
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(amount)
		item_buttons[id] = button
	for id in category_buttons:
		category_buttons[id].modulate = Style.GOLD if id==category else Color.WHITE
	empty_label.visible = item_buttons.is_empty()
	if not item_buttons.has(selected): selected = str(item_buttons.keys()[0]) if not item_buttons.is_empty() else ""
	refresh_details()

func select_item(id: String) -> void:
	selected = id
	feedback.text = ""
	refresh_details()

func refresh_details() -> void:
	var bag: AdventureInventory = game.inventory
	for id in item_buttons: item_buttons[id].modulate = Style.GOLD if id==selected else Color.WHITE
	details.visible = not selected.is_empty()
	use_button.disabled = true
	equip_button.disabled = true
	if selected.is_empty(): return
	var entry: Dictionary = bag.definitions[selected]
	selected_icon.item_id = selected
	selected_icon.queue_redraw()
	selected_name.text = tr(entry.name)
	quantity_label.text = tr("Quantity: %d  •  %s") % [bag.count(selected),tr(CATEGORIES.get("quest" if entry.kind=="key" else entry.kind,"Quest items"))]
	description.text = tr(entry.description)
	stats.text = ""
	if selected in ["traveller_sword","windward_blade"]:
		var multiplier := bag.multiplier_for(selected,int(bag.upgrades[selected]))
		stats.text = tr("Level +%d  •  Light damage %d  •  Heavy damage %d") % [int(bag.upgrades[selected]),roundi(game.player.combat_config.light_attacks[0].damage*multiplier),roundi(game.player.combat_config.heavy_attack.damage*multiplier)]
	if selected=="wayfarer_badge": stats.text = tr("Maximum stamina: %d") % (120 if bag.equipped(selected) else 100)
	use_button.disabled = entry.kind!="consumable" or game.player.health>=game.player.max_health or game.player.actions.state!="move" or not game.player.is_on_floor()
	if entry.kind=="consumable":
		feedback.text = tr("Health is already full.") if game.player.health>=game.player.max_health else tr("Return to safe ground before drinking.") if use_button.disabled else tr("Drinking returns you to gameplay; damage can interrupt it.")
	equip_button.disabled = entry.kind!="equipment" or (selected=="traveller_sword" and bag.equipped(selected))
	equip_button.text = tr("Unequip" if bag.equipped(selected) and selected!="traveller_sword" else "Equip")

func use_selected() -> void:
	if selected!="tonic" or use_button.disabled: return
	game.close_inventory()
	game.drink_tonic()

func equip_selected() -> void:
	if equip_button.disabled: return
	var bag: AdventureInventory = game.inventory
	var was_equipped := bag.equipped(selected)
	var id := selected
	var success := bag.unequip(id) if was_equipped else bag.equip(id)
	if success:
		game.get_node("/root/AudioDirector").play_sfx(game.hud,"inventory")
		feedback.text = tr("Unequipped: %s" if was_equipped else "Equipped: %s") % tr(bag.definitions[id].name)
