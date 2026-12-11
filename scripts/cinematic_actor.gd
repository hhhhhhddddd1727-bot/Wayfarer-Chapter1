extends Node3D

const Geo = preload("res://scripts/visuals/geo.gd")
var role := "citizen"
var model: Node3D
var animator: AnimationPlayer
var skeleton: Skeleton3D
var attachments: Dictionary = {}
var current_clip := ""
var pendant: Node3D
var gown: MeshInstance3D
var expressive_head: MeshInstance3D

func _ready() -> void:
 model = preload("res://scripts/visuals/human_rig.gd").build(role)
 add_child(model)
 model.scale = Vector3.ONE*1.2
 model.rotation.y = PI
 animator = model.find_child("AnimationPlayer",true,false)
 skeleton = model.find_child("Skeleton3D",true,false)
 if role in ["queen","child"]:
  for node in model.find_children("*","MeshInstance3D",true,false):
   if node.name in ["Female_Head","Male_Head"]:
    expressive_head = node
    preload("res://scripts/cinematic/facial_expression.gd").build(expressive_head)
 if role in ["queen","king"]:
  var head := mount("head")
  var crown := Node3D.new()
  head.add_child(crown)
  crown.position = Vector3(0,.17,-.02)
  var band := TorusMesh.new()
  band.inner_radius = .108
  band.outer_radius = .127
  var ring := MeshInstance3D.new()
  ring.mesh = band
  ring.material_override = Geo.mat(Color("e9bd68"),.2)
  crown.add_child(ring)
  for i in 7:
   var angle := TAU*i/7
   Geo.cylinder(crown,Vector3(cos(angle)*0.115,0.04,sin(angle)*0.115),0.013,0.08,Color("f5d696"),0,4)
   Geo.faceted(crown,Vector3(cos(angle)*0.12,0.025,sin(angle)*0.12),Vector3(0.012,0.025,0.012),Color("74ccc5"))
 if role=="queen": build_gown()
 if role=="queen":
  for mesh in model.find_children("*","MeshInstance3D",true,false):
   if str(mesh.name).contains("Legs") or str(mesh.name).contains("Feet"): mesh.hide()
 if role=="scholar":
  var hand := mount("handslot.l")
  Geo.box(hand,Vector3.ZERO,Vector3(0.3,0.06,0.4),Color("352c51"))
  Geo.box(hand,Vector3(0,0.04,0),Vector3(0.26,0.025,0.36),Color("ecdcab"))
 if role=="child": scale = Vector3.ONE*0.6
 if role in ["queen","child"]:
  pendant = preload("res://scripts/visuals/heartfire.gd").flame(mount("handslot.l" if role=="queen" else "chest"),Vector3(0,.02,.0) if role=="queen" else Vector3(0,.13,.15),.058 if role=="queen" else .11)
  pendant.hide()
 pose("Idle",0)

func mount(bone: String) -> BoneAttachment3D:
 if attachments.has(bone): return attachments[bone]
 var attachment := BoneAttachment3D.new()
 attachment.bone_name = preload("res://scripts/visuals/human_rig.gd").bone(bone)
 skeleton.add_child(attachment)
 attachments[bone] = attachment
 return attachment

func pose(clip: String,time: float,gesture: float = 0.0) -> void:
 if expressive_head:preload("res://scripts/cinematic/facial_expression.gd").apply(expressive_head,0,0,0)
 if current_clip!=clip:
  animator.play(clip)
  current_clip = clip
 var animation := animator.get_animation(clip)
 skeleton.reset_bone_poses()
 animator.seek(fmod(time,animation.length) if animation.loop_mode else minf(time,animation.length-0.001),true)
 animator.advance(0)
 if clip=="Kneel":
  # Keep the lower-body crouch but face the child upright. The stock work/crouch
  # clips look at the floor; using their spine pitch hides the farewell entirely.
  for name in ["pelvis","spine_01","spine_02","spine_03","neck_01","Head"]:
   var index := skeleton.find_bone(name)
   skeleton.set_bone_pose_rotation(index,skeleton.get_bone_rest(index).basis.get_rotation_quaternion())
  var hips := bone_index("hips")
  var kneeling := skeleton.get_bone_pose_position(hips)
  # This library's crouch translates the pelvis back as well as down. Keep its
  # height while leaving the scene's authored approach in control horizontally.
  kneeling.y = skeleton.get_bone_rest(hips).origin.y
  skeleton.set_bone_pose_position(hips,kneeling)
 if gesture!=0:
  var head := bone_index("head")
  skeleton.set_bone_pose_rotation(head,skeleton.get_bone_pose_rotation(head)*Quaternion(Vector3.RIGHT,gesture*0.22))
 if gown:
  gown.position = to_local(bone_world("hips"))
  gown.scale.y = maxf(.1,gown.position.y-.045)
  gown.rotation.y = model.rotation.y

func build_gown() -> void:
 # Authored pleated cloth surface with a shaped waist and pooling hem.
 var tool := SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 for row in 12:
  for column in 48:
   var points: Array[Vector3] = []
   for corner: Vector2 in [Vector2(column,row),Vector2(column+1,row),Vector2(column,row+1),Vector2(column+1,row+1)]:
    var angle := TAU*corner.x/48
    var t := corner.y/12
    var width := lerpf(.26,.48,pow(t,.7))+(sin(angle*12)*.024)*t
    points.append(Vector3(cos(angle)*width,-t,sin(angle)*width*.85))
   for index in [0,2,1,1,2,3]: tool.add_vertex(points[index])
 tool.generate_normals()
 gown = MeshInstance3D.new()
 gown.mesh = tool.commit()
 var material := StandardMaterial3D.new()
 material.albedo_color = Color("e3decb")
 material.roughness = .94
 material.cull_mode = BaseMaterial3D.CULL_DISABLED
 gown.material_override = material
 add_child(gown)

func embrace(other: Node3D,progress: float) -> void:
 # Anatomical two-bone reach: bend the elbows and place both wrists around
 # the child's shoulders. Root motion is still owned by scene choreography.
 # The chest bone lies behind the skinned torso; use its authored front
 # offset (also used by the pendant), rather than reaching through the body.
 var chest: Vector3 = other.bone_world("chest",Vector3(0,.19,.15))
 reach("l",chest+Vector3(0,0,-.16),progress)
 reach("r",chest+Vector3(0,0,.16),progress)
 face(other,progress*.8)

func face(other: Node3D,weight: float) -> void:
 face_target(other.bone_world("head",Vector3(0,.1,0)),weight)

func face_target(world_target: Vector3,weight: float) -> void:
 skeleton.force_update_all_bone_transforms()
 var index := bone_index("head")
 var head := skeleton.get_bone_global_pose(index)
 var target := skeleton.to_local(world_target)
 turn_bone(index,head.basis.z,target-head.origin,weight)

func expression(blink: float,worry: float,soften: float) -> void:
 if expressive_head:preload("res://scripts/cinematic/facial_expression.gd").apply(expressive_head,blink,worry,soften)

func lean_toward(other: Node3D,amount: float) -> void:
 var toward := other.global_position-global_position
 toward.y = 0
 var index := skeleton.find_bone("spine_02")
 var desired: Vector3 = skeleton.global_basis.inverse()*(Vector3.UP+toward.normalized()*amount)
 turn_bone(index,skeleton.get_bone_global_pose(index).basis.y,desired,1)

func soften_hands(weight: float) -> void:
 for side in ["l","r"]:
  for finger in ["index","middle","ring","pinky"]:
   for joint in ["01","02","03"]:
    var index := skeleton.find_bone(finger+"_"+joint+"_"+side)
    if index>=0:
     skeleton.set_bone_pose_rotation(index,skeleton.get_bone_pose_rotation(index)*Quaternion(Vector3.FORWARD,.20*weight))

func bone_world(bone: String,offset: Vector3 = Vector3.ZERO) -> Vector3:
 skeleton.force_update_all_bone_transforms()
 return skeleton.to_global(skeleton.get_bone_global_pose(bone_index(bone))*offset)

func turn_bone(index: int,from: Vector3,to: Vector3,weight: float) -> void:
 if from.length_squared()<.000001 or to.length_squared()<.000001: return
 var delta := Quaternion(from.normalized(),to.normalized())
 var global_rotation := skeleton.get_bone_global_pose(index).basis.get_rotation_quaternion()
 var parent := skeleton.get_bone_parent(index)
 var parent_rotation := skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion()
 # Godot bone poses are local transforms relative to the parent, not deltas
 # relative to the rest rotation. Removing rest twice turns the arm backward.
 var local_rotation := parent_rotation.inverse()*delta*global_rotation
 skeleton.set_bone_pose_rotation(index,skeleton.get_bone_pose_rotation(index).slerp(local_rotation,weight))
 skeleton.force_update_all_bone_transforms()

func reach(side: String,world_target: Vector3,weight: float) -> void:
 var upper := bone_index("upperarm."+side)
 var lower := bone_index("lowerarm."+side)
 var wrist := bone_index("wrist."+side)
 skeleton.force_update_all_bone_transforms()
 var shoulder := skeleton.get_bone_global_pose(upper).origin
 var elbow := skeleton.get_bone_global_pose(lower).origin
 var hand := skeleton.get_bone_global_pose(wrist).origin
 var target := skeleton.to_local(world_target)
 var a := shoulder.distance_to(elbow)
 var b := elbow.distance_to(hand)
 var distance := clampf(shoulder.distance_to(target),absf(a-b)+.002,(a+b)*.995)
 var direction := (target-shoulder).normalized()
 var bend := (Vector3.DOWN-direction*Vector3.DOWN.dot(direction)).normalized()
 var along := (a*a-b*b+distance*distance)/(2*distance)
 var height := sqrt(maxf(0,a*a-along*along))
 var desired_elbow := shoulder+direction*along+bend*height
 var reachable := shoulder+direction*distance
 turn_bone(upper,elbow-shoulder,desired_elbow-shoulder,weight)
 elbow = skeleton.get_bone_global_pose(lower).origin
 hand = skeleton.get_bone_global_pose(wrist).origin
 turn_bone(lower,hand-elbow,reachable-elbow,weight)
 hand = skeleton.get_bone_global_pose(wrist).origin
 var finger := skeleton.find_bone("middle_01_"+side)
 var fingers := skeleton.get_bone_global_pose(finger).origin-hand
 # Lay fingers down the upper arm, rather than leaving the source work pose's
 # palm upright across the child's face after relocating the wrist.
 turn_bone(wrist,fingers,skeleton.global_basis.inverse()*Vector3.DOWN,weight)

func bone_index(alias: String) -> int:
 return skeleton.find_bone(preload("res://scripts/visuals/human_rig.gd").bone(alias))
