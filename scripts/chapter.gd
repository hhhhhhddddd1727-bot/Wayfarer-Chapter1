extends Node3D
class_name AdventureChapter

const Geo = preload("res://scripts/visuals/geo.gd")
var game: Node3D
var progress := {"runes":[],"gate":false,"boss_dead":false,"heart":false,"shortcut":false,"treasures":[]}
var gate: StaticBody3D
var shortcut: StaticBody3D
var guardian: CharacterBody3D
var objects: Dictionary = {}
var puzzle: VowPuzzle
var opening_gate: Node3D
var opening_tween: Tween
var chests: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	build_ruin()
	build_story_props()
	for entry in JSON.parse_string(FileAccess.get_file_as_string("res://data/chapter_objects.json")):
		var object := Node3D.new()
		object.set_script(preload("res://scripts/chapter_object.gd"))
		object.definition = entry
		object.chapter = self
		object.position = game.get_node("Courtyard").point(entry.at[0],entry.at[1])
		add_child(object)
		objects[entry.id] = object
		if entry.kind=="treasure":
			var chest := TreasureChest.new()
			object.add_child(chest)
			chests[entry.id] = chest
		elif entry.kind=="rune":
			pass # VowPuzzle builds recognizable tablet symbols and progress lamps.
		elif entry.kind=="heart":
			Geo.cylinder(object,Vector3(0,0.5,0),0.8,1,Color("8caaa6"),0.65,8)
			preload("res://scripts/visuals/heartfire.gd").flame(object,Vector3(0,1.6,0),0.5)
		else:
			Geo.box(object,Vector3(0,0.7,0),Vector3(0.7,1.4,0.25),Color("7d9290"))
		var label := LocalizedWorldLabel.new()
		label.text = entry.title
		label.font_size = 24
		label.pixel_size = 0.009
		label.position = Vector3(0,1.85,0.15)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		object.add_child(label)
	puzzle = VowPuzzle.new()
	add_child(puzzle)
	puzzle.build(self)

func make_gate(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = at
	add_child(body)
	Geo.box(body,Vector3.ZERO,size,Color("597773"))
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	return body

func build_ruin() -> void:
	var world := game.get_node("Courtyard")
	for z in range(-65,-42,2):
		for x in [12,34]:
			if x==12 and z>=-55 and z<=-49: continue
			Geo.box(self,world.point(x,z,1.1),Vector3(0.9,2.2,2.05),Color("718a86"),true)
	for x in range(13,35,2):
		for z in [-65,-43]:
			if z==-43 and x>=27 and x<=31: continue
			Geo.box(self,world.point(x,z,1.1),Vector3(2.05,2.2,0.9),Color("7e9690"),true)
	gate = make_gate(world.point(12,-52,1.6),Vector3(0.7,3.2,6.1))
	shortcut = make_gate(world.point(29,-43,1.5),Vector3(6,3,0.7))
	for at in [Vector2(15,-46),Vector2(31,-46),Vector2(15,-62),Vector2(31,-62)]:
		Geo.cylinder(self,world.point(at.x,at.y,1.7),0.5,3.4,Color("a0b3a3"),0.42,8)
		Geo.box(self,world.point(at.x,at.y,3.5),Vector3(1.2,0.3,1.2),Color("9cb4a6"))
	for z in range(-60,-45,3):
		Geo.box(self,world.point(23,z,0.025),Vector3(2.5,0.04,2),Color("a2a596"))

func interact(entry: Dictionary) -> void:
	match entry.kind:
		"note":
			game.open_text(get_node("/root/Localisation").text("puzzle.inscription") if entry.id=="inscription" else entry.title,puzzle.clue_lines() if entry.id=="inscription" else [entry.body],func(): game.quest_log.record_event("visit",entry.id))
		"rune":
			puzzle.ring(entry.body)
		"treasure":
			if entry.id in progress.treasures:
				game.notify("The cache is empty.")
				return
			progress.treasures.append(entry.id)
			chests[entry.id].set_open(true,true)
			game.inventory.add_item("tonic",2 if entry.id=="smith_cache" else 3)
			if entry.id=="smith_cache": game.inventory.add_item("windward_blade",1)
			get_node("/root/AudioDirector").play_sfx(self,"treasure",objects[entry.id].global_position)
			game.notify(entry.body)
		"heart":
			if not progress.boss_dead:
				game.notify("The Last Bellkeeper still guards the Windheart.")
			elif not progress.heart:
				progress.heart = true
				game.inventory.add_item("windheart",1)
				get_node("/root/AudioDirector").play_sfx(self,"treasure",objects[entry.id].global_position)
				game.notify("Windheart recovered. Bring Ilen’s last light home to Bram.")
			else: game.notify("The Windheart is safe in your satchel.")
		"shortcut":
			progress.shortcut = true
			apply_gates()
			game.notify("The southern shortcut is open. Follow the valley home.")

func apply_gates(animate: bool = false) -> void:
	if opening_tween!=null and opening_tween.is_valid(): opening_tween.kill()
	if is_instance_valid(opening_gate): opening_gate.queue_free()
	if animate and progress.gate and gate.visible:
		opening_gate = Node3D.new()
		add_child(opening_gate)
		opening_gate.transform = gate.transform
		for child in gate.get_children():
			if child is MeshInstance3D: opening_gate.add_child(child.duplicate())
		opening_tween = create_tween()
		opening_tween.tween_property(opening_gate,"position:y",opening_gate.position.y+3.5,1.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		opening_tween.tween_callback(opening_gate.queue_free)
	for pair in [[gate,progress.gate],[shortcut,progress.shortcut]]:
		pair[0].visible = not pair[1]
		pair[0].collision_layer = 0 if pair[1] else 1
	get_node("/root/AudioDirector").play_sfx(self,"door",gate.global_position)
	var navigation := get_tree().get_first_node_in_group("forest_navigation")
	if navigation!=null:
		navigation.schedule_rebuild()

func spawn_guardian() -> void:
	if progress.boss_dead or not progress.gate or is_instance_valid(guardian): return
	guardian = load("res://scenes/enemy.tscn").instantiate()
	guardian.set_script(preload("res://scripts/warden.gd"))
	guardian.position = game.get_node("Courtyard").point(24,-56,0.1)
	add_child(guardian)

func defeated() -> void:
	if progress.boss_dead: return
	progress.boss_dead = true
	game.quest_log.record_event("defeat","warden")
	get_node("/root/AudioDirector").victory()
	game.notify("THE LAST BELLKEEPER RESTS  •  Recover the Windheart from the altar")

func restore(data: Dictionary) -> void:
	if is_instance_valid(guardian): guardian.free()
	guardian = null
	progress = data.duplicate(true)
	for id in chests: chests[id].set_open(id in progress.treasures)
	apply_gates()
	spawn_guardian()


func build_story_props() -> void:
	var world := game.get_node("Courtyard")
	var camp := Node3D.new()
	camp.position = world.point(-15,-32)
	add_child(camp)
	for side in [-1,1]:
		var canvas := Geo.box(camp,Vector3(side*0.65,0.9,0),Vector3(0.08,2.2,2.8),Color("ac8257"))
		canvas.rotation.z = side*0.65
	Geo.beam(camp,Vector3(0,1.8,-1.5),Vector3(0,1.8,1.5),0.06,Color("624d3e"))
	Geo.box(camp,Vector3(0,0.12,0),Vector3(0.75,0.2,1.5),Color("658477"))
	for i in 7:
		var angle := i*TAU/7
		Geo.faceted(camp,Vector3(2.4+cos(angle)*0.5,0.14,sin(angle)*0.5),Vector3(0.2,0.18,0.17),Color("798a82"))
	Geo.box(camp,Vector3(2.4,0.05,0),Vector3(0.6,0.08,0.6),Color("454e46"))
	for at in [Vector2(-17,-39),Vector2(-17,-43),Vector2(-17,-47)]:
		var stone := Geo.box(self,world.point(at.x,at.y,0.6),Vector3(0.6,1.2,0.3),Color("929e90"),true)
		Geo.box(stone,Vector3(0,0.17,0.52),Vector3(0.7,0.1,0.06),Color("c4c3a3"))
	for z in [-55.3,-48.7]:
		Geo.box(self,world.point(12,z,2.2),Vector3(1.4,4.4,1.4),Color("91a59a"),true)
	Geo.box(self,world.point(12,-52,4.5),Vector3(1.5,0.8,7.9),Color("a5b9aa"))
	world.label_at("THE LAST BELLKEEPER",world.point(11.2,-52,4.55),23,self).rotation.y = -PI/2
