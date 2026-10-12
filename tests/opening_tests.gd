extends SceneTree
var checks:=0
var failures:=0
var native:=false
var suffix:=""
var original_preferences: Dictionary
var original_path: String
func _initialize(): call_deferred("run")
func check(ok: bool,label: String):
 checks+=1
 print("OPENING: ",label," -> ",ok)
 if not ok:
  failures+=1
  push_error(label)
func frames(n: int):
 for i in n:
  await physics_frame
  await process_frame
func capture(label: String):
 if not native: return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://test-artifacts/opening-"+label+suffix+".png")
func until_time(time: float):
 while current_scene.name=="Opening" and current_scene.elapsed<time: await process_frame
func start_new():
 change_scene_to_file("res://scenes/main_menu.tscn")
 await frames(4)
 current_scene.start_button.pressed.emit()
 await frames(4)
func gameplay_state() -> Dictionary:
 var result: Dictionary=current_scene.snapshot()
 # Finishing and skipping both start fresh. Frame-based movement/regen clocks
 # are transient; only progression, resources and start position are compared.
 return {"inventory":result.inventory,"quests":result.quests,"chapter":result.chapter,"position":result.position,"health":result.health,"checkpoints":result.checkpoints}
func run():
 native=DisplayServer.get_name()!="headless"
 suffix="-compatibility" if RenderingServer.get_current_rendering_method()=="gl_compatibility" else ""
 var prefs:=root.get_node("Preferences")
 original_preferences=prefs.values.duplicate(true)
 original_path=prefs.config_path
 prefs.config_path="user://test_runs/opening_%d/preferences.cfg" % Time.get_ticks_usec()
 prefs.values=prefs.DEFAULTS.duplicate(true)
 prefs.apply()
 root.get_node("Localisation").apply_preferences()
 var bindings:=root.get_node("ControlBindings")
 bindings.bindings=bindings.defaults.duplicate(true)
 bindings.apply()
 await start_new()
 if native: root.grab_focus()
 check(current_scene.name=="Opening","New Game opens in-game cinematic")
 check(get_nodes_in_group("player").is_empty(),"cinematic prevents gameplay/combat inputs")
 check(current_scene.timeline.get_animation("Opening").length==60,"authored duration 60 seconds")
 await until_time(2)
 Input.action_press("interact")
 await frames(10)
 Input.action_release("interact")
 check(current_scene.name=="Opening" and not current_scene.exiting,"single brief press cannot skip")
 await frames(2)
 check(current_scene.hold_elapsed==0,"release resets held-skip indicator")
 var shot_times:=[3.0,15.0,27.0,39.0,51.0]
 var previous:=Vector3.INF
 for i in shot_times.size():
  await until_time(shot_times[i])
  check(current_scene.shot==i,"story shot %d reached" % i)
  var at: Vector3=current_scene.camera.position
  check(previous==Vector3.INF or previous.distance_to(at)>5,"shot %d has actual camera movement/cut" % i)
  previous=at
  if i==0:
   check(current_scene.subtitle.text.contains("centuries"),"English subtitle visible")
   await capture("peace-en")
   prefs.set_value("language","zh_CN")
   check(current_scene.subtitle.text.contains("风境"),"live Simplified Chinese subtitle")
   check(current_scene.subtitle.get_theme_font("font").has_char("铃".unicode_at(0)),"bundled font contains Chinese bell glyph")
   await capture("peace-zh")
  elif i==1:
   check(current_scene.corruption.visible and current_scene.sun.light_energy<0.3,"night lighting and forest glow visible")
   await capture("silence-zh")
  elif i==2:
   check(current_scene.silhouettes[0].visible,"caravan disappearance includes animated silhouettes")
   await capture("caravan-zh")
  elif i==3:
   check(current_scene.hero.visible and current_scene.hero.clip=="Walking_A","animated wanderer arrival")
   await capture("arrival-zh")
  else:
   check(current_scene.chapter_title.visible,"title shot rendered")
   await capture("title-zh")
 while current_scene.name=="Opening": await process_frame
 await frames(12)
 check(current_scene.name=="Game" and not paused and current_scene.player.controls_enabled,"full watch reaches playable scene")
 check(current_scene.player.is_on_floor(),"full watch player lands safely")
 if native: check(Input.mouse_mode==Input.MOUSE_MODE_CAPTURED,"full watch restores mouse capture")
 var completed_state:=gameplay_state()
 await capture("gameplay-after-watch")
 await start_new()
 check(current_scene.name=="Opening","new session replays intro")
 await until_time(1)
 Input.action_press("interact")
 await frames(25)
 check(current_scene.hold_elapsed>0.1 and current_scene.skip_progress.value>0.1 and not current_scene.exiting,"held skip visibly fills without early skip")
 while current_scene.name=="Opening": await process_frame
 Input.action_release("interact")
 await frames(12)
 check(current_scene.name=="Game" and not paused and current_scene.player.controls_enabled,"held skip reaches valid gameplay")
 check(gameplay_state()==completed_state,"skip and full watch have identical starting progression/resources/position")
 if native: check(Input.mouse_mode==Input.MOUSE_MODE_CAPTURED,"skip restores mouse capture")
 prefs.load_preferences()
 check(prefs.values.language=="zh_CN","language persisted through settings reload")
 # Loading uses the same menu entry point but must bypass Opening.
 current_scene.return_to_menu()
 await frames(4)
 set_meta("wayfarer_load_on_start",true)
 current_scene.start_game()
 await frames(5)
 check(current_scene.name=="Game","Continue path bypasses cinematic")
 remove_meta("wayfarer_intro_finished")
 prefs.values=original_preferences
 prefs.config_path=original_path
 prefs.apply()
 root.get_node("Localisation").apply_preferences()
 print("OPENING_RESULT: %d checks, %d failures" % [checks,failures])
 quit(1 if failures else 0)
