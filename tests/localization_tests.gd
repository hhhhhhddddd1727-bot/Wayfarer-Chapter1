extends SceneTree

var game: Node3D
var checks := 0
var failures := 0
var locale: Node
var prefs: Node
var saved_preferences: Dictionary
var saved_path: String
var saved_bindings: Dictionary
const Style = preload("res://scripts/ui_style.gd")

func _initialize(): call_deferred("run")
func frames(count: int = 3):
	for i in count:
		await physics_frame
		await process_frame
		await create_timer(0).timeout
func check(ok: bool, description: String):
	checks += 1
	print("LOCALIZATION: ",description," -> ",ok)
	if not ok:
		failures += 1
		push_error(description)
func capture(page: String):
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://test-artifacts/locale-"+locale.language+"-"+page+".png")
func visible_content(value: Variant, active := false) -> Array[String]:
	var result: Array[String] = []
	if value is Dictionary:
		for key in value:
			result.append_array(visible_content(value[key],active or key in ["name","role","title","description","text","offer","body","lines","quest_lines","lore"]))
	elif value is Array:
		for entry in value: result.append_array(visible_content(entry,active))
	elif active and value is String and not value.is_empty() and value not in ["leaf","star","sun"]: result.append(value)
	return result
func bounds(panel: Control) -> bool:
	var box := panel.get_global_rect()
	return box.position.x>=0 and box.position.y>=0 and box.end.x<=1280.5 and box.end.y<=720.5
func translated_children(node: Node) -> bool:
	for child in node.get_children():
		if child is LocalizedWorldLabel and child.text==child.source_text and child.source_text.length()>1:
			print("Untranslated world label: ",child.source_text)
			return false
		if not translated_children(child): return false
	return true
func run():
	prefs = root.get_node("Preferences")
	locale = root.get_node("Localisation")
	saved_preferences = prefs.values.duplicate(true)
	saved_path = prefs.config_path
	prefs.config_path = "user://test_runs/localization/preferences.cfg"
	prefs.values = prefs.DEFAULTS.duplicate(true)
	prefs.apply()
	locale.apply_preferences()
	var bindings := root.get_node("ControlBindings")
	saved_bindings = bindings.bindings.duplicate(true)
	bindings.bindings = bindings.defaults.duplicate(true)
	bindings.apply()
	var en: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/locales/en.json"))
	var zh: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/locales/zh_CN.json"))
	check(en.size()==zh.size() and en.keys().all(func(key): return zh.has(key)),"English and Chinese catalogs have identical source identities")
	var missing: Array[String] = []
	for name in ["npcs","quests","side_quests","items","chapter_objects","expansion"]:
		for source in visible_content(JSON.parse_string(FileAccess.get_file_as_string("res://data/"+name+".json"))):
			if not zh.has(source): missing.append(source)
	check(missing.is_empty(),"every visible content field has a reviewed Chinese translation: "+str(missing))
	var placeholders_match := true
	var regex := RegEx.new()
	regex.compile("%[sd]")
	for key in en:
		var a := regex.search_all(en[key]).map(func(match): return match.get_string())
		var b := regex.search_all(zh[key]).map(func(match): return match.get_string())
		if a!=b:
			placeholders_match = false
			print("Placeholder mismatch: ",key)
	check(placeholders_match,"formatted translations preserve placeholder types and order")
	var glyphs_available := true
	for sentence in zh.values():
		for index in sentence.length():
			var code: int = sentence.unicode_at(index)
			if code>=0x4e00 and code<=0x9fff and not Style.FONT.has_char(code): glyphs_available = false
	check(glyphs_available,"bundled font covers every Chinese character in the catalog")
	var menu: Node3D = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	await frames(12)
	await capture("menu")
	locale.set_language("zh_CN")
	await frames()
	check(TranslationServer.translate("Begin adventure   →")=="开始冒险   →","main-menu source translates live")
	await capture("menu")
	current_scene.free()
	game = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.save_store.path = "user://test_runs/localization/journey.json"
	await frames(15)
	check(translated_children(game),"all world signs NPC names herbs stones and checkpoints translate with Chinese fonts")
	check("生命" in game.status_label.text and "不受欢迎" in game.objective_label.text,"health and current objective render translated formatted values")
	check("已完成" not in game.quest_log.journal_text() and "支线旅程" in game.quest_log.journal_text(),"journal status objectives and optional section translate")
	var esme: Node3D
	for npc in get_nodes_in_group("villagers"):
		if npc.npc_id=="esme": esme = npc
	game.player.position = esme.position+Vector3(0,0.05,1.5)
	game.player.velocity = Vector3.ZERO
	await frames(10)
	game.open_dialogue(esme)
	await frames()
	check("埃斯梅" in game.dialogue_name.text and "铃声沉寂" in game.dialogue_text.text and bounds(game.dialogue_panel),"Chinese conversation is translated and fits the viewport")
	await capture("dialogue")
	locale.set_language("en")
	await frames()
	check(game.dialogue_index==0 and game.dialogue_text.text==esme.definition.quest_lines["welcome:0"][0] and game.dialogue_panel.visible,"live language switch preserves open conversation and its progress")
	await capture("dialogue")
	game.close_dialogue()
	game.quest_log.completed.append("welcome")
	game.quest_log.active_index = 1
	game.quest_log.accept_side("herbalist_remedy")
	game.quest_log.accept_side("missing_hunter")
	game.quest_log.completed.append("road")
	game.quest_log.completed.append("echoes")
	game.quest_log.accept_side("broken_forge")
	game.quest_log.accept_side("lost_relic")
	game.refresh_quests()
	await frames()
	game.notify("Gathered: %s × %d",["Moonleaf sprig",2])
	locale.set_language("zh_CN")
	await frames()
	check(game.toast_label.text=="已采集：月叶草枝 × 2","active formatted pickup notifications switch language without losing values")
	check("与埃斯梅交谈" in esme.prompt(),"interaction prompt uses localized name and current input binding")
	game.inventory.add_item("tonic",2)
	game.inventory.add_item("iron_ore",3)
	game.open_inventory()
	await frames()
	game.inventory_view.select_item("iron_ore")
	check("疗伤药剂" in game.inventory_label.text and game.inventory_view.selected_name.text=="铁矿石" and bounds(game.inventory_panel),"inventory names descriptions quantities and equipment translate")
	await capture("inventory")
	game.close_inventory()
	locale.set_language("en")
	game.open_journal()
	await frames()
	check(bounds(game.journal_panel),"English journal with all four side quests fits the viewport")
	await capture("journal")
	game.close_journal()
	locale.set_language("zh_CN")
	game.open_journal()
	await frames()
	check(bounds(game.journal_panel) and "已开启宝箱：0 / 14" in game.journal_label.text,"translated journal with four tracked sides fits viewport and retains treasure count")
	await capture("journal")
	game.close_journal()
	game.set_paused(true)
	game.pause_menu.show_settings()
	await frames()
	check(bounds(game.pause_menu.panel),"Chinese settings panel fits viewport")
	await capture("settings")
	game.pause_menu.show_keybindings()
	await frames()
	check(bindings.label("attack")=="轻攻击" and bindings.binding_text("attack")=="鼠标左键" and bounds(game.pause_menu.panel),"Chinese controls and mouse binding names render in a bounded panel")
	await capture("keybindings")
	game.pause_menu.show_controls()
	await frames()
	await capture("controls")
	game.pause_menu.show_main()
	await frames()
	await capture("pause")
	prefs.load_preferences()
	check(prefs.values.language=="zh_CN","selected language survives isolated preference reload")
	locale.set_language("en")
	await frames()
	check(esme.get_children().filter(func(child): return child is LocalizedWorldLabel)[0].text=="Esme","world labels restore original English text on live switch")
	game.pause_menu.show_settings()
	await frames()
	await capture("settings")
	game.pause_menu.show_keybindings()
	await frames()
	await capture("keybindings")
	game.set_paused(false)
	game.chapter.interact(game.chapter.objects.inscription.definition)
	locale.set_language("zh_CN")
	await frames()
	check("先庇护" in game.dialogue_text.text and "誓言" in game.dialogue_name.text,"stable-key puzzle note translates while already open")
	game.close_dialogue()
	game.free()
	prefs.config_path = saved_path
	prefs.values = saved_preferences
	prefs.apply()
	locale.apply_preferences()
	bindings.bindings = saved_bindings
	bindings.apply()
	await frames()
	print("LOCALIZATION_RESULT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
