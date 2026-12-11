extends Node3D

const Style = preload("res://scripts/ui_style.gd")
var start_button: Button
var exit_button: Button
var transitioning: bool = false

func _ready() -> void:
	AudioDirector.scene_mode = "menu"
	AudioDirector.encounter_hold = 0
	AudioDirector.request("menu")
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(24,18,26)
	camera.look_at(Vector3(0,0,-5))
	camera.current = true
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = Style.make_theme()
	var shade := ColorRect.new()
	root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.025,0.065,0.075,0.65)
	var margin := MarginContainer.new()
	root.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right"]:
		margin.add_theme_constant_override("margin_"+side,80)
	for side in ["top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,48)
	var column := VBoxContainer.new()
	margin.add_child(column)
	column.add_theme_constant_override("separation",18)
	column.add_child(Style.label("WAYFARER   /   FERNHOLLOW",18,Style.GOLD))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)
	column.add_child(Style.label("Every journey\nbegins with a step.",52))
	column.add_child(Style.label("A forest village. A forgotten shrine. Your next step.",22,Style.MUTED))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation",16)
	column.add_child(buttons)
	start_button = Style.button("Begin adventure   →",start_game)
	exit_button = Style.button("Exit",exit_game)
	exit_button.custom_minimum_size.x = 140
	buttons.add_child(start_button)
	buttons.add_child(exit_button)
	column.add_child(Localisation.selector())
	column.add_child(Style.button("grand.replay",func():
		if transitioning: return
		transitioning = true
		get_tree().set_meta("wayfarer_cinematic_replay",true)
		get_tree().change_scene_to_file("res://scenes/opening_cinematic.tscn")))
	var store := AdventureSaveStore.new()
	if not store.read_latest().is_empty():
		column.add_child(Style.button("Continue saved journey",func():
			get_tree().set_meta("wayfarer_load_on_start",true)
			start_game()))
	var bottom_space := Control.new()
	bottom_space.custom_minimum_size.y = 44
	column.add_child(bottom_space)
	column.add_child(Style.label("Personalize controls in Pause → Settings → Controls.",18,Style.MUTED))
	column.add_child(Style.label("The Fernhollow chapter",16,Style.GOLD))
	start_button.grab_focus()

func start_game() -> void:
	if transitioning:
		return
	transitioning = true
	get_tree().change_scene_to_file("res://scenes/game.tscn" if get_tree().has_meta("wayfarer_load_on_start") else "res://scenes/opening_cinematic.tscn")

func exit_game() -> void:
	get_tree().quit()
