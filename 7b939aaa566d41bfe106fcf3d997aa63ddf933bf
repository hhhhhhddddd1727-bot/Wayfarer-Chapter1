extends SceneTree
var checks := 0
var failures := 0
func _initialize(): call_deferred("run")
func check(ok: bool,label: String) -> void:
 checks += 1
 print("DRAMA: ",label," -> ",ok)
 if not ok:
  failures += 1
  push_error(label)
func settle() -> void:
 for i in 3: await process_frame
 await create_timer(0,true).timeout
func run() -> void:
 var prefs := root.get_node("Preferences")
 var original: Dictionary = prefs.values.duplicate(true)
 prefs.values = prefs.DEFAULTS.duplicate(true)
 prefs.apply()
 root.get_node("Localisation").apply_preferences()
 change_scene_to_file("res://scenes/opening_cinematic.tscn")
 for i in 8: await process_frame
 if not current_scene.get("timeline") or not is_instance_valid(current_scene.sets.rupture_effect): quit(1); return
 paused = true
 var sets: Node3D = current_scene.sets
 current_scene.seek(84)
 await settle()
 var chest: Vector3 = sets.child.pendant.global_position+Vector3(0,.06,0)
 var left: Vector3 = sets.queen.bone_world("wrist.l")
 var right: Vector3 = sets.queen.bone_world("wrist.r")
 check(left.distance_to(chest+Vector3(0,0,-.16))<.18,"left hand reaches child's shoulder distance=%.3f" % left.distance_to(chest+Vector3(0,0,-.16)))
 check(right.distance_to(chest+Vector3(0,0,.16))<.18,"right hand reaches child's shoulder distance=%.3f" % right.distance_to(chest+Vector3(0,0,.16)))
 check(sets.child.pendant.visible and not sets.queen.pendant.visible,"pendant passes to child without duplicating held prop")
 current_scene.seek(97.99)
 await settle()
 var before: Vector3 = sets.queen.position
 current_scene.seek(98.01)
 await settle()
 check(before.distance_to(sets.queen.position)<.06,"queen remains continuous across interruption/rupture cut")
 current_scene.seek(104)
 await settle()
 var effect: Node3D = sets.rupture_effect
 var spark: Transform3D = effect.sparks.multimesh.get_instance_transform(0)
 var piece: Transform3D = effect.fragments[0].transform
 var node_count := get_node_count()
 var geo = preload("res://scripts/visuals/geo.gd")
 var material_count: int = geo.materials.size()
 for i in 80:
  current_scene.seek(79 if i%2==0 else 106)
 current_scene.seek(104)
 await settle()
 check(effect.sparks.multimesh.get_instance_transform(0).is_equal_approx(spark) and effect.fragments[0].transform.is_equal_approx(piece),"replaying rupture preserves deterministic spark/debris trajectories")
 check(get_node_count()==node_count and geo.materials.size()==material_count,"repeated scene seeking creates no extra effect nodes/materials")
 current_scene.seek(84)
 await settle()
 check(sets.queen.bone_world("wrist.l").distance_to(left)<.001 and sets.queen.bone_world("wrist.r").distance_to(right)<.001,"replayed embrace has no accumulating bone rotations")
 current_scene.seek(113.1)
 await settle()
 check(not effect.visible and not sets.city_front.visible and not sets.child.visible,"aftermath hides rupture effects and conceals child's fate")
 prefs.values.shake = 0.0
 current_scene.seek(104)
 await settle()
 var spec: Dictionary = current_scene.definition.shots[current_scene.shot]
 var expected: Vector3 = current_scene.vector(spec.camera_from).lerp(current_scene.vector(spec.camera_to),smoothstep(0,1,(104.0-float(spec.start))/(float(spec.end)-float(spec.start))))
 check(current_scene.camera.position.distance_to(expected)<.001,"zero camera-shake preference removes cinematic shake")
 prefs.values.shake = prefs.DEFAULTS.shake
 if DisplayServer.get_name()!="headless":
  var suffix := "-compatibility" if RenderingServer.get_current_rendering_method()=="gl_compatibility" else ""
  for time in [79.0,81.0,84.0,101.0,102.7,104.0,107.8,109.0]:
   current_scene.seek(time)
   await settle()
   RenderingServer.force_draw(false)
   root.get_texture().get_image().save_png("res://test-artifacts/drama-%.1f%s.png" % [time,suffix])
 prefs.values = original
 prefs.apply()
 print("DRAMA_RESULT: %d checks, %d failures renderer=%s" % [checks,failures,RenderingServer.get_current_rendering_method()])
 quit(1 if failures else 0)
