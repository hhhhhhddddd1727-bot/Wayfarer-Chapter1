extends Control
class_name AdventurePauseMenu
signal close_requested
const Style = preload("res://scripts/ui_style.gd")
var game: Node
var panel: PanelContainer
var column: VBoxContainer
var resume_button: Button
var feedback: Label
var page := "main"
var confirmation_action: Callable
var buttons: Dictionary = {}
var settings_body: VBoxContainer
var controls_origin := "main"
var rebind_action := ""
var rebind_event: InputEvent
var menu_mode := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Style.make_theme()
	for state in ["normal","hover","pressed","focus"]:
		var box := theme.get_stylebox(state,"Button").duplicate()
		box.content_margin_top = 10
		box.content_margin_bottom = 10
		theme.set_stylebox(state,"Button",box)
	var shade := ColorRect.new()
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.025,0.055,0.075,0.80)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel = PanelContainer.new()
	panel.custom_minimum_size.x = 550
	center.add_child(panel)
	var box := StyleBoxFlat.new()
	box.bg_color = Color("173039")
	box.border_color = Color("bba276")
	box.set_border_width_all(2)
	box.set_corner_radius_all(14)
	box.set_content_margin_all(28)
	box.shadow_color = Color(0,0,0,0.45)
	box.shadow_size = 14
	panel.add_theme_stylebox_override("panel",box)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation",8)
	panel.add_child(column)
	if menu_mode: show_settings()
	else: show_main()
	Localisation.language_changed.connect(func(): call_deferred("refresh_language"))
	ControlBindings.captured.connect(on_binding_captured)
	ControlBindings.capture_cancelled.connect(show_keybindings)

func clear(title: String, subtitle: String) -> void:
	settings_body = null
	for child in column.get_children():
		column.remove_child(child)
		child.queue_free()
	buttons.clear()
	var heading := Style.label(title,32)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	var sub := Style.label(subtitle,16,Style.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(sub)
	var divider := Style.label("────────   ◆   ────────",18,Style.GOLD)
	divider.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(divider)

func action(text: String, callback: Callable) -> Button:
	var button := Style.button(text,callback)
	button.custom_minimum_size = Vector2(490,46)
	column.add_child(button)
	buttons[text] = button
	return button

func add_feedback(message: String = "") -> void:
	feedback = Style.label(message,16,Style.GOLD)
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback.custom_minimum_size.x = 490
	feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(feedback)

func show_main() -> void:
	if menu_mode:
		close_requested.emit()
		return
	page = "main"
	clear("WAYFARER — PAUSED","Take a breath. The forest can wait.")
	resume_button = action("Resume Game",func(): game.set_paused(false))
	game.resume_button = resume_button
	action("Save Game",func(): game.save_game(); feedback.text = game.save_store.last_message)
	action("Load Game",func(): request_load())
	action("Settings",show_settings)
	action("Controls",show_controls)
	action("Return to Main Menu",func(): request_exit(false))
	action("Quit Game",func(): request_exit(true))
	add_feedback("Save your journey before leaving.")
	resume_button.grab_focus()

func handle_escape() -> void:
	if page=="main":
		game.set_paused(false)
	elif page in ["keybindings","binding_conflict","binding_reset"]:
		if page=="keybindings":
			show_controls()
		else:
			show_keybindings()
	elif page=="controls" and controls_origin=="settings":
		show_settings()
	else:
		show_main()

func request_exit(quit_game: bool) -> void:
	var callback := func():
		if quit_game:
			get_tree().quit()
		else:
			game.return_to_menu()
	if game.has_unsaved_progress():
		confirm("Leave this journey?","Unsaved progress will be lost. Your last save is kept.",callback)
	else:
		callback.call()

func request_load() -> void:
	if game.has_unsaved_progress():
		confirm("Load your saved journey?","Loading replaces unsaved progress.",func(): finish_load())
	else:
		finish_load()

func finish_load() -> void:
	game.load_game()
	show_main()
	feedback.text = game.save_store.last_message

func confirm(title: String, message: String, callback: Callable) -> void:
	page = "confirm"
	confirmation_action = callback
	clear(title,message)
	action("Confirm",callback)
	action("Go Back",show_main).grab_focus()

func setting_slider(label: String, key: String, minimum: float, maximum: float, step: float) -> void:
	var row := HBoxContainer.new()
	(settings_body if settings_body!=null else column).add_child(row)
	var name_label := Style.label(label,18)
	name_label.custom_minimum_size.x = 195
	row.add_child(name_label)
	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(235,30)
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.value = Preferences.values[key]
	row.add_child(slider)
	slider.value_changed.connect(func(value: float):
		Preferences.set_value(key,value)
		feedback.text = "Settings saved." if Preferences.last_error.is_empty() else Preferences.last_error)

func show_settings() -> void:
	page = "settings"
	clear("SETTINGS","Changes apply immediately and are remembered.")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(490,305)
	column.add_child(scroll)
	settings_body = VBoxContainer.new()
	settings_body.custom_minimum_size.x = 465
	settings_body.add_theme_constant_override("separation",8)
	scroll.add_child(settings_body)
	settings_body.add_child(Style.label("Language / 语言",18))
	settings_body.add_child(Localisation.selector())
	setting_slider("Master volume","master",0,1,0.01)
	setting_slider("Music volume","music",0,1,0.01)
	setting_slider("Sound effects","sfx",0,1,0.01)
	setting_slider("Mouse sensitivity","sensitivity",0.0005,0.006,0.0001)
	setting_slider("Camera distance","camera_distance",3,8,0.1)
	setting_slider("Camera shake","shake",0,1,0.05)
	setting_slider("Map size","minimap_size",180,280,10)
	for entry in [["Show minimap","minimap_visible"],["Rotate minimap","minimap_rotate"]]:
		var toggle := CheckButton.new()
		toggle.text = entry[0]
		toggle.button_pressed = Preferences.values[entry[1]]
		settings_body.add_child(toggle)
		toggle.toggled.connect(func(value: bool): Preferences.set_value(entry[1],value))
	var fullscreen := CheckButton.new()
	fullscreen.text = "Fullscreen"
	fullscreen.button_pressed = Preferences.values.fullscreen
	settings_body.add_child(fullscreen)
	fullscreen.toggled.connect(func(value: bool): Preferences.set_value("fullscreen",value))
	var resolution := OptionButton.new()
	for size in [Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]:
		resolution.add_item(tr("Resolution   %d × %d") % [size.x,size.y])
		if Preferences.values.resolution==size:
			resolution.selected = resolution.item_count-1
	settings_body.add_child(resolution)
	resolution.item_selected.connect(func(index: int): Preferences.set_value("resolution",[Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)][index]))
	var quality := OptionButton.new()
	for value in ["Low","Balanced","High"]:
		quality.add_item(tr("Graphics   %s") % tr(value))
		if Preferences.values.quality==value:
			quality.selected = quality.item_count-1
	settings_body.add_child(quality)
	quality.item_selected.connect(func(index: int): Preferences.set_value("quality",["Low","Balanced","High"][index]))
	action("Controls",func(): controls_origin = "settings"; show_controls())
	action("Back",show_main)
	add_feedback("Windowed sizes are limited to the available desktop.")

static func binding(action_name: String) -> String:
	return ControlBindings.binding_text(action_name)

func show_controls() -> void:
	page = "controls"
	clear("CONTROLS","Your current bindings")
	var body := scrolling_list(310)
	for action_name in ControlBindings.ordered_actions():
		body.add_child(Style.label(ControlBindings.label(action_name)+"  —  "+binding(action_name),18))
	body.add_child(Style.label("Camera  —  Mouse",18))
	action("Keybindings",show_keybindings)
	action("Back",func(): show_settings() if controls_origin=="settings" else show_main()).grab_focus()
	add_feedback("Escape is always available for menu navigation.")

func scrolling_list(height: float) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(490,height)
	column.add_child(scroll)
	var body := VBoxContainer.new()
	body.custom_minimum_size.x = 465
	body.add_theme_constant_override("separation",8)
	scroll.add_child(body)
	return body

func show_keybindings() -> void:
	page = "keybindings"
	clear("KEYBINDINGS","Changes apply immediately. Escape always navigates menus.")
	var body := scrolling_list(320)
	var previous_category := ""
	for action_name in ControlBindings.ordered_actions():
		var category: String = ControlBindings.LABELS[action_name][0] if ControlBindings.LABELS.has(action_name) else "Other"
		if category!=previous_category:
			body.add_child(Style.label(tr(category.to_upper()),18,Style.GOLD))
			previous_category = category
		var row := HBoxContainer.new()
		body.add_child(row)
		var label := Style.label(ControlBindings.label(action_name),16)
		label.custom_minimum_size.x = 170
		row.add_child(label)
		var current := Style.label(binding(action_name),15,Style.MUTED)
		current.custom_minimum_size.x = 160
		current.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(current)
		var rebind := Style.button("Rebind",func(): begin_rebind(action_name))
		rebind.custom_minimum_size = Vector2(96,36)
		rebind.add_theme_font_size_override("font_size",16)
		row.add_child(rebind)
	action("Reset to Defaults",func():
		confirm("Reset every control?","All custom controls will be replaced by defaults.",func(): ControlBindings.reset_defaults(); show_keybindings(); feedback.text = ControlBindings.last_message)
		page = "binding_reset")
	action("Back",show_controls)
	add_feedback("Keyboard positions, modifier combinations and mouse buttons are supported.")

func begin_rebind(action_name: String) -> void:
	page = "capture"
	clear(tr("REBIND %s") % ControlBindings.label(action_name),"Press any key or mouse button…")
	add_feedback("Escape cancels. Hold a modifier with a key, or release it to bind it alone.")
	ControlBindings.begin_capture(action_name)

func on_binding_captured(action_name: String, event: InputEvent) -> void:
	var others: Array[String] = ControlBindings.conflicts(action_name,event)
	if others.is_empty():
		ControlBindings.rebind(action_name,event)
		show_keybindings()
		feedback.text = ControlBindings.last_message
		return
	rebind_action = action_name
	rebind_event = event
	page = "binding_conflict"
	var names: Array[String] = []
	for other in others:
		names.append(ControlBindings.label(other))
	clear("INPUT ALREADY ASSIGNED",tr("%s is assigned to %s.") % [ControlBindings.event_text(event),", ".join(names)])
	action("Replace Binding",func():
		ControlBindings.rebind(rebind_action,rebind_event,true)
		show_keybindings()
		feedback.text = ControlBindings.last_message)
	action("Cancel",show_keybindings).grab_focus()

func refresh_language() -> void:
	match page:
		"main": show_main()
		"settings": show_settings()
		"controls": show_controls()
		"keybindings": show_keybindings()
