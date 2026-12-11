extends Node3D
class_name WindwardExpedition
const Geo = preload("res://scripts/visuals/geo.gd")
var game: Node3D
var objects: Dictionary = {}
var arrows: Dictionary = {}
var chests: Dictionary = {}
var ward_gate: StaticBody3D
var ward_bars: Node3D
var progress: Dictionary = default_state()

static func default_state() -> Dictionary:
	return {"tower_angles":[2,3,1],"season_angles":[0,0,0],"tower_done":false,"seal_open":false,"oath":false,"opened":[],"discovered":["village"],"notes":[]}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	for entry in AdventureContent.data().objects:
		var object := Node3D.new()
		object.set_script(preload("res://scripts/chapter_object.gd"))
		object.definition = entry
		object.chapter = self
		object.position = game.get_node("Courtyard").point(entry.at[0],entry.at[1],entry.get("height",0.0))
		add_child(object)
		objects[entry.id] = object
		make_visual(object,entry)
	var world := game.get_node("Courtyard")
	ward_gate = StaticBody3D.new()
	add_child(ward_gate)
	ward_gate.position = world.point(-30,-155,1.5)
	ward_gate.collision_layer = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(7,3,0.4)
	shape.shape = box
	ward_gate.add_child(shape)
	ward_bars = Node3D.new()
	ward_gate.add_child(ward_bars)
	for x in range(-3,4): Geo.box(ward_bars,Vector3(x,0,0),Vector3(0.1,3,0.1),Color("81baa9"))
	refresh_visuals()

func make_visual(object: Node3D,entry: Dictionary) -> void:
	if entry.kind in ["treasure","relic"]:
		var chest := TreasureChest.new()
		object.add_child(chest)
		chests[entry.id] = chest
	elif entry.kind in ["beacon","season"]:
		var color: Color = Color("d8bb79") if entry.kind=="beacon" else [Color("8fb778"),Color("dabd63"),Color("c88d70")][int(entry.index)]
		Geo.cylinder(object,Vector3(0,0.65,0),0.48,1.3,Color("879b92"),0.8,8)
		var arrow := Node3D.new()
		object.add_child(arrow)
		arrow.position.y = 1.4
		Geo.box(arrow,Vector3(0,0,-0.25),Vector3(0.14,0.12,0.65),color)
		var tip := Geo.cylinder(arrow,Vector3(0,0,-0.65),0.3,0.1,color,1,3)
		tip.rotation.y = PI/2
		arrows[entry.id] = arrow
		# The fixed inlaid arrow supplies the clue; the raised arrow rotates.
		var fixed := Node3D.new()
		object.add_child(fixed)
		fixed.rotation.y = int(entry.aim)*PI/2
		Geo.box(fixed,Vector3(0,0.02,-0.95),Vector3(0.1,0.04,0.75),color)
		Geo.cylinder(fixed,Vector3(0,0.03,-1.35),0.22,0.04,color,1,3).rotation.y = PI/2
		if entry.kind=="season":
			var label := LocalizedWorldLabel.new()
			label.font = preload("res://assets/fonts/interface_font.tres")
			label.text = entry.title
			label.position.y = 2
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.font_size = 24
			object.add_child(label)
	elif entry.kind=="oath":
		Geo.cylinder(object,Vector3(0,0.6,0),0.75,1.2,Color("8ba89b"),0.85,8)
		Geo.faceted(object,Vector3(0,1.55,0),Vector3(0.22,0.4,0.22),Color("b4e2cc"),1).material_override=Geo.mat(Color("b4e2cc"),0.7)
	elif entry.kind=="signal":
		Geo.cylinder(object,Vector3(0,0.65,0),0.55,1.3,Color("8e9c8d"),0.8,8)
		Geo.faceted(object,Vector3(0,1.6,0),Vector3(0.18,0.45,0.18),Color("dbd48c"),1)
	else:
		Geo.box(object,Vector3(0,0.45,0),Vector3(0.65,0.9,0.5),Color("84958a"))
		var book := Geo.box(object,Vector3(0,0.95,-0.03),Vector3(0.7,0.09,0.5),Color("decc99"))
		book.rotation.x = -0.2

func _process(_delta: float) -> void:
	for landmark in AdventureContent.data().landmarks:
		if landmark.id in progress.discovered: continue
		var at := Vector2(landmark.at[0],landmark.at[1])
		if Vector2(game.player.position.x,game.player.position.z).distance_to(at)<18:
			progress.discovered.append(landmark.id)
			game.notify("Discovered: %s",[landmark.name])

func interact(entry: Dictionary) -> void:
	match entry.kind:
		"note":
			game.open_text(entry.title,[entry.body],func():
				if not entry.id in progress.notes: progress.notes.append(entry.id)
				game.quest_log.record_event("visit",entry.get("event",entry.id)))
		"beacon","season": rotate_ward(entry)
		"signal":
			if not progress.tower_done:
				game.notify("The signal is dark. Match the three lenses to their carved arrows.")
			else: game.open_text(entry.title,[entry.body],func(): game.quest_log.record_event("visit","tower_signal"))
		"oath":
			if not progress.seal_open:
				game.notify("The seasonal ward protects this oath.")
			elif not progress.oath:
				progress.oath = true
				give_loot(entry)
				game.notify("Ilen’s oath recovered. Bring it to Mira.")
		"relic":
			if not "relic_pool" in progress.notes:
				game.notify("A moon-shaped lock. Search the glade’s still pool for its clue.")
			else: open_cache(entry)
		"treasure": open_cache(entry)

func rotate_ward(entry: Dictionary) -> void:
	var tower: bool = entry.kind=="beacon"
	var done_key := "tower_done" if tower else "seal_open"
	if progress[done_key]:
		game.notify("The signal is restored." if tower else "The seasonal ward is open.")
		return
	var angles: Array = progress.tower_angles if tower else progress.season_angles
	angles[int(entry.index)] = (int(angles[int(entry.index)])+1)%4
	var goal := [0,1,3] if tower else [1,2,3]
	var count := 0
	for i in 3:
		if int(angles[i])==goal[i]: count += 1
	get_node("/root/AudioDirector").play_sfx(self,"puzzle",objects[entry.id].position)
	game.notify("%s: %s • %d / 3 aligned",[entry.title,["North","East","South","West"][int(angles[int(entry.index)])],count])
	if count==3:
		progress[done_key] = true
		game.quest_log.record_event("visit","beacons" if tower else "seal_open")
		get_node("/root/AudioDirector").play_sfx(self,"treasure",objects[entry.id].position)
		game.notify("The watchtower signal wakes. Climb the ramp." if tower else "The reliquary opens. Recover Ilen’s oath.")
	refresh_visuals(true)

func open_cache(entry: Dictionary) -> void:
	if entry.id in progress.opened:
		game.notify("The cache is empty.")
		return
	progress.opened.append(entry.id)
	give_loot(entry)
	refresh_visuals(true)

func give_loot(entry: Dictionary) -> void:
	var found: Array = []
	for item in entry.loot:
		game.inventory.add_item(item,int(entry.loot[item]))
		found.append([game.inventory.definitions[item].name,int(entry.loot[item])])
	get_node("/root/AudioDirector").play_sfx(self,"treasure",objects[entry.id].position)
	game.notify_loot(found)

func refresh_visuals(animated: bool = false) -> void:
	for id in arrows:
		var entry: Dictionary = objects[id].definition
		var angles: Array = progress.tower_angles if entry.kind=="beacon" else progress.season_angles
		var angle := int(angles[int(entry.index)])*PI/2
		if animated: create_tween().tween_property(arrows[id],"rotation:y",angle,0.25)
		else: arrows[id].rotation.y = angle
	for id in chests: chests[id].set_open(id in progress.opened,animated)
	if is_instance_valid(ward_gate):
		ward_gate.collision_layer = 0 if progress.seal_open else 1
		if animated:
			create_tween().tween_property(ward_bars,"scale:y",0.05 if progress.seal_open else 1.0,0.6)
		else: ward_gate.visible = not progress.seal_open
	objects.oath.visible = not progress.oath

func restore(state: Dictionary) -> void:
	progress = state.duplicate(true)
	refresh_visuals()

static func valid(state: Variant) -> bool:
	if not state is Dictionary: return false
	for key in ["tower_done","seal_open","oath"]:
		if not state.get(key) is bool: return false
	for key in ["tower_angles","season_angles"]:
		if not state.get(key) is Array or state[key].size()!=3: return false
		for angle in state[key]:
			if not AdventureSessionState.number(angle,0,3,true): return false
	for i in 3:
		if state.tower_done and int(state.tower_angles[i])!=[0,1,3][i]: return false
		if state.seal_open and int(state.season_angles[i])!=[1,2,3][i]: return false
	if state.oath and not state.seal_open: return false
	var caches: Array = []
	var notes: Array = []
	for entry in AdventureContent.data().objects:
		if entry.kind in ["treasure","relic"]: caches.append(entry.id)
		if entry.kind=="note": notes.append(entry.id)
	var landmarks: Array = []
	for entry in AdventureContent.data().landmarks: landmarks.append(entry.id)
	return AdventureSessionState.ids(state.get("opened"),caches) and AdventureSessionState.ids(state.get("notes"),notes) and AdventureSessionState.ids(state.get("discovered"),landmarks)
