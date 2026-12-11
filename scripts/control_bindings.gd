extends Node

signal changed
signal captured(action: String, event: InputEvent)
signal capture_cancelled
var config_path := "user://keybindings.json"
var defaults: Dictionary = {}
var bindings: Dictionary = {}
var capture_action := ""
var held_capture: Dictionary = {}
var pending_modifier: InputEventKey
var last_message := ""
const LABELS := {"move_forward":["Movement","Move forward"],"move_back":["Movement","Move backward"],"move_left":["Movement","Move left"],"move_right":["Movement","Move right"],"sprint":["Movement","Sprint"],"jump":["Movement","Jump"],"dodge":["Movement","Dodge roll"],"attack":["Combat","Light attack"],"heavy_attack":["Combat","Heavy attack"],"lock_on":["Combat","Lock on"],"switch_target_next":["Combat","Next target"],"switch_target_previous":["Combat","Previous target"],"interact":["Interaction","Interact / dialogue"],"inventory":["Interaction","Inventory"],"journal":["Interaction","Quest journal"],"heal":["Interaction","Healing tonic"],"pause":["Interaction","Pause menu"]}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for action in InputMap.get_actions():
		if str(action).begins_with("ui_") or not ProjectSettings.has_setting("input/"+str(action)):
			continue
		var events: Array = []
		for event in ProjectSettings.get_setting("input/"+str(action)).events:
			var data := encode(event)
			if not data.is_empty():
				events.append(data)
		defaults[str(action)] = events
	load_bindings()
func encode(event: InputEvent) -> Dictionary:
	var data: Dictionary = {}
	if event is InputEventKey:
		# Virtual keyboards can report the Pause scan code for unrelated keys.
		var physical: bool = event.physical_keycode!=0 and not (event.physical_keycode==KEY_PAUSE and event.keycode!=KEY_PAUSE and event.keycode>0)
		var code: int = event.physical_keycode if physical else event.keycode
		if code<=0 or code>KEY_SPECIAL+512 or OS.get_keycode_string(code) in ["","Unknown"]:
			return {}
		data = {"type":"key","code":code,"physical":physical}
	elif event is InputEventMouseButton and event.button_index>=1 and event.button_index<=9:
		data = {"type":"mouse","code":event.button_index}
	else:
		return {}
	data["ctrl"] = event.ctrl_pressed and data.code!=KEY_CTRL
	data["shift"] = event.shift_pressed and data.code!=KEY_SHIFT
	data["alt"] = event.alt_pressed and data.code!=KEY_ALT
	data["meta"] = event.meta_pressed and data.code!=KEY_META
	return data
func decode(data: Variant) -> InputEvent:
	if not data is Dictionary or not data.get("code") is float and not data.get("code") is int:
		return null
	var code := int(data.code)
	if float(data.code)!=code:
		return null
	for flag in ["ctrl","shift","alt","meta"]:
		if not data.get(flag) is bool:
			return null
	var event: InputEventWithModifiers
	if data.get("type")=="key" and data.get("physical") is bool and code>0 and code<=KEY_SPECIAL+512 and not OS.get_keycode_string(code) in ["","Unknown"]:
		event = InputEventKey.new()
		if data.physical:
			event.physical_keycode = code
		else:
			event.keycode = code
	elif data.get("type")=="mouse" and code>=1 and code<=9:
		event = InputEventMouseButton.new()
		event.button_index = code
	else:
		return null
	event.device = -1
	event.ctrl_pressed = data.ctrl
	event.shift_pressed = data.shift
	event.alt_pressed = data.alt
	event.meta_pressed = data.meta
	return event
func apply() -> void:
	for action in bindings:
		InputMap.action_erase_events(action)
		for data in bindings[action]:
			InputMap.action_add_event(action,decode(data))
		if action=="pause":
			# Logical Escape also supports virtual keyboards and accessibility tools.
			for physical in [true,false]:
				var exists := false
				for assigned in InputMap.action_get_events("pause"):
					if assigned is InputEventKey and not assigned.ctrl_pressed and not assigned.alt_pressed and not assigned.shift_pressed and not assigned.meta_pressed and (assigned.physical_keycode==KEY_ESCAPE if physical else assigned.keycode==KEY_ESCAPE):
						exists = true
				if not exists:
					var fallback := InputEventKey.new()
					if physical:
						fallback.physical_keycode = KEY_ESCAPE
					else:
						fallback.keycode = KEY_ESCAPE
					fallback.device = -1
					InputMap.action_add_event("pause",fallback)
	release_actions()
func release_actions() -> void:
	for action in bindings:
		Input.action_release(action)
func same_base(a: Dictionary,b: Dictionary) -> bool:
	return a.get("type")==b.get("type") and a.get("code")==b.get("code")
func overlaps(a: Dictionary,b: Dictionary) -> bool:
	if same_base(a,b):
		return true
	var modifiers := {KEY_CTRL:"ctrl",KEY_SHIFT:"shift",KEY_ALT:"alt",KEY_META:"meta"}
	for key in modifiers:
		if (a.get("type")=="key" and a.get("code")==key and b.get(modifiers[key],false)) or (b.get("type")=="key" and b.get("code")==key and a.get(modifiers[key],false)):
			return true
	return false
func conflicts(action: String, event: InputEvent) -> Array[String]:
	var result: Array[String] = []
	var data := encode(event)
	for other in bindings:
		if other==action:
			continue
		for assigned in bindings[other]:
			if overlaps(assigned,data) and not other in result:
				result.append(other)
	return result
func save_bindings() -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(config_path.get_base_dir()))
	var file := FileAccess.open(config_path+".tmp",FileAccess.WRITE)
	if file==null:
		last_message = "Controls could not be saved. Previous bindings retained."
		return false
	file.store_string(JSON.stringify({"version":1,"actions":bindings}))
	file.flush()
	file.close()
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(config_path+".tmp"),ProjectSettings.globalize_path(config_path))!=OK:
		last_message = "Controls could not be replaced. Previous bindings retained."
		return false
	last_message = "Controls saved."
	return true
func load_bindings() -> void:
	bindings = defaults.duplicate(true)
	if FileAccess.file_exists(config_path):
		var file := FileAccess.open(config_path,FileAccess.READ)
		var parser := JSON.new()
		var valid := file!=null and file.get_length()<65536 and parser.parse(file.get_as_text())==OK
		var data: Variant = parser.data
		valid = valid and data is Dictionary and data.get("version")==1 and data.get("actions") is Dictionary
		if valid:
			var candidate: Dictionary = defaults.duplicate(true)
			for action in data.actions:
				if not defaults.has(action):
					continue
				var entries: Variant = data.actions[action]
				if not entries is Array or entries.size()>2:
					valid = false
					break
				for entry in entries:
					if decode(entry)==null or (entry.type=="key" and int(entry.code)==KEY_ESCAPE and action!="pause"):
						valid = false
				if valid:
					# Canonical integers avoid JSON's float/int dictionary mismatch.
					candidate[action] = entries.map(func(entry: Dictionary): return encode(decode(entry)))
			if valid:
				var used: Array[Dictionary] = []
				for entries in candidate.values():
					for entry in entries:
						for prior in used:
							if overlaps(entry,prior):
								valid = false
						used.append(entry)
			if valid:
				bindings = candidate
		last_message = "Controls loaded." if valid else "Invalid controls file: safe defaults restored."
	apply()
func rebind(action: String, event: InputEvent, replace_conflicts: bool = false) -> bool:
	var data := encode(event)
	if not defaults.has(action) or data.is_empty() or (data.type=="key" and data.code==KEY_ESCAPE and action!="pause"):
		last_message = "Escape is reserved for safe menu navigation."
		return false
	var others := conflicts(action,event)
	if not others.is_empty() and not replace_conflicts:
		last_message = "This input is already assigned."
		return false
	var prior := bindings.duplicate(true)
	for other in others:
		bindings[other] = bindings[other].filter(func(entry: Dictionary): return not overlaps(entry,data))
	bindings[action] = [data]
	if not save_bindings():
		bindings = prior
		return false
	apply()
	changed.emit()
	return true
func reset_defaults() -> bool:
	var prior := bindings
	bindings = defaults.duplicate(true)
	if not save_bindings():
		bindings = prior
		return false
	apply()
	changed.emit()
	return true
func binding_text(action: String) -> String:
	var parts: Array[String] = []
	for event in InputMap.action_get_events(action):
		var title := event_text(event)
		if not title in parts:
			parts.append(title)
	return " / ".join(parts) if not parts.is_empty() else tr("Unbound")
func ordered_actions() -> Array[String]:
	var result: Array[String] = []
	for action in LABELS:
		if bindings.has(action):
			result.append(action)
	for action in bindings:
		if not action in result:
			result.append(action)
	return result
func event_text(event: InputEvent) -> String:
	var data := encode(event)
	var prefix := ""
	for flag in ["ctrl","shift","alt","meta"]:
		if data.get(flag,false):
			prefix += flag.capitalize()+" + "
	if data.get("type")=="key":
		return prefix+tr(OS.get_keycode_string(int(data.code)))
	var names := {1:"Left mouse",2:"Right mouse",3:"Middle mouse",4:"Wheel up",5:"Wheel down",6:"Wheel left",7:"Wheel right",8:"Mouse 4",9:"Mouse 5"}
	return prefix+tr(names.get(int(data.get("code",0)),"Unknown input"))
func label(action: String) -> String:
	return tr(LABELS[action][1]) if LABELS.has(action) else action.capitalize()
func begin_capture(action: String) -> void:
	capture_action = action
	pending_modifier = null
	release_actions()
func finish_capture(event: InputEvent) -> void:
	var action := capture_action
	capture_action = ""
	pending_modifier = null
	held_capture = encode(event) if event.is_pressed() else {}
	get_viewport().set_input_as_handled()
	release_actions()
	captured.emit(action,event)
func _input(event: InputEvent) -> void:
	if not held_capture.is_empty() and same_base(held_capture,encode(event)):
		get_viewport().set_input_as_handled()
		release_actions()
		if not event.is_pressed():
			held_capture = {}
		return
	if capture_action.is_empty():
		return
	if event is InputEventKey and event.pressed and (event.physical_keycode==KEY_ESCAPE or event.keycode==KEY_ESCAPE):
		capture_action = ""
		pending_modifier = null
		get_viewport().set_input_as_handled()
		capture_cancelled.emit()
		return
	if event is InputEventKey:
		var code: int = int(encode(event).get("code",0))
		if code in [KEY_CTRL,KEY_SHIFT,KEY_ALT,KEY_META]:
			get_viewport().set_input_as_handled()
			if event.pressed and not event.echo:
				pending_modifier = event
			elif not event.pressed and pending_modifier!=null and same_base(encode(event),encode(pending_modifier)):
				# Wait for a second key for chords; release binds a modifier alone.
				finish_capture(event)
			return
	if not event.is_pressed() or (event is InputEventKey and event.echo):
		return
	var data := encode(event)
	if data.is_empty():
		return
	finish_capture(event)
