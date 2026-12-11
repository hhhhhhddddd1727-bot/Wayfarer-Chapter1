extends SceneTree
var game: Node3D
var p: CharacterBody3D
var checks := 0
var failures := 0
var native := false
var suffix := ""
func _initialize(): call_deferred("run")
func check(ok: bool,label: String):
 checks+=1
 if not ok:
  failures+=1
  push_error(label)
func frames(count: int):
 for i in count:
  await physics_frame
  await process_frame
func capture(label: String):
 if not native: return
 await create_timer(0,true).timeout
 RenderingServer.force_draw(false)
 root.get_texture().get_image().save_png("res://test-artifacts/revision-"+label+suffix+".png")
func run():
 native = DisplayServer.get_name()!="headless"
 suffix = "-compatibility" if RenderingServer.get_current_rendering_method()=="gl_compatibility" else ""
 game=load("res://scenes/game.tscn").instantiate()
 root.add_child(game)
 current_scene=game
 p=game.player
 game.save_store.path="user://test_runs/revision_%d/journey.json" % Time.get_ticks_usec()
 if native: root.grab_focus()
 await frames(35)
 game.set_paused(false)
 for foe in get_nodes_in_group("enemies"): foe.set_physics_process(false)
 var world: Node3D=game.get_node("Courtyard")
 check(p.visual.skeleton.get_bone_count()==65,"imported articulated skeleton")
 check(p.visual.animator.has_animation("Walking_Backwards") and p.visual.animator.has_animation("Running_Strafe_Left") and p.visual.animator.has_animation("1H_Melee_Attack_Heavy") and p.visual.animator.has_animation("Use_Item"),"authored movement/combat/action library loaded")
 check(p.visual.sword!=null and p.visual.sword.visible,"attached melee weapon visible")
 check(p.visual.clip=="Idle","authored idle selected")
 var bone: int=p.visual.bone_index("lowerleg.l")
 var before: Quaternion=p.visual.skeleton.get_bone_pose_rotation(bone)
 Input.action_press("move_forward")
 await frames(20)
 check(p.visual.clip=="Walking_A","walking selects authored clip")
 check(not before.is_equal_approx(p.visual.skeleton.get_bone_pose_rotation(bone)),"walking changes actual bone pose")
 await capture("walk")
 Input.action_press("sprint")
 await frames(20)
 check(p.visual.clip=="Running_A","running selects authored clip")
 await capture("run")
 Input.action_release("sprint")
 Input.action_press("jump")
 await frames(5)
 check(p.visual.clip=="Jump_Start","jump start clip")
 await capture("jump")
 Input.action_release("jump")
 for i in 50:
  if p.visual.clip=="Jump_Idle" and not p.is_on_floor(): break
  await frames(1)
 check(p.visual.clip=="Jump_Idle","authored airborne pose")
 Input.action_release("move_forward")
 await frames(70)
 check(p.visual.clip=="Idle" and p.is_on_floor(),"lands and returns to idle")
 p.actions.request("light")
 await frames(12)
 check(p.visual.clip.begins_with("1H_Melee_Attack"),"combat selects authored melee")
 await capture("attack")
 await frames(60)
 Input.action_press("move_right")
 p.actions.request("dodge")
 Input.action_release("move_right")
 await frames(13)
 check(absf(p.visual.rig.rotation.z)>0.3,"side roll maintains complete visual orientation")
 await capture("roll")
 await frames(60)
 check(p.visual.rig.basis.is_equal_approx(Basis.IDENTITY),"roll settles without flipped pose")
 # Probe all four boundary sides at high and low height, including corners.
 var exclude: Array[RID]=[]
 for body in get_nodes_in_group("environment_solids")+get_nodes_in_group("solid_terrain"):
  if not body.is_in_group("solid_boundary"): exclude.append(body.get_rid())
 for side in 4:
  for index in 11:
   for height in [1.0,5.0]:
    var along: float=lerpf(-58,58,float(index)/10)
    var a: Vector3
    var b: Vector3
    if side<2:
     var sign_side: float=-1 if side==0 else 1
     a=world.point(sign_side*48,along,height)
     b=Vector3(sign_side*86,a.y,along)
    else:
     var edge: float=world.NORTH_EDGE if side==2 else 64
     var sign_side: float=-1 if side==2 else 1
     a=world.point(along,edge-sign_side*14,height)
     b=Vector3(along,a.y,edge+sign_side*16)
    var query:=PhysicsRayQueryParameters3D.create(a,b,1)
    query.exclude=exclude
    var hit: Dictionary=world.get_world_3d().direct_space_state.intersect_ray(query)
    check(not hit.is_empty() and hit.collider.is_in_group("solid_boundary"),"continuous visible perimeter side %d sample %d height %f" % [side,index,height])
 # Physically drive sprint, jumping and rolls into each production perimeter.
 # Isolate the new wall so older overlapping cliffs cannot mask a gap.
 var disabled: Array[StaticBody3D]=[]
 for body in get_nodes_in_group("environment_solids"):
  if not body.is_in_group("solid_boundary"):
   disabled.append(body)
   body.collision_layer=0
 for side in 4:
  for mode in ["sprint","jump","dodge"]:
   p.actions.reset()
   p.stamina=100
   var direction: Vector3=[Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK][side]
   var origin: Vector3=[world.point(-48,0,0.04),world.point(48,0,0.04),world.point(0,world.NORTH_EDGE+16,0.04),world.point(0,48,0.04)][side]
   p.position=origin
   p.velocity=Vector3.ZERO
   p.camera_pivot.rotation.y=atan2(-direction.x,-direction.z)
   p.snap_camera_to_player()
   await frames(10)
   Input.action_press("move_forward")
   Input.action_press("sprint")
   var touched := false
   for i in 180:
    if mode=="jump" and i%55==0: Input.action_press("jump")
    if mode=="jump" and i%55==2: Input.action_release("jump")
    if mode=="dodge" and i%34==0: p.actions.request("dodge")
    await frames(1)
    for contact in p.get_slide_collision_count():
     var collider: Object=p.get_slide_collision(contact).get_collider()
     if collider.is_in_group("solid_boundary"): touched=true
   Input.action_release("move_forward")
   Input.action_release("sprint")
   Input.action_release("jump")
   check(touched,"actual %s hits boundary side %d" % [mode,side])
   check(absf(p.position.x)<64 and p.position.z>world.NORTH_EDGE and p.position.z<64,"%s stays inside supported terrain side %d" % [mode,side])
 for body in disabled: body.collision_layer=1
 p.actions.reset()
 p.position=world.point(0,14,0.04)
 p.velocity=Vector3.ZERO
 await frames(15)
 var snapshot: Dictionary=game.snapshot()
 var obsolete: Vector3=world.point(-63,0,0.04)
 snapshot.position=[obsolete.x,obsolete.y,obsolete.z]
 var relocated: Dictionary=game.relocate_boundary_save(snapshot)
 check(relocated.position!=snapshot.position,"old cliff-edge save relocates safely")
 check(relocated.quests==snapshot.quests and relocated.inventory==snapshot.inventory and relocated.chapter==snapshot.chapter,"edge relocation preserves progression")
 check(game.safe_position(AdventureSessionState.to_vector(relocated.position)),"migration standing point valid")
 check(game.save_store.write(snapshot) and game.load_game(),"obsolete edge save loads through real disk path")
 check(p.position.distance_to(world.point(0,14,0.05))<0.1,"loaded edge save lands in village")
 game.quest_log.active_index=game.quest_log.definitions.size()
 game.refresh_quests()
 check(not game.objective_label.get_parent().get_parent().visible,"completed chapter hides permanent tracker")
 p.position=world.point(0,14,0.04)
 p.velocity=Vector3.ZERO
 p.camera_pivot.rotation=Vector3(-0.25,0,0)
 p.snap_camera_to_player()
 await frames(20)
 await capture("village")
 if native:
  var camera:=Camera3D.new()
  game.add_child(camera)
  camera.position=Vector3(-34,25,40)
  camera.look_at(Vector3(0,3,-10))
  camera.current=true
  await frames(15)
  await capture("world")
  camera.position=p.position+Vector3(2.6,1.5,-3.5)
  camera.look_at(p.position+Vector3.UP*1.1)
  await frames(15)
  await capture("character")
  var times: Array[float]=[]
  for i in 120:
   var start:=Time.get_ticks_usec()
   await process_frame
   times.append(float(Time.get_ticks_usec()-start)/1000)
  times.sort()
  print("REVISION_NATIVE_RENDER: ",root.size," ",RenderingServer.get_current_rendering_method()," median_ms=",times[60]," p95_ms=",times[114]," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
 print("REVISION_PRESENTATION_RESULT: %d checks, %d failures" % [checks,failures])
 quit(1 if failures else 0)
