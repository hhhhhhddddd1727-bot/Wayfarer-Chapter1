extends Node3D

const Style = preload("res://scripts/ui_style.gd")
const LENGTH := 180.0
const HOLD_TIME := 1.25
var definition: Dictionary
var timeline: AnimationPlayer
var camera: Camera3D
var sets: Node3D
var world: Node3D
var sun: DirectionalLight3D
var environment: Environment
var overlay: Control
var subtitle: Label
var chapter_title: Label
var title_subtitle: Label
var era_card: Label
var fade: ColorRect
var flash: ColorRect
var skip_button: Button
var skip_hint: Label
var skip_progress: ProgressBar
var hero: Node3D
var score: AudioStreamPlayer
var effects: AudioStreamPlayer
var narration: AudioStreamPlayer
var voice_streams: Dictionary = {}
var cue_index := -1
var elapsed := 0.0
var hold_elapsed := 0.0
var mouse_held := false
var shot := -1
var exiting := false
var exit_elapsed := 0.0
var finished := false
var skipped := false
var replay := false
var wall_start := 0
var transition_seconds := 0.0
var observed_shots: Array[String] = []

func _ready() -> void:
 get_tree().paused = false
 Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
 replay = get_tree().has_meta("wayfarer_cinematic_replay")
 get_tree().remove_meta("wayfarer_cinematic_replay")
 AudioDirector.begin_cinematic()
 definition = JSON.parse_string(FileAccess.get_file_as_string("res://data/opening.json"))
 sets = preload("res://scripts/cinematic/opening_sets.gd").new()
 add_child(sets)
 world = preload("res://scenes/world.tscn").instantiate()
 world.name = "Courtyard"
 add_child(world)
 for holder in world.find_children("*","WorldEnvironment",true,false): holder.environment = null
 for light in world.find_children("*","Light3D",true,false): light.light_energy = 0
 for label in get_tree().get_nodes_in_group("fixed_world_text"): label.hide()
 world.hide()
 hero = preload("res://scripts/visuals/skinned_adventurer.gd").new()
 hero.with_sword = false
 add_child(hero)
 hero.hide()
 build_environment()
 camera = Camera3D.new()
 camera.name = "CinemaCamera"
 camera.far = 400
 camera.near = .08
 add_child(camera)
 camera.current = true
 build_overlay()
 add_story_overlay()
 build_timeline()
 build_audio()
 Localisation.language_changed.connect(refresh_subtitle)
 wall_start = Time.get_ticks_msec()
 timeline.play("Opening")
 timeline.advance(0)
 evaluate(0)
 if AudioDirector.audible():
  score.play()
  effects.play()
 print("GRAND_OPENING_START: replay=%s renderer=%s authored_seconds=180" % [replay,RenderingServer.get_current_rendering_method()])

func build_environment() -> void:
 environment = Environment.new()
 environment.background_mode = Environment.BG_SKY
 var sky := Sky.new()
 sky.sky_material = ProceduralSkyMaterial.new()
 environment.sky = sky
 environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 environment.ambient_light_color = Color("99b9d1")
 environment.ambient_light_energy = .35
 environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
 environment.tonemap_exposure = 1.0
 environment.fog_enabled = true
 environment.fog_density = .0010
 environment.fog_sky_affect = .12
 if RenderingServer.get_current_rendering_method()=="forward_plus":
  environment.glow_enabled = true
  environment.glow_intensity = .45
  environment.glow_hdr_threshold = 1.2
  environment.ssao_enabled = true
  environment.ssao_radius = .9
 var holder := WorldEnvironment.new()
 holder.environment = environment
 add_child(holder)
 sun = DirectionalLight3D.new()
 sun.rotation_degrees = Vector3(-24,-38,0)
 sun.light_color = Color("ffe1ad")
 sun.shadow_enabled = true
 sun.directional_shadow_max_distance = 120
 sun.light_angular_distance = 2
 add_child(sun)

func add_story_overlay() -> void:
 flash = ColorRect.new()
 overlay.add_child(flash)
 flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 flash.color = Color(1,1,1,0)
 flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
 overlay.move_child(flash,0)
 title_subtitle = Style.label("grand.subtitle",24,Style.GOLD)
 overlay.add_child(title_subtitle)
 title_subtitle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 title_subtitle.offset_left = -500
 title_subtitle.offset_right = 500
 title_subtitle.offset_top = 55
 title_subtitle.offset_bottom = 105
 title_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 era_card = Style.label("grand.time_card",30,Style.GOLD)
 overlay.add_child(era_card)
 era_card.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
 era_card.offset_top = 80
 era_card.offset_bottom = 128
 era_card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func build_timeline() -> void:
 var animation := Animation.new()
 animation.length = LENGTH
 var track := animation.add_track(Animation.TYPE_VALUE)
 animation.track_set_path(track,NodePath(".:elapsed"))
 animation.track_insert_key(track,0,0.0)
 animation.track_insert_key(track,LENGTH,LENGTH)
 timeline = AnimationPlayer.new()
 timeline.name = "StoryTimeline"
 timeline.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 add_child(timeline)
 var library := AnimationLibrary.new()
 library.add_animation("Opening",animation)
 timeline.add_animation_library("",library)
 timeline.animation_finished.connect(func(_name: String): begin_exit(false))

func build_audio() -> void:
 score = AudioStreamPlayer.new()
 score.name = "CinematicScore"
 score.bus = "Music"
 score.volume_db = -9
 score.stream = preload("res://assets/audio/cinematic/opening-score.wav")
 add_child(score)
 effects = AudioStreamPlayer.new()
 effects.name = "CinematicEffects"
 effects.bus = "SFX"
 effects.volume_db = -6
 effects.stream = preload("res://assets/audio/cinematic/opening-effects.wav")
 add_child(effects)
 narration = AudioStreamPlayer.new()
 narration.name = "CinematicVoice"
 narration.bus = "SFX"
 narration.volume_db = -5
 add_child(narration)
 for cue in definition.cues:
  for code in ["en","zh_CN"]:
   voice_streams[cue.id+"-"+code] = load(cue["voice_"+code])

func refresh_subtitle() -> void:
 if not is_instance_valid(subtitle): return
 subtitle.text = Localisation.text(definition.cues[cue_index].key) if cue_index>=0 else ""
 skip_button.text = Localisation.text("grand.return" if replay else "intro.skipping") if exiting else Localisation.text("grand.skip")
 skip_hint.text = Localisation.text("intro.hold") % (ControlBindings.binding_text("interact")+" / Esc")
 # Language changes during a spoken line seek its equivalent translated line.
 if cue_index>=0 and AudioDirector.audible():
  var cue: Dictionary = definition.cues[cue_index]
  narration.stream = voice_streams[cue.id+"-"+Localisation.language]
  var offset := elapsed-float(cue.start)
  if offset<narration.stream.get_length(): narration.play(offset)
  else: narration.stop()

func seek(seconds: float) -> void:
 # QA/editor scrubbing uses the same scene evaluation as natural playback.
 timeline.seek(clampf(seconds,0,LENGTH-.001),true)
 elapsed = timeline.current_animation_position
 cue_index = -2
 evaluate(elapsed)
 if AudioDirector.audible():
  score.play(elapsed)
  effects.play(elapsed)

func vector(values: Array) -> Vector3:
 return Vector3(values[0],values[1],values[2])

func evaluate(time: float) -> void:
 var next_shot := 0
 for i in definition.shots.size():
  if time>=float(definition.shots[i].start): next_shot = i
 var spec: Dictionary = definition.shots[next_shot]
 if next_shot!=shot:
  shot = next_shot
  observed_shots.append(spec.id)
  print("GRAND_SHOT: %s at %.3f" % [spec.id,time])
 sets.update(time,spec.id)
 var arrival: bool = spec.id in ["traveler","pendant","title"]
 world.visible = arrival
 hero.visible = spec.id in ["traveler","pendant"]
 var blend := clampf((time-float(spec.start))/(float(spec.end)-float(spec.start)),0,1)
 var eased := smoothstep(0,1,blend)
 var at := vector(spec.camera_from).lerp(vector(spec.camera_to),eased)
 var target := vector(spec.target_from).lerp(vector(spec.target_to),eased)
 if arrival:
  at.y += world.height_at(at.x,at.z)
  target.y += world.height_at(target.x,target.z)
  var hero_z := 27-(time-151)*1.08 if spec.id=="traveler" else 14.04
  hero.position = world.point(0,hero_z)
  hero.set_motion(1.08 if spec.id=="traveler" else 0.0,true)
  if spec.id=="pendant": hero.rotation.y = -.35*smoothstep(163,167,time)
  else: hero.rotation.y = 0
 camera.position = at
 camera.look_at(target)
 camera.fov = float(spec.fov)
 if spec.id=="rupture":
  var prefs := get_node("/root/Preferences")
  var shake := clampf(float(prefs.values.get("shake",.35))/.35,0,2)
  camera.position += Vector3(sin(time*33),cos(time*29),0)*smoothstep(98,107,time)*.12*shake
 var dark: bool = spec.id in ["research","ritual","interruption","rupture","silence","memories","hollow"]
 var interior: bool = spec.id in ["heartfire","research","ritual","farewell","interruption","rupture"]
 sun.light_energy = .12 if dark else 1.25 if arrival or spec.id in ["capital","bridge","network"] else .48
 environment.ambient_light_energy = .23 if dark else .4
 sun.light_color = Color("aabbe4") if dark else Color("ffe1b5")
 environment.fog_light_color = Color("273747") if dark else Color("adaba8")
 environment.fog_density = .0018 if dark else .0007
 environment.ambient_light_color = Color("7e95c4") if dark else Color("a5bed0")
 var sky: ProceduralSkyMaterial = environment.sky.sky_material
 sky.sky_top_color = Color("152d47") if dark else Color("4d8aa9")
 sky.sky_horizon_color = Color("6b5668") if dark else Color("dfbca1")
 sky.ground_horizon_color = sky.sky_horizon_color
 sky.ground_bottom_color = Color("172b38") if dark else Color("788c81")
 if interior:
  environment.background_mode = Environment.BG_COLOR
  environment.background_color = Color("101825")
  environment.ambient_light_energy = .13
  environment.ambient_light_color = Color("7f94ab")
  environment.fog_light_color = Color("27313e")
  environment.fog_density = .004
  sun.light_energy = .10
 else:
  environment.background_mode = Environment.BG_SKY
  if spec.id in ["capital","bridge","network"]:
   environment.ambient_light_energy = .26
   environment.fog_density = .0004
 if spec.id=="years":
  var seasons := .5+.5*sin((time-113)*PI*.52)
  sun.light_energy = lerpf(.35,1.1,seasons)
  environment.fog_light_color = Color("89959d").lerp(Color("bc957f"),seasons)
 if RenderingServer.get_current_rendering_method()=="gl_compatibility":
  sun.light_energy *= .72
 var local := time-float(spec.start)
 var duration := float(spec.end)-float(spec.start)
 fade.color.a = maxf(1-clampf(local/.65,0,1),clampf((local-duration+.65)/.65,0,1))
 if spec.id in ["interruption","rupture"]: fade.color.a = 0
 flash.color.a = maxf(0,1-absf(time-103.1)/.7)*.93+maxf(0,1-absf(time-107.1)/.22)*.9
 chapter_title.visible = spec.id=="title"
 title_subtitle.visible = chapter_title.visible
 era_card.visible = (spec.id=="years" and time>=119 and time<126) or (spec.id=="silence" and time>=110.4)
 era_card.text = "grand.night_card" if spec.id=="silence" else "grand.time_card"
 var next_cue := -1
 for i in definition.cues.size():
  var cue: Dictionary = definition.cues[i]
  if time>=float(cue.start) and time<float(cue.end): next_cue = i
 if next_cue!=cue_index:
  cue_index = next_cue
  narration.stop()
  refresh_subtitle()
 # Every stem already contains PCM zeros here. Stop any possible voice tail.
 var silent: bool = time>=float(definition.silence[0]) and time<float(definition.silence[1])
 score.volume_db = -80 if silent else -9
 effects.volume_db = -80 if silent else -6
 if silent: narration.stop()

func begin_exit(was_skipped: bool) -> void:
 if exiting: return
 exiting = true
 skipped = was_skipped
 exit_elapsed = 0
 transition_seconds = (Time.get_ticks_msec()-wall_start)/1000.0
 refresh_subtitle()

func _process(delta: float) -> void:
 if finished: return
 if exiting:
  exit_elapsed += delta
  fade.color.a = clampf(exit_elapsed/.65,0,1)
  score.volume_db = -9-exit_elapsed*80
  effects.volume_db = -6-exit_elapsed*80
  narration.volume_db = -5-exit_elapsed*80
  if exit_elapsed>=.65:
   finished = true
   for action in ["interact","pause"]: Input.action_release(action)
   get_tree().set_meta("wayfarer_intro_finished",true)
   get_tree().set_meta("wayfarer_cinematic_result",{"skipped":skipped,"replay":replay,"timeline_seconds":elapsed,"wall_seconds":(Time.get_ticks_msec()-wall_start)/1000.0})
   print("OPENING_TRANSITION: skipped=%s replay=%s timeline=%.2f wall_seconds=%.3f" % [skipped,replay,elapsed,(Time.get_ticks_msec()-wall_start)/1000.0])
   get_tree().change_scene_to_file("res://scenes/main_menu.tscn" if replay else "res://scenes/game.tscn")
  return
 var step := delta
 if AudioDirector.audible() and score.playing:
  # The native mixer is the master clock. A slow viewport draw must catch up
  # to the heard music instead of rewinding it to a smoothed frame delta.
  var audible_time := score.get_playback_position()+AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency()
  step = maxf(0,audible_time-elapsed)
 timeline.advance(step)
 elapsed = timeline.current_animation_position
 evaluate(elapsed)

 var held := mouse_held or Input.is_action_pressed("interact") or Input.is_key_pressed(KEY_ESCAPE)
 hold_elapsed = minf(HOLD_TIME,hold_elapsed+delta) if held and elapsed>.4 else 0.0
 skip_progress.value = hold_elapsed
 if hold_elapsed>=HOLD_TIME: begin_exit(true)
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
 skip_button = Style.button("",func(): begin_exit(true))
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
 skip_hint = Style.label("",14,Style.MUTED)
 overlay.add_child(skip_hint)
 skip_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
 skip_hint.offset_left = 25
 skip_hint.offset_top = -60
 skip_hint.offset_right = 500
 skip_hint.offset_bottom = -24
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


