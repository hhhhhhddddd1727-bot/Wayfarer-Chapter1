extends SceneTree
var checks := 0
var failures := 0
func _initialize():call_deferred("run")
func check(ok: bool,label: String):
 checks+=1
 print("TRAVELER: ",label," -> ",ok)
 if not ok:failures+=1;push_error(label)
func settle():
 await create_timer(.16,true).timeout
 for i in 3:await process_frame
 await create_timer(0,true).timeout
func capture(label: String):
 if DisplayServer.get_name()=="headless":return
 RenderingServer.force_draw(false)
 var suffix: String="-compatibility" if RenderingServer.get_current_rendering_method()=="gl_compatibility" else ""
 root.get_texture().get_image().save_png("res://test-artifacts/traveler-"+label+suffix+".png")
func run():
 change_scene_to_file("res://scenes/game.tscn")
 for i in 15:await process_frame
 var game=current_scene
 game.save_store.path="user://test_runs/traveler_%d/journey.json" % Time.get_ticks_usec()
 var player=game.player
 game.set_paused(false)
 player.set_physics_process(false)
 player.set_process(false)
 for foe in get_nodes_in_group("enemies"):foe.set_physics_process(false)
 var visual=player.visual
 var camera: Camera3D=player.get_node("CameraPivot/SpringArm3D/Camera3D")
 camera.reparent(game,true)
 camera.position=player.position+Vector3(3.2,1.9,-4)
 camera.look_at(player.position+Vector3(0,1.1,0))
 camera.fov=37
 check(visual.skeleton.get_bone_count()==65,"normal-proportion articulated humanoid")
 check(visual.sword.get_parent() is BoneAttachment3D and visual.sword.get_parent().bone_name=="hand_r","sword uses the new right hand")
 check(visual.skeleton.find_child("HeartfirePendant",false,false)!=null,"same pendant remains on chest attachment")
 var required=["Idle","Walking_A","Walking_Backwards","Running_A","Running_Strafe_Left","Running_Strafe_Right","Jump_Start","Jump_Idle","Jump_Land","Use_Item","Hit_A","Death_A","1H_Melee_Attack_Slice_Diagonal","1H_Melee_Attack_Slice_Horizontal","1H_Melee_Attack_Chop","1H_Melee_Attack_Heavy"]
 var complete:=true
 var root_displacement:=false
 for name in required:
  complete=complete and visual.animator.has_animation(name)
  if visual.animator.has_animation(name):
   var animation: Animation=visual.animator.get_animation(name)
   for track in animation.get_track_count():
    if str(animation.track_get_path(track)).ends_with(":root"):root_displacement=true
 check(complete,"all movement/action clips present")
 check(not root_displacement,"no root displacement duplicates controller movement")
 await settle();await capture("idle")
 for index in 4:
  visual.set_motion(4.5 if index<2 else 7.4,true)
  visual.set_strafe([Vector3.ZERO,Vector3(0,0,4),Vector3(-4,0,0),Vector3(4,0,0)][index],index>0)
  visual.set_action("move","",0,0,"move",0,0,0)
  for i in 12:await process_frame
  check(visual.clip==["Walking_A","Walking_Backwards","Running_Strafe_Left","Running_Strafe_Right"][index],"directional movement clip %d" % index)
  await capture("move-%d" % index)
 visual.set_motion(0,true);visual.set_strafe(Vector3.ZERO,false)
 for index in 4:
  var spec: Dictionary=player.combat_config.heavy_attack if index==3 else player.combat_config.light_attacks[index]
  var duration: float=spec.startup+spec.active+spec.recovery
  var name: String=["1H_Melee_Attack_Slice_Diagonal","1H_Melee_Attack_Slice_Horizontal","1H_Melee_Attack_Chop","1H_Melee_Attack_Heavy"][index]
  visual.set_action("attack","heavy" if index==3 else "light",spec.startup+spec.active*.5,duration,"active",index+1,0,0,spec.startup,spec.active)
  await settle()
  check(visual.clip==name,"distinct authored attack %d" % index)
  var contact: Array=visual.animation_content[name].contact
  check(absf(visual.attack_clip_time(name)-float(contact[0]+contact[1])*.5)<.002,"attack %d uses gameplay active contact clock" % index)
  await capture("attack-%d" % index)
  var points: PackedVector3Array=visual.blade_points()
  var local_tip: Vector3=visual.to_local(points[1])
  check(local_tip.z< -1.3 and local_tip.y>.4 and local_tip.y<1.8,"attack %d sweeps the blade forward through enemy body height" % index)
  print("TRAVELER_BLADE: attack=",index," base=",player.to_local(points[0])," tip=",player.to_local(points[1]))
 visual.set_action("heal","",.5,1,"heal",0,0,0)
 await settle();check(visual.clip=="Use_Item","potion uses authored consume motion");await capture("heal")
 print("TRAVELER_RESULT: %d checks, %d failures" % [checks,failures])
 quit(1 if failures else 0)
