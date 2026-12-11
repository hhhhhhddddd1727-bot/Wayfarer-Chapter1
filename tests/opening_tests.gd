extends SceneTree
var checks := 0
var failures := 0
var native := false
var suffix := ""
var original_preferences: Dictionary
var original_path: String
var original_bindings: Dictionary
var capture_bus: AudioEffectCapture
var watched: Array[String] = []
var samples: Array[float] = []
var previous_tick := 0
var wall_start := 0
var full_wall := 0.0
var max_sync := 0.0
func _initialize(): call_deferred("run")
func check(ok: bool,label: String):
 checks += 1
 print("OPENING: ",label," -> ",ok)
 if not ok:
  failures += 1
  push_error(label)
func frames(n: int):
 for i in n:
  await physics_frame
  await process_frame
 await create_timer(0,true).timeout
func capture(label: String):
 if not native: return
 await create_timer(0,true).timeout
 RenderingServer.force_draw(false)
 var dir := "res://evidence/grand-opening"
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
 root.get_texture().get_image().save_png(dir+"/"+label+suffix+".png")
func until_time(time: float):
 while current_scene.name=="Opening" and current_scene.elapsed<time:
  await process_frame
  await create_timer(0,true).timeout
  if native:
   var tick := Time.get_ticks_usec()
   if previous_tick>0: samples.append((tick-previous_tick)/1000.0)
   previous_tick = tick
   if current_scene.score.playing:
    max_sync = maxf(max_sync,absf(current_scene.score.get_playback_position()+AudioServer.get_time_since_last_mix()-current_scene.elapsed))
 await create_timer(0,true).timeout
func start_new():
 change_scene_to_file("res://scenes/main_menu.tscn")
 await frames(4)
 current_scene.start_button.pressed.emit()
 await frames(4)
func gameplay_state() -> Dictionary:
 var result: Dictionary = current_scene.snapshot()
 return {"inventory":result.inventory,"quests":result.quests,"chapter":result.chapter,"position":result.position,"health":result.health,"checkpoints":result.checkpoints}
func rms() -> float:
 var data := capture_bus.get_buffer(capture_bus.get_frames_available())
 var energy := 0.0
 for point in data: energy += point.length_squared()*.5
 return sqrt(energy/maxi(1,data.size()))
func run():
 native = DisplayServer.get_name()!="headless"
 suffix = "-compatibility" if RenderingServer.get_current_rendering_method()=="gl_compatibility" else ""
 var prefs := root.get_node("Preferences")
 original_preferences = prefs.values.duplicate(true)
 original_path = prefs.config_path
 prefs.config_path = "user://test_runs/grand_opening_%d/preferences.cfg" % Time.get_ticks_usec()
 prefs.values = prefs.DEFAULTS.duplicate(true)
 prefs.apply()
 root.get_node("Localisation").apply_preferences()
 var bindings := root.get_node("ControlBindings")
 original_bindings = bindings.bindings.duplicate(true)
 bindings.bindings = bindings.defaults.duplicate(true)
 bindings.apply()
 if native:
  capture_bus = AudioEffectCapture.new()
  capture_bus.buffer_length = 2
  AudioServer.add_bus_effect(0,capture_bus)
 await start_new()
 check(current_scene.name=="Opening","New Game opens actual 3D cinematic")
 if not current_scene.get("timeline"):
  quit(1)
  return
 wall_start = current_scene.wall_start
 if native: root.grab_focus()
 check(get_nodes_in_group("player").is_empty(),"cinematic isolates gameplay inputs")
 check(current_scene.timeline.get_animation("Opening").length==180,"authored duration 180 seconds")
 check(current_scene.definition.shots.size()==16,"sixteen authored camera shots")
 check(current_scene.score.bus=="Music" and current_scene.effects.bus=="SFX" and current_scene.narration.bus=="SFX","all stems use preference-controlled buses")
 check(absf(current_scene.score.stream.get_length()-180)<.01,"score covers full duration")
 check(absf(current_scene.effects.stream.get_length()-180)<.01,"effects cover full duration")
 var speech_fits := true
 for cue in current_scene.definition.cues:
  for code in ["en","zh_CN"]:
   speech_fits = speech_fits and current_scene.voice_streams[cue.id+"-"+code].get_length()<float(cue.end)-float(cue.start)
 check(speech_fits,"every EN/zh spoken line fits its synchronized subtitle window")
 await until_time(2)
 Input.action_press("interact")
 await frames(10)
 Input.action_release("interact")
 check(current_scene.name=="Opening" and not current_scene.exiting,"brief gameplay press cannot skip")
 await frames(2)
 check(current_scene.hold_elapsed==0,"release clears hold meter")
 var shot_times := [7.0,20.0,31.0,43.0,55.0,69.0,84.0,94.0,104.0,108.8,121.0,132.0,145.0,158.0,167.0,176.0]
 var previous := Vector3.INF
 for i in shot_times.size():
  if i==8:
   await until_time(103.2)
   if native: capture_bus.clear_buffer()
  if i==9:
   await until_time(107.9)
   if native: capture_bus.clear_buffer()
  await until_time(shot_times[i])
  check(current_scene.shot==i,"natural playback reaches shot %d" % i)
  var spec: Dictionary = current_scene.definition.shots[i]
  watched.append(spec.id)
  var at: Vector3 = current_scene.camera.position
  check(previous==Vector3.INF or previous.distance_to(at)>1,"shot %d changes camera composition" % i)
  previous = at
  await capture(spec.id)
  if i==0:
   check(current_scene.subtitle.text.contains("Valedorn"),"English story subtitle visible")
   check(current_scene.sets.citizens[0].current_clip=="Walking_A","capital has moving skinned citizens")
  elif i==2:
   check(current_scene.sets.garden_stone.material_override.emission_enabled,"recognizable powered Waystone")
  elif i==3:
   check(current_scene.sets.flame.visible and current_scene.sets.core_light.light_energy>1,"animated Heartfire centerpiece lights hall")
   prefs.set_value("language","zh_CN")
   check(current_scene.subtitle.text.contains("心火"),"live Chinese subtitle switching")
   check(current_scene.subtitle.get_theme_font("font").has_char("火".unicode_at(0)),"bundled Chinese glyph coverage")
   await capture("heartfire-zh")
   prefs.set_value("language","en")
  elif i==4:
   check(current_scene.sets.scholar.current_clip=="Interact","scholar studies binding at research table")
  elif i==5:
   check(current_scene.sets.scholar.current_clip=="Spellcasting","ritual uses skeletal casting animation")
  elif i==6:
   check(current_scene.sets.queen.attachments.has("head") and current_scene.sets.child.visible,"royal farewell has crowned queen and visible child")
   var queen: Node3D = current_scene.sets.queen
   var arm: int = queen.bone_index("upperarm.l")
   check(arm>=0 and queen.skeleton.get_bone_pose_rotation(arm).angle_to(queen.skeleton.get_bone_rest(arm).basis.get_rotation_quaternion())>.15,"farewell has authored reach pose")
  elif i==7:
   check(current_scene.sets.queen.current_clip=="Running_A" and not current_scene.sets.child.visible,"queen moves toward ritual without showing child's fate")
  elif i==8:
   check(current_scene.sets.shockwave.visible and current_scene.sets.debris[0].visible,"rupture renders expanding wave and moving debris")
   if native:
    var level := rms()
    check(level>.0001,"cataclysm reaches actual mixer RMS %.9f" % level)
  elif i==9:
   check(current_scene.sets.city_buildings[0].position.y<0,"capital architecture collapses")
   if native:
    var level := rms()
    check(level<.00001,"Night of Silence is complete mixer silence RMS %.9f" % level)
  elif i==10:
   check(current_scene.era_card.visible,"120-year time passage card visible")
  elif i==11:
   check(current_scene.sets.echoes[0].visible,"memories appear as fading animated echoes")
  elif i==12:
   check(current_scene.sets.monsters.size()==3,"aftermath reuses three gameplay enemy models")
  elif i==13:
   check(current_scene.hero.visible and current_scene.hero.clip=="Walking_A","existing animated traveler approaches actual Fernhollow")
  elif i==14:
   check(current_scene.hero.skeleton.find_child("HeartfirePendant",false,false)!=null,"traveler carries shared flame pendant")
   check(current_scene.subtitle.text=="When the last light fades, follow the road home.","mysterious final spoken line preserves exact text")
   if native:
    check(current_scene.narration.playing and rms()>.0001,"remembered line reaches native mixer")
  elif i==15:
   check(current_scene.chapter_title.visible and current_scene.title_subtitle.visible,"final title and subtitle rendered")
 while current_scene.name=="Opening": await process_frame
 full_wall = float(get_meta("wayfarer_cinematic_result").wall_seconds)
 await frames(12)
 check(current_scene.name=="Game" and not paused and current_scene.player.controls_enabled,"full watch reaches playable scene")
 check(current_scene.player.is_on_floor(),"full watch player lands safely")
 if native:
  check(Input.mouse_mode==Input.MOUSE_MODE_CAPTURED,"watch restores mouse capture")
  check(full_wall>=180 and full_wall<184,"unaccelerated wall duration approximately 3 minutes")
  check(max_sync<.35,"score/timeline drift bounded during natural playback")
  samples.sort()
  print("GRAND_NATIVE_DURATION: seconds=%.3f median_frame_ms=%.3f p95_frame_ms=%.3f max_audio_drift=%.4f renderer=%s gpu=%s" % [full_wall,samples[int(samples.size()*.5)],samples[int(samples.size()*.95)],max_sync,RenderingServer.get_current_rendering_method(),RenderingServer.get_video_adapter_name()])
 var completed_state := gameplay_state()
 await capture("gameplay-after-watch")
 await start_new()
 await until_time(1)
 Input.action_press("interact")
 await frames(25)
 check(current_scene.hold_elapsed>.1 and current_scene.skip_progress.value>.1 and not current_scene.exiting,"held skip visibly fills")
 while current_scene.name=="Opening": await process_frame
 Input.action_release("interact")
 await frames(12)
 check(current_scene.name=="Game" and current_scene.player.controls_enabled,"held skip reaches valid gameplay")
 check(gameplay_state()==completed_state,"watch and skip preserve identical initial save/resources")
 if native: check(Input.mouse_mode==Input.MOUSE_MODE_CAPTURED,"skip restores mouse capture")
 # Replay never touches gameplay/save state and always returns to menu.
 change_scene_to_file("res://scenes/main_menu.tscn")
 await frames(4)
 set_meta("wayfarer_cinematic_replay",true)
 change_scene_to_file("res://scenes/opening_cinematic.tscn")
 await frames(4)
 check(current_scene.replay,"gallery starts explicit replay")
 current_scene.skip_button.pressed.emit()
 while current_scene.name=="Opening": await process_frame
 check(current_scene.name=="MainMenu","click skip in replay returns to gallery/menu")
 # Continue retains the prior bypass path.
 set_meta("wayfarer_load_on_start",true)
 current_scene.start_game()
 await frames(5)
 check(current_scene.name=="Game","Continue bypasses cinematic")
 remove_meta("wayfarer_intro_finished")
 prefs.values = original_preferences
 prefs.config_path = original_path
 prefs.apply()
 root.get_node("Localisation").apply_preferences()
 bindings.bindings = original_bindings
 bindings.apply()
 if native: AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
 print("OPENING_RESULT: %d checks, %d failures" % [checks,failures])
 quit(1 if failures else 0)

