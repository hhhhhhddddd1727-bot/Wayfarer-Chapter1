extends Node3D
const Style = preload("res://scripts/ui_style.gd")
var start_button: Button
var exit_button: Button
var settings_button: Button
var replay_button: Button
var settings_panel: Control
var menu_root: Control
var transitioning := false

func _ready() -> void:
 AudioDirector.scene_mode = "menu"
 AudioDirector.encounter_hold = 0
 AudioDirector.request("menu")
 get_tree().paused = false
 Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
 var backdrop := preload("res://scripts/cinematic/title_backdrop.gd").new()
 backdrop.name = "TitleBackdrop"
 add_child(backdrop)
 var layer := CanvasLayer.new()
 add_child(layer)
 var root := Control.new()
 menu_root = root
 layer.add_child(root)
 root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 root.theme = Style.make_theme()
 var shade := TextureRect.new()
 root.add_child(shade)
 shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
 var gradient := Gradient.new()
 gradient.offsets = PackedFloat32Array([0,.30,.65,1])
 gradient.colors = PackedColorArray([Color(.025,.04,.065,.94),Color(.025,.04,.065,.80),Color(.025,.04,.065,.08),Color(0,0,0,0)])
 var texture := GradientTexture2D.new()
 texture.gradient = gradient
 texture.width = 256
 texture.height = 2
 texture.fill_to = Vector2(1,0)
 shade.texture = texture
 var margin := MarginContainer.new()
 root.add_child(margin)
 margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
 margin.add_theme_constant_override("margin_left",70)
 margin.add_theme_constant_override("margin_top",64)
 margin.add_theme_constant_override("margin_bottom",45)
 var column := VBoxContainer.new()
 column.custom_minimum_size.x = 440
 column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
 column.add_theme_constant_override("separation",10)
 margin.add_child(column)
 column.add_child(Style.label("W A Y F A R E R",46,Style.GOLD))
 column.add_child(Style.label("grand.subtitle",22))
 column.add_child(Style.label("title.chapter",15,Style.MUTED))
 var spacer := Control.new()
 spacer.custom_minimum_size.y = 22
 column.add_child(spacer)
 start_button = menu_button(column,"title.new_game",start_game)
 var store := AdventureSaveStore.new()
 if not store.read_latest().is_empty():
  menu_button(column,"Continue saved journey",func():
   get_tree().set_meta("wayfarer_load_on_start",true)
   start_game())
 replay_button = menu_button(column,"grand.replay",replay_opening)
 settings_button = menu_button(column,"Settings",open_settings)
 exit_button = menu_button(column,"Exit",exit_game)
 var stretch := Control.new()
 stretch.size_flags_vertical = Control.SIZE_EXPAND_FILL
 column.add_child(stretch)
 var selector := Localisation.selector()
 selector.custom_minimum_size = Vector2(330,42)
 selector.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
 column.add_child(selector)
 column.add_child(Style.label("title.invitation",16,Style.MUTED))
 start_button.grab_focus()

func menu_button(parent: Node,text: String,callback: Callable) -> Button:
 var button := Style.button(text,callback)
 button.custom_minimum_size = Vector2(330,46)
 button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
 button.alignment = HORIZONTAL_ALIGNMENT_LEFT
 parent.add_child(button)
 for state in ["normal","hover","pressed","focus"]:
  var box := button.get_theme_stylebox(state).duplicate() as StyleBoxFlat
  box.bg_color = Color(.08,.13,.17,.55) if state in ["normal","focus"] else Color("b78c53")
  box.border_color = Style.GOLD if state=="focus" else Color(.70,.61,.44,.4)
  box.content_margin_top = 8
  box.content_margin_bottom = 8
  button.add_theme_stylebox_override(state,box)
 return button

func open_settings() -> void:
 if settings_panel!=null: return
 settings_panel = preload("res://scripts/pause_menu.gd").new()
 settings_panel.menu_mode = true
 settings_panel.close_requested.connect(close_settings)
 menu_root.hide()
 var layer := CanvasLayer.new()
 layer.name = "TitleSettings"
 add_child(layer)
 layer.add_child(settings_panel)

func close_settings() -> void:
 var layer := settings_panel.get_parent()
 settings_panel = null
 remove_child(layer)
 layer.queue_free()
 menu_root.show()
 settings_button.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
 if settings_panel==null: return
 if event.is_action_pressed("pause") or (event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE):
  settings_panel.handle_escape()
  get_viewport().set_input_as_handled()

func replay_opening() -> void:
 if transitioning: return
 transitioning = true
 get_tree().set_meta("wayfarer_cinematic_replay",true)
 get_tree().change_scene_to_file("res://scenes/opening_cinematic.tscn")

func start_game() -> void:
 if transitioning: return
 transitioning = true
 get_tree().change_scene_to_file("res://scenes/game.tscn" if get_tree().has_meta("wayfarer_load_on_start") else "res://scenes/opening_cinematic.tscn")

func exit_game() -> void:
 get_tree().quit()
