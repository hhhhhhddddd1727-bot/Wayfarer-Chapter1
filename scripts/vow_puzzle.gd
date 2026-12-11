extends Node3D
class_name VowPuzzle
const Geo = preload("res://scripts/visuals/geo.gd")
const ORDER := ["leaf","star","sun"]
const COLORS := {"leaf":Color("82cba3"),"star":Color("aaa4e9"),"sun":Color("e9ba70")}
var chapter: Node3D
var lamps: Dictionary = {}
var progress_label: Label3D
var mistakes := 0
var nearby_seconds := 0.0
var last_state := ""
var hint_available := false

func words(key: String) -> String:
	return get_node("/root/Localisation").text(key)

func glyph(parent: Node3D, symbol: String, at: Vector3, scale_factor: float = 1.0) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.position = at
	root.scale = Vector3.ONE*scale_factor
	var points: Array[Vector3] = []
	var count := 12 if symbol=="leaf" else 10 if symbol=="star" else 16
	for i in count:
		var angle := i*TAU/count
		var radius := 0.42 if symbol!="star" or i%2==0 else 0.19
		points.append(Vector3(sin(angle)*radius*(0.68 if symbol=="leaf" else 1),cos(angle)*radius,0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count: Geo.triangle(st,Vector3.ZERO,points[i],points[(i+1)%count])
	var mesh := MeshInstance3D.new()
	root.add_child(mesh)
	mesh.mesh = st.commit()
	var material := Geo.mat(COLORS[symbol],0.3).duplicate() as StandardMaterial3D
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = material
	if symbol=="leaf":
		Geo.beam(root,Vector3(0,-0.32,0.02),Vector3(0,0.34,0.02),0.028,Color("e4e2b1"))
	elif symbol=="sun":
		for i in 8:
			var direction := Vector3(sin(i*TAU/8),cos(i*TAU/8),0)
			Geo.beam(root,direction*0.49,direction*0.61,0.035,COLORS.sun)
	return root

func build(owner_chapter: Node3D) -> void:
	chapter = owner_chapter
	var world: Node3D = chapter.game.get_node("Courtyard")
	for symbol in ORDER:
		var object: Node3D = chapter.objects[symbol]
		Geo.cylinder(object,Vector3(0,0.12,0),0.75,0.24,Color("879d93"),1,8)
		Geo.box(object,Vector3(0,0.85,0),Vector3(0.9,1.5,0.35),Color("617e78"),true,"prop")
		Geo.box(object,Vector3(0,1.62,0),Vector3(1.06,0.12,0.48),Color("b3c7b0"))
		glyph(object,symbol,Vector3(0,1.05,0.19))
		var lamp := Geo.faceted(object,Vector3(0,1.79,0),Vector3.ONE*0.12,COLORS[symbol])
		lamps[symbol] = lamp
	# The gate reliefs show the keepers' journey. No separate hunt for random stones.
	var relief := Node3D.new()
	add_child(relief)
	relief.position = world.point(10.7,-52,2.7)
	relief.rotation.y = -PI/2
	for i in 3:
		var x := (i-1)*1.25
		Geo.box(relief,Vector3(x,0,0),Vector3(1.1,1.2,0.12),Color("536e6b"))
		glyph(relief,ORDER[i],Vector3(x,0.14,0.09),0.65)
		var caption := Label3D.new()
		caption.name = "Relief"+str(i)
		caption.position = Vector3(x,-0.38,0.09)
		caption.font = preload("res://assets/fonts/interface_font.tres")
		caption.font_size = 21
		caption.pixel_size = 0.008
		caption.text = words("puzzle.vow"+str(i))
		relief.add_child(caption)
	# Three progress sockets sit above the passage and illuminate in response.
	for i in 3:
		var lamp := Geo.faceted(relief,Vector3((i-1)*0.5,0.92,0.1),Vector3.ONE*0.13,Color("455a59"))
		lamps["socket"+str(i)] = lamp
	progress_label = Label3D.new()
	add_child(progress_label)
	progress_label.position = world.point(8.3,-52,3.9)
	progress_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	progress_label.font = preload("res://assets/fonts/interface_font.tres")
	progress_label.font_size = 26
	progress_label.pixel_size = 0.008
	# Low inlaid path lights define the forecourt and connect all three tablets.
	for route in [[Vector2(7,-51),Vector2(8,-47)],[Vector2(7,-51),Vector2(5,-57)],[Vector2(5,-57),Vector2(10,-60)]]:
		for i in 6:
			var p: Vector2 = route[0].lerp(route[1],i/5.0)
			Geo.cylinder(self,world.point(p.x,p.y,0.035),0.13,0.04,Color("adc2aa"),1,6)
	get_node("/root/Localisation").language_changed.connect(refresh_text)
	refresh_text()
	refresh()

func refresh_text() -> void:
	for i in 3:
		var caption := find_child("Relief"+str(i),true,false) as Label3D
		if caption: caption.text = words("puzzle.vow"+str(i))
	for id in ["leaf","star","sun","inscription"]:
		var object: Node3D = chapter.objects[id]
		for child in object.get_children():
			if child is Label3D: child.text = words("puzzle."+id)
	last_state = ""
	refresh()

func clue_lines() -> Array:
	var result := [words("puzzle.clue")]
	if hint_available: result.append(words("puzzle.hint"))
	return result

func ring(symbol: String) -> void:
	var game: Node3D = chapter.game
	if chapter.progress.gate:
		game.notify("puzzle.awake")
		return
	if game.quest_log.current_quest().get("id","")!="bells":
		game.notify("puzzle.ask")
		return
	var notes: Array = chapter.progress.runes
	if not notes.is_empty() and notes[-1]==symbol:
		game.notify("puzzle.held")
		return
	if symbol==ORDER[notes.size()]:
		notes.append(symbol)
		get_node("/root/AudioDirector").play_sfx(self,"puzzle",chapter.objects[symbol].global_position)
		game.notify("puzzle.answered",["puzzle."+symbol,notes.size()])
		var tablet: Node3D = chapter.objects[symbol]
		var tween := create_tween()
		tween.tween_property(tablet,"rotation:z",0.04,0.08)
		tween.tween_property(tablet,"rotation:z",0,0.16)
	else:
		notes.clear()
		mistakes += 1
		hint_available = mistakes>=2 or nearby_seconds>=90
		game.notify("puzzle.reset_hint" if hint_available else "puzzle.reset")
	if notes.size()==3:
		chapter.progress.gate = true
		chapter.apply_gates(true)
		game.quest_log.record_event("visit","puzzle")
		chapter.spawn_guardian()
		get_node("/root/AudioDirector").play_sfx(self,"bell",chapter.gate.global_position)
		game.notify("puzzle.success")
	refresh()

func refresh() -> void:
	var signature := str(chapter.progress.runes)+str(chapter.progress.gate)
	if signature==last_state: return
	last_state = signature
	var notes: Array = chapter.progress.runes
	for symbol in ORDER:
		lamps[symbol].material_override = Geo.mat(COLORS[symbol],0.85 if symbol in notes else 0.05)
	for i in 3:
		lamps["socket"+str(i)].material_override = Geo.mat(COLORS[ORDER[i]] if i<notes.size() else Color("455a59"),0.7 if i<notes.size() else 0)
	progress_label.text = words("puzzle.complete") if chapter.progress.gate else words("puzzle.progress")%notes.size()

func _process(delta: float) -> void:
	if chapter==null: return
	refresh()
	if chapter.progress.gate or hint_available: return
	if chapter.game.player.global_position.distance_to(chapter.objects.inscription.global_position)<15:
		nearby_seconds += delta
		if nearby_seconds>=90:
			hint_available = true
			chapter.game.notify("puzzle.hint_ready")
