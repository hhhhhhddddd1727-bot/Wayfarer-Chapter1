extends Node3D

const Geo = preload("res://scripts/visuals/geo.gd")
const Style = preload("res://scripts/ui_style.gd")
const LENGTH := 60.0
const HOLD_TIME := 1.25
const SUBTITLES := ["intro.peace","intro.silence","intro.disappearances","intro.arrival","intro.chapter"]
var timeline: AnimationPlayer
var camera: Camera3D
var world: Node3D
var sun: DirectionalLight3D
var overlay: Control
var subtitle: Label
var chapter_title: Label
var fade: ColorRect
var skip_button: Button
var skip_progress: ProgressBar
var bell: Node3D
var corruption: MeshInstance3D
var glow: OmniLight3D
var hero: Node3D
var silhouettes: Array[Node3D] = []
var elapsed := 0.0
var hold_elapsed := 0.0
var mouse_held := false
var shot := -1
var bell_count := 0
var exiting := false
var exit_elapsed := 0.0
var finished := false
var skipped := false
var wall_start := 0

func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioDirector.scene_mode = "cinematic"
	AudioDirector.encounter_hold = 0
	world = $Courtyard
	for child in world.get_children():
		if child is DirectionalLight3D: sun = child
	# Existing signs serve gameplay, not the cinematic's establishing shots.
	for label in get_tree().get_nodes_in_group("fixed_world_text"): label.hide()
	build_set()
	build_overlay()
	build_timeline()
	Localisation.language_changed.connect(refresh_subtitle)
	wall_start = Time.get_ticks_msec()
	timeline.play("Opening")
	timeline.advance(0)
	refresh_subtitle()

func build_set() -> void:
	var tower := Node3D.new()
	tower.position = world.point(-3,3)
	add_child(tower)
	for x in [-1.1,1.1]:
		Geo.box(tower,Vector3(x,3.0,0),Vector3(0.25,6,0.3),Color("5e4a3b"))
	Geo.beam(tower,Vector3(-1.2,5.85,0),Vector3(1.2,5.85,0),0.15,Color("5e4a3b"))
	bell = Node3D.new()
	tower.add_child(bell)
	bell.position.y = 5.65
	var metal := Geo.cylinder(bell,Vector3(0,-0.42,0),0.7,0.85,Color("d3aa5e"),0.45,16)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.59
	rim.outer_radius = 0.72
	rim.rings = 16
	rim.ring_segments = 8
	Geo.mesh(bell,rim,Vector3(0,-0.84,0),Color("e7c778"))
	metal.material_override = Geo.mat(Color("d3aa5e")).duplicate()
	metal.material_override.metallic = 0.65
	metal.material_override.roughness = 0.38
	Geo.beam(bell,Vector3.ZERO,Vector3(0,-0.9,0),0.045,Color("76614b"))
	Geo.faceted(bell,Vector3(0,-0.94,0),Vector3.ONE*0.12,Color("bc8c42"))
	var caravan := Node3D.new()
	add_child(caravan)
	caravan.position = world.point(-12,-32)
	caravan.rotation.y = -0.3
	for x in [-1,1]:
		for z in [-1.25,1.25]:
			var wheel := Geo.cylinder(caravan,Vector3(x,0.68,z),0.6,0.13,Color("62452e"),1,12)
			wheel.rotation.z = PI/2
			Geo.cylinder(wheel,Vector3.ZERO,0.12,0.2,Color("c49651"))
	for i in 7: Geo.box(caravan,Vector3(-0.75+i*0.25,0.95,0),Vector3(0.22,0.12,3.4),Color("8a633e"))
	for x in [-0.9,0.9]: Geo.box(caravan,Vector3(x,1.4,0),Vector3(0.1,0.85,3.3),Color("9d7148"))
	Geo.box(caravan,Vector3(0.35,1.55,-0.6),Vector3(0.8,1.1,0.9),Color("a77e50"))
	Geo.box(caravan,Vector3(-1.7,0.3,1.4),Vector3(0.8,0.6,0.8),Color("a77e50")).rotation.z = 0.35
	for i in 3:
		var actor := Node3D.new()
		actor.set_script(preload("res://scripts/visuals/skinned_adventurer.gd"))
		add_child(actor)
		actor.position = world.point(-16+i*3,-36-i*2)
		for mesh in actor.find_children("*","MeshInstance3D",true,false): mesh.material_override = Geo.mat(Color("262e37"))
		actor.set_motion(2.8,true)
		actor.hide()
		silhouettes.append(actor)
	hero = Node3D.new()
	hero.set_script(preload("res://scripts/visuals/skinned_adventurer.gd"))
	add_child(hero)
	hero.position = world.point(0,27)
	hero.hide()
	corruption = Geo.faceted(self,world.point(0,-44,5),Vector3(0.7,4,0.7),Color("775cbe"),1)
	corruption.material_override = Geo.mat(Color("7451c6"),2.0)
	corruption.hide()
	glow = OmniLight3D.new()
	glow.position = world.point(0,-44,4)
	glow.light_color = Color("9866ec")
	glow.omni_range = 18
	glow.light_energy = 0
	add_child(glow)
	camera = Camera3D.new()
	camera.name = "CinemaCamera"
	add_child(camera)
	camera.current = true
	camera.far = 250

func build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	overlay = Control.new()
	layer.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.theme = Style.make_theme()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for bottom in [false,true]:
		var bar := ColorRect.new()
		overlay.add_child(bar)
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE if bottom else Control.PRESET_TOP_WIDE)
		bar.offset_top = -75 if bottom else 0
		bar.offset_bottom = 0 if bottom else 55
	subtitle = Style.label("",24)
	overlay.add_child(subtitle)
	subtitle.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	subtitle.offset_left = 100
	subtitle.offset_right = -100
	subtitle.offset_top = -158
	subtitle.offset_bottom = -84
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_outline_color",Color.BLACK)
	subtitle.add_theme_constant_override("outline_size",6)
	chapter_title = Style.label("WAYFARER",74,Style.GOLD)
	overlay.add_child(chapter_title)
	chapter_title.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	chapter_title.offset_left = -480
	chapter_title.offset_right = 480
	chapter_title.offset_top = -80
	chapter_title.offset_bottom = 80
	chapter_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chapter_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chapter_title.add_theme_color_override("font_outline_color",Color("0b1720"))
	chapter_title.add_theme_constant_override("outline_size",5)
	chapter_title.hide()
	skip_button = Style.button("",func(): pass)
	overlay.add_child(skip_button)
	skip_button.custom_minimum_size = Vector2(280,38)
	skip_button.add_theme_font_size_override("font_size",15)
	skip_button.add_theme_color_override("font_color",Style.INK)
	skip_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	skip_button.offset_left = -315
	skip_button.offset_right = -25
	skip_button.offset_top = -63
	skip_button.offset_bottom = -25
	skip_button.button_down.connect(func(): mouse_held = true)
	skip_button.button_up.connect(func(): mouse_held = false)
	skip_progress = ProgressBar.new()
	overlay.add_child(skip_progress)
	skip_progress.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	skip_progress.offset_left = -315
	skip_progress.offset_right = -25
	skip_progress.offset_top = -20
	skip_progress.offset_bottom = -15
	skip_progress.max_value = HOLD_TIME
	skip_progress.show_percentage = false
	skip_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade = ColorRect.new()
	overlay.add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.color = Color.BLACK
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE

func keyframe(animation: Animation, property: NodePath, time: float, value: Variant) -> void:
	var track := -1
	for i in animation.get_track_count():
		if animation.track_get_path(i)==property: track = i
	if track<0:
		track = animation.add_track(Animation.TYPE_VALUE)
		animation.track_set_path(track,property)
	animation.track_insert_key(track,time,value)

func build_timeline() -> void:
	var animation := Animation.new()
	animation.length = LENGTH
	var shots := [
		[Vector3(24,17,27),Vector3(12,8,15),Vector3(-3,3,0)],
		[Vector3(-1,8,10),Vector3(0,7,-9),Vector3(0,6,-40)],
		[Vector3(-8,4,-25),Vector3(-20,3,-27),Vector3(-13,1,-33)],
		[Vector3(3,2,31),Vector3(3,2,17),Vector3(0,1,12)],
		[Vector3(16,11,17),Vector3(23,17,25),Vector3(-2,1,-9)]]
	for i in shots.size():
		for endpoint in [0,1]:
			var at: Vector3 = shots[i][endpoint]
			var target: Vector3 = shots[i][2]
			if i==3:
				# The arrival travels over a hill. Camera and look target must follow
				# that hill too, otherwise the view clips beneath its triangles.
				at.y += world.height_at(at.x,at.z)
				target = world.point(0,27.0-13.2*endpoint,1.3)
			var time := i*12.0+(11.99 if endpoint==1 else 0.0)
			keyframe(animation,NodePath("CinemaCamera:position"),time,at)
			keyframe(animation,NodePath("CinemaCamera:rotation"),time,Basis.looking_at((target-at).normalized(),Vector3.UP).get_euler())
			keyframe(animation,NodePath("CinemaCamera:fov"),time,52.0 if i==3 else 57.0)
	timeline = AnimationPlayer.new()
	timeline.name = "StoryTimeline"
	timeline.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	add_child(timeline)
	var library := AnimationLibrary.new()
	library.add_animation("Opening",animation)
	timeline.add_animation_library("",library)
	timeline.animation_finished.connect(func(_name: String): begin_exit(false))

func refresh_subtitle() -> void:
	if not is_instance_valid(subtitle): return
	subtitle.text = Localisation.text(SUBTITLES[clampi(shot,0,4)])
	skip_button.text = Localisation.text("intro.skipping") if exiting else Localisation.text("intro.hold") % (ControlBindings.binding_text("interact")+" / Esc")

func begin_exit(was_skipped: bool) -> void:
	if exiting: return
	exiting = true
	skipped = was_skipped
	exit_elapsed = 0
	refresh_subtitle()

func _process(delta: float) -> void:
	if finished: return
	if exiting:
		exit_elapsed += delta
		fade.color.a = clampf(exit_elapsed/0.65,0,1)
		if exit_elapsed>=0.65:
			finished = true
			for action in ["interact","pause"]: Input.action_release(action)
			get_tree().set_meta("wayfarer_intro_finished",true)
			print("OPENING_TRANSITION: skipped=%s timeline=%.2f wall_seconds=%.2f" % [skipped,elapsed,(Time.get_ticks_msec()-wall_start)/1000.0])
			get_tree().change_scene_to_file("res://scenes/game.tscn")
		return
	timeline.advance(delta)
	elapsed = timeline.current_animation_position
	var next_shot := mini(4,int(elapsed/12))
	if next_shot!=shot:
		shot = next_shot
		AudioDirector.request(["village","boss","wilderness","village","village"][shot])
		refresh_subtitle()
	var local_time := fmod(elapsed,12)
	fade.color.a = maxf(1-clampf(local_time/0.9,0,1),clampf((local_time-11.15)/0.85,0,1))
	chapter_title.visible = shot==4
	corruption.visible = shot==1
	glow.light_energy = (2.5+sin(elapsed*2)*0.45) if shot==1 else 0
	sun.light_energy = lerpf(sun.light_energy,0.09 if shot in [1,2] else 1.05,1-exp(-delta*2))
	world.environment.ambient_light_energy = lerpf(world.environment.ambient_light_energy,0.2 if shot in [1,2] else 0.36,1-exp(-delta*2))
	var sky: ProceduralSkyMaterial = world.environment.sky.sky_material
	var blend := 1-exp(-delta*2)
	var night := shot in [1,2]
	world.environment.fog_light_color = world.environment.fog_light_color.lerp(Color("182039") if night else Color("b3c9cf"),blend)
	world.environment.ambient_light_color = world.environment.ambient_light_color.lerp(Color("7186c4") if night else Color("a8c9d7"),blend)
	sky.ground_horizon_color = sky.ground_horizon_color.lerp(Color("1c2938") if night else Color("c5cec1"),blend)
	sky.ground_bottom_color = sky.ground_bottom_color.lerp(Color("101a25") if night else Color("7f9990"),blend)
	sky.sky_top_color = sky.sky_top_color.lerp(Color("142039") if shot in [1,2] else Color("327cb1"),1-exp(-delta*2))
	sky.sky_horizon_color = sky.sky_horizon_color.lerp(Color("383449") if shot in [1,2] else Color("8dbfd7"),1-exp(-delta*2))
	hero.visible = shot==3
	if shot==3:
		hero.position = world.point(0,27-local_time*1.1)
		hero.set_motion(1.1,true)
	for i in silhouettes.size():
		var actor := silhouettes[i]
		actor.visible = shot==2
		actor.position = world.point(-16+i*3+sin(elapsed*0.25+i),-36-i*2)
	bell.rotation.z = sin(elapsed*2.6)*0.22 if shot==0 else lerpf(bell.rotation.z,0,delta*4)
	if shot==0 and elapsed>=bell_count*4.0:
		bell_count += 1
		AudioDirector.play_sfx(overlay,"bell")
	var held := mouse_held or Input.is_action_pressed("interact") or Input.is_key_pressed(KEY_ESCAPE)
	hold_elapsed = minf(HOLD_TIME,hold_elapsed+delta) if held and elapsed>0.4 else 0.0
	skip_progress.value = hold_elapsed
	if hold_elapsed>=HOLD_TIME: begin_exit(true)
