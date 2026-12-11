extends SceneTree
var checks := 0
var failures := 0
func _initialize():call_deferred("run")
func check(ok: bool,label: String):
 checks += 1
 print("TITLE: ",label," -> ",ok)
 if not ok:failures += 1;push_error(label)
func frames(n: int = 5):
 for i in n:await process_frame
 await create_timer(0,true).timeout
func capture(label: String):
 if DisplayServer.get_name()=="headless":return
 RenderingServer.force_draw(false)
 var suffix := "-compatibility" if RenderingServer.get_current_rendering_method()=="gl_compatibility" else ""
 var dir := "res://evidence/grand-opening/title-pass"
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
 root.get_texture().get_image().save_png(dir+"/"+label+suffix+".png")
func escape():
 var event := InputEventKey.new()
 event.keycode = KEY_ESCAPE
 event.physical_keycode = KEY_ESCAPE
 event.pressed = true
 Input.parse_input_event(event)
 await frames()
 event.pressed = false
 Input.parse_input_event(event)
 await frames()
func run():
 var prefs := root.get_node("Preferences")
 var bindings := root.get_node("ControlBindings")
 var old_values: Dictionary = prefs.values.duplicate(true)
 var old_path: String = prefs.config_path
 var old_bindings: Dictionary = bindings.bindings.duplicate(true)
 var old_binding_path: String = bindings.config_path
 prefs.config_path = "user://test_runs/title_%d/preferences.cfg" % Time.get_ticks_usec()
 bindings.config_path = prefs.config_path.get_base_dir()+"/bindings.json"
 prefs.values = prefs.DEFAULTS.duplicate(true)
 prefs.apply()
 root.get_node("Localisation").apply_preferences()
 bindings.bindings = bindings.defaults.duplicate(true)
 bindings.apply()
 change_scene_to_file("res://scenes/main_menu.tscn")
 await frames(12)
 var menu: Node3D = current_scene
 var backdrop := menu.get_node("TitleBackdrop")
 check(backdrop.capital.city!=null and backdrop.capital.hall==null,"title reuses capital only, without building the complete cinematic")
 check(backdrop.capital.city_buildings.size()==107,"title uses the actual Valedorn architectural landmark/wards")
 check(backdrop.hero.with_sword==false and backdrop.hero.skeleton.get_bone_count()==65,"same traveler overlooks capital with undrawn weapon")
 check(menu.start_button.get_global_rect().size.x<400,"menu leaves the 3D composition visible")
 check(menu.start_button.has_focus(),"keyboard starts on New Game")
 var first: Vector3 = backdrop.camera.position
 await create_timer(.3,true).timeout
 check(first.distance_to(backdrop.camera.position)>0,"title has live bounded camera motion")
 await capture("menu-en")
 menu.settings_button.pressed.emit()
 await frames()
 var panel: Control = menu.settings_panel
 check(panel.page=="settings" and not menu.menu_root.visible,"settings available before starting gameplay")
 check(not paused,"title settings do not pause the scene or stop its music")
 prefs.set_value("music",.2)
 check(absf(prefs.values.music-.2)<.001 and FileAccess.file_exists(prefs.config_path),"settings persist only to the isolated test profile")
 await capture("settings-en")
 root.get_node("Localisation").set_language("zh_CN")
 await frames()
 check(TranslationServer.translate("title.new_game")=="开始新游戏","new menu strings translate live")
 check(panel.page=="settings","language refresh retains settings page")
 await escape()
 check(menu.settings_panel==null and menu.settings_button.has_focus(),"permanent Escape closes settings and restores menu focus")
 await capture("menu-zh")
 menu.open_settings()
 await frames()
 panel = menu.settings_panel
 panel.controls_origin = "settings"
 panel.show_controls()
 await frames()
 panel.show_keybindings()
 await frames()
 check(panel.page=="keybindings","existing customizable controls available from title settings")
 panel.begin_rebind("dodge")
 await frames()
 await escape()
 check(panel.page=="keybindings" and bindings.capture_action=="","Escape cancels capture before navigating menus")
 await escape()
 check(panel.page=="controls","Escape returns from bindings to controls")
 await escape()
 check(panel.page=="settings","Escape returns controls to title settings")
 await escape()
 check(menu.settings_panel==null,"Escape returns to title after controls")
 root.get_node("Localisation").set_language("en")
 await frames()
 menu.replay_button.pressed.emit()
 await frames(5)
 check(current_scene.name=="Opening" and current_scene.replay,"title replay enters real opening in replay mode")
 current_scene.skip_button.pressed.emit()
 while current_scene.name=="Opening":await process_frame
 await frames()
 check(current_scene.name=="MainMenu","replay skip returns to redesigned title")
 current_scene.start_button.pressed.emit()
 await frames(5)
 check(current_scene.name=="Opening" and not current_scene.replay,"New Game enters opening rather than bypassing it")
 current_scene.skip_button.pressed.emit()
 while current_scene.name=="Opening":await process_frame
 await frames()
 check(current_scene.name=="Game" and current_scene.player.controls_enabled,"new-game skip reaches the existing playable chapter")
 prefs.values = old_values
 prefs.config_path = old_path
 prefs.apply()
 root.get_node("Localisation").apply_preferences()
 bindings.bindings = old_bindings
 bindings.config_path = old_binding_path
 bindings.apply()
 print("TITLE_RESULT: %d checks, %d failures" % [checks,failures])
 quit(1 if failures else 0)
