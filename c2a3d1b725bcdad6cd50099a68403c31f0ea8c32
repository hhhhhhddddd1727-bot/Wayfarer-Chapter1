extends SceneTree
var checks := 0
var failures := 0
func _initialize():call_deferred("run")
func check(ok: bool,label: String):
 checks += 1
 print("HUMAN: ",label," -> ",ok)
 if not ok:
  failures += 1
  push_error(label)
func run():
 var cast: Array[Node3D] = []
 for role in ["queen","king","scholar","child","citizen"]:
  var actor := preload("res://scripts/cinematic_actor.gd").new()
  actor.role = role
  root.add_child(actor)
  cast.append(actor)
  check(actor.model.find_children("*","Skeleton3D",true,false).size()==1,role+" uses one outfit skeleton")
  check(actor.bone_index("head")>=0 and actor.bone_index("wrist.l")>=0 and actor.bone_index("wrist.r")>=0,role+" has compatible head/hand bones")
  check(actor.animator.has_animation("Walking_A") and actor.animator.has_animation("Spellcasting") and actor.animator.has_animation("Hit_A"),role+" has required animated actions")
  var root_motion := false
  for name in actor.animator.get_animation_list():
   var clip: Animation = actor.animator.get_animation(name)
   for track in clip.get_track_count():
    if str(clip.track_get_path(track)).ends_with(":root"):root_motion = true
  check(not root_motion,role+" leaves scene displacement outside animation")
 check(cast[0].animator.get_animation("Idle")!=cast[1].animator.get_animation("Idle"),"cast owns private animation resources")
 var queen: Node3D = cast[0]
 queen.pose("Kneel",1.1)
 for i in 3:await process_frame
 await create_timer(0,true).timeout
 check(absf(queen.gown.position.y-queen.gown.scale.y-.045)<.002,"kneeling gown hem remains above the floor")
 check(queen.bone_world("head").y>queen.bone_world("chest").y+.2,"farewell preserves upright readable head/torso")
 for actor in cast:actor.queue_free()
 print("HUMAN_RESULT: %d checks, %d failures" % [checks,failures])
 quit(1 if failures else 0)
