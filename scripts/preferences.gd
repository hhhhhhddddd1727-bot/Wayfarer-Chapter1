extends Node

signal changed
const DEFAULTS := {"master":0.85,"music":0.7,"sfx":0.9,"sensitivity":0.0025,"fullscreen":false,"resolution":Vector2i(1280,720),"quality":"Balanced","camera_distance":5.4,"shake":0.35,"language":"en","minimap_visible":true,"minimap_size":220.0,"minimap_rotate":false}
var values: Dictionary = DEFAULTS.duplicate()
var config_path := "user://preferences.cfg"
var last_error := ""

func _ready() -> void:
	load_preferences()
	apply()

func load_preferences() -> void:
	values = DEFAULTS.duplicate()
	var file := ConfigFile.new()
	if file.load(config_path)!=OK or int(file.get_value("format","version",0))!=1:
		return
	for key in DEFAULTS:
		var value: Variant = file.get_value("settings",key,DEFAULTS[key])
		if key in ["master","music","sfx","sensitivity","camera_distance","shake"]:
			if (value is float or value is int) and is_finite(float(value)):
				values[key] = clampf(float(value),0.0005 if key=="sensitivity" else 3.0 if key=="camera_distance" else 0.0,0.006 if key=="sensitivity" else 8.0 if key=="camera_distance" else 1.0)
		elif key=="resolution" and value is Vector2i and value in [Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]:
			values[key] = value
		elif key=="fullscreen" and value is bool:
			values[key] = value
		elif key in ["minimap_visible","minimap_rotate"] and value is bool:
			values[key] = value
		elif key=="minimap_size" and (value is float or value is int) and is_finite(float(value)):
			values[key] = clampf(float(value),180.0,280.0)
		elif key=="quality" and value in ["Low","Balanced","High"]:
			values[key] = value
		elif key=="language" and value in ["en","zh_CN"]:
			values[key] = value

func save_preferences() -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(config_path.get_base_dir()))
	var file := ConfigFile.new()
	file.set_value("format","version",1)
	for key in values:
		file.set_value("settings",key,values[key])
	var result := file.save(config_path)
	last_error = "" if result==OK else tr("Preferences could not be saved (%d).") % result
	return result==OK

func set_value(key: String, value: Variant) -> bool:
	if not DEFAULTS.has(key):
		return false
	values[key] = value
	apply()
	changed.emit()
	return save_preferences()

func apply() -> void:
	for name in ["Music","SFX"]:
		if AudioServer.get_bus_index(name)<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,name)
			AudioServer.set_bus_send(AudioServer.bus_count-1,"Master")
	for pair in [["Master","master"],["Music","music"],["SFX","sfx"]]:
		var index := AudioServer.get_bus_index(pair[0])
		AudioServer.set_bus_volume_db(index,linear_to_db(maxf(0.0001,float(values[pair[1]]))))
		AudioServer.set_bus_mute(index,float(values[pair[1]])<=0)
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if values.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		if not values.fullscreen:
			var available := DisplayServer.screen_get_usable_rect().size-Vector2i(48,80)
			var requested: Vector2i = values.resolution
			DisplayServer.window_set_size(Vector2i(mini(requested.x,available.x),mini(requested.y,available.y)))

func apply_world(world: Node3D) -> void:
	var quality: String = values.quality
	if world.environment!=null:
		var advanced := RenderingServer.get_current_rendering_method()=="forward_plus" and quality!="Low"
		world.environment.ssao_enabled = advanced
		world.environment.glow_enabled = advanced
	for child in world.get_children():
		if child is DirectionalLight3D:
			child.directional_shadow_max_distance = 45 if quality=="Low" else 75
		if child is MultiMeshInstance3D:
			child.multimesh.visible_instance_count = int(child.multimesh.instance_count*(0.6 if quality=="Low" else 0.85 if quality=="Balanced" else 1.0))
	world.get_viewport().msaa_3d = Viewport.MSAA_2X if quality=="High" else Viewport.MSAA_DISABLED
