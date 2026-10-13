extends SceneTree
var checks := 0
var failures := 0
func _initialize():call_deferred("run")
func check(ok: bool,label: String):
 checks+=1
 print("ARCHITECTURE: ",label," -> ",ok)
 if not ok:failures+=1;push_error(label)
func settle():
 for i in 4:await process_frame
 await create_timer(0,true).timeout
func capture(label: String):
 if DisplayServer.get_name()=="headless":return
 RenderingServer.force_draw(false)
 var suffix := "-compatibility" if RenderingServer.get_current_rendering_method()=="gl_compatibility" else ""
 var dir := "res://evidence/grand-opening/architecture-pass"
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
 root.get_texture().get_image().save_png(dir+"/"+label+suffix+".png")
func run():
 var prefs := root.get_node("Preferences")
 var original: Dictionary = prefs.values.duplicate(true)
 prefs.values = prefs.DEFAULTS.duplicate(true)
 prefs.apply()
 root.get_node("Localisation").apply_preferences()
 change_scene_to_file("res://scenes/opening_cinematic.tscn")
 await settle()
 paused = true
 var palace: Node3D
 for building in current_scene.sets.city_buildings:
  if building.has_meta("royal_landmark"):palace=building
 check(palace!=null,"original palace identity remains in collapse/restoration group")
 var bounds := AABB()
 var count := 0
 for mesh in palace.find_children("*","MeshInstance3D",true,false):
  var box: AABB = (palace.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
  bounds = box if count==0 else bounds.merge(box)
  count+=1
 check(bounds.size.x>45 and bounds.size.z>40,"actual landmark includes broad transept and long nave")
 check(count<=16,"new architecture stays batched within 16 material draws")
 print("ARCHITECTURE_BOUNDS: ",bounds," batched_meshes=",count)
 current_scene.seek(7)
 await settle();await capture("capital")
 current_scene.seek(20)
 await settle();await capture("bridge")
 current_scene.seek(120)
 await settle();await capture("ruins")
 current_scene.seek(109)
 await settle()
 check(palace.position.y<0,"entire extended palace participates in Night of Silence collapse")
 current_scene.seek(7)
 await settle()
 check(is_equal_approx(palace.position.y,0),"extended landmark restores correctly after seeking")
 paused=false
 change_scene_to_file("res://scenes/main_menu.tscn")
 await settle()
 check(current_scene.get_node("TitleBackdrop").capital.city_buildings.size()==107,"title retains inhabited wards and shared architectural landmark")
 await capture("title")
 prefs.values = original
 prefs.apply()
 root.get_node("Localisation").apply_preferences()
 print("ARCHITECTURE_RESULT: %d checks, %d failures" % [checks,failures])
 quit(1 if failures else 0)
