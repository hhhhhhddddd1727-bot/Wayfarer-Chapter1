extends SceneTree
var checks := 0
var failures := 0
func _initialize():call_deferred("run")
func check(ok: bool,label: String):
 checks+=1
 print("ACTING: ",label," -> ",ok)
 if not ok:failures+=1;push_error(label)
func settle():
 for i in 4:await process_frame
 await create_timer(0,true).timeout
func capture(label: String):
 if DisplayServer.get_name()=="headless":return
 RenderingServer.force_draw(false)
 var suffix := "-compatibility" if RenderingServer.get_current_rendering_method()=="gl_compatibility" else ""
 var dir := "res://evidence/grand-opening/acting-pass"
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
 root.get_texture().get_image().save_png(dir+"/"+label+suffix+".png")
func run():
 var prefs := root.get_node("Preferences")
 var original: Dictionary = prefs.values.duplicate(true)
 prefs.values=prefs.DEFAULTS.duplicate(true)
 prefs.apply();root.get_node("Localisation").apply_preferences()
 change_scene_to_file("res://scenes/opening_cinematic.tscn")
 await settle()
 paused=true
 var queen: Node3D = current_scene.sets.queen
 var child: Node3D = current_scene.sets.child
 check(queen.expressive_head!=null and child.expressive_head!=null,"both actors have private expressive heads")
 check(queen.expressive_head.mesh.get_blend_shape_count()==3 and child.expressive_head.mesh.get_blend_shape_count()==3,"three bounded authored facial channels")
 var original_head: Node3D = preload("res://assets/humans/heads/Female_Head.gltf").instantiate()
 var imported: MeshInstance3D = original_head.find_child("Female_Head",true,false) if not original_head is MeshInstance3D else original_head
 check(imported.mesh.get_blend_shape_count()==0,"imported source head remains immutable")
 var bounded := true
 var valid_normals := true
 for actor in [queen,child]:
  var mesh: ArrayMesh = actor.expressive_head.mesh
  for surface in mesh.get_surface_count():
   var base: PackedVector3Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
   for shape in mesh.surface_get_blend_shape_arrays(surface):
    var points: PackedVector3Array = shape[Mesh.ARRAY_VERTEX]
    var normals: PackedVector3Array = shape[Mesh.ARRAY_NORMAL]
    for index in points.size():
     bounded = bounded and points[index].distance_to(base[index])<.03
     valid_normals = valid_normals and normals[index].is_finite() and normals[index].length_squared()>.8
 check(bounded,"facial targets keep the skull within three centimetres of its base geometry")
 check(valid_normals,"facial targets preserve finite nonzero shading normals")
 original_head.free()
 current_scene.seek(82)
 await settle();await capture("pendant-glance")
 current_scene.seek(83.3)
 await settle()
 check(queen.expressive_head.get_blend_shape_value(0)>.95,"authored queen blink reaches closure")
 await capture("blink")
 current_scene.seek(86)
 await settle();await capture("reassurance")
 var hand: Vector3 = child.bone_world("wrist.l")
 var target: Vector3 = queen.bone_world("wrist.r")+Vector3(0,.015,0)
 check(hand.distance_to(target)<.10,"child returns reassuring touch within ten centimetres")
 check(queen.expressive_head.get_blend_shape_value(2)>.25,"comfort adds restrained facial softening")
 var rotation: Quaternion = queen.skeleton.get_bone_pose_rotation(queen.skeleton.find_bone("spine_02"))
 current_scene.seek(79);await settle()
 current_scene.seek(86);await settle()
 check(queen.skeleton.get_bone_pose_rotation(queen.skeleton.find_bone("spine_02")).angle_to(rotation)<.001,"acting seeks without accumulating torso rotation")
 check(child.bone_world("wrist.l").distance_to(hand)<.001,"touch seeks deterministically")
 current_scene.seek(90.1);await settle()
 check(not child.visible,"interruption conceals child's fate")
 check(queen.expressive_head.get_blend_shape_value(0)==0 and queen.expressive_head.get_blend_shape_value(1)==0,"expressions reset outside the farewell")
 prefs.values=original;prefs.apply();root.get_node("Localisation").apply_preferences()
 print("ACTING_RESULT: %d checks, %d failures" % [checks,failures])
 quit(1 if failures else 0)
