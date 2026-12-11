extends SceneTree
func _initialize():call_deferred("run")
func run():
 var prefs=root.get_node("Preferences")
 var original: Dictionary=prefs.values.duplicate(true)
 prefs.values=prefs.DEFAULTS.duplicate(true)
 prefs.apply()
 root.get_node("Localisation").apply_preferences()
 change_scene_to_file("res://scenes/opening_cinematic.tscn")
 for i in 8:await process_frame
 if not current_scene.get("timeline"):quit(1);return
 paused=true
 var geo=preload("res://scripts/visuals/geo.gd")
 var cache_before:int=geo.materials.size()
 for i in 600:current_scene.sets.update(113+i*.023,"years")
 var growth:int=geo.materials.size()-cache_before
 print("GRAND_MATERIAL_STRESS: 600 animated evaluations cache_growth=",growth)
 if growth>4:push_error("Cinematic animation creates unbounded cached materials");quit(1);return
 var suffix:="-compatibility" if RenderingServer.get_current_rendering_method()=="gl_compatibility" else ""
 for shot in current_scene.definition.shots:
  for label in ["start","middle","end"]:
   var at:float=shot.start+.8 if label=="start" else shot.end-.8 if label=="end" else (shot.start+shot.end)*.5
   current_scene.seek(at)
   for i in 3:await process_frame
   RenderingServer.force_draw(false)
   root.get_texture().get_image().save_png("res://test-artifacts/sweep-"+shot.id+"-"+label+suffix+".png")
 prefs.values=original
 prefs.apply()
 print("GRAND_CAMERA_SWEEP: 48 actual renders renderer=",RenderingServer.get_current_rendering_method())
 quit()
