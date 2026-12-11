extends SceneTree
# Bake the existing licensed directional locomotion into the new humanoid's
# bone axes. Physics/root displacement remain outside the animation library.
const MAP = {"pelvis":"hips","spine_01":"spine","spine_03":"chest","Head":"head","upperarm_l":"upperarm.l","lowerarm_l":"lowerarm.l","hand_l":"wrist.l","upperarm_r":"upperarm.r","lowerarm_r":"lowerarm.r","hand_r":"wrist.r","thigh_l":"upperleg.l","calf_l":"lowerleg.l","foot_l":"foot.l","ball_l":"toes.l","thigh_r":"upperleg.r","calf_r":"lowerleg.r","foot_r":"foot.r","ball_r":"toes.r"}
const SEGMENTS = {"upperarm_l":"lowerarm_l","lowerarm_l":"hand_l","upperarm_r":"lowerarm_r","lowerarm_r":"hand_r","thigh_l":"calf_l","calf_l":"foot_l","foot_l":"ball_l","thigh_r":"calf_r","calf_r":"foot_r","foot_r":"ball_r"}
func _initialize():call_deferred("run")
func run():
 var source = load("res://assets/kaykit/Rogue.glb").instantiate()
 var target = load("res://assets/humans/outfits/Male_Ranger.gltf").instantiate()
 root.add_child(source);root.add_child(target)
 var skeleton: Skeleton3D=source.find_child("Skeleton3D",true,false)
 var destination: Skeleton3D=target.find_child("Skeleton3D",true,false)
 var player: AnimationPlayer=source.find_child("AnimationPlayer",true,false)
 player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var private_library=player.get_animation_library("").duplicate(true)
 player.remove_animation_library("");player.add_animation_library("",private_library)
 for name in private_library.get_animation_list():
  var animation: Animation=private_library.get_animation(name)
  for track in range(animation.get_track_count()-1,-1,-1):
   if str(animation.track_get_path(track)).ends_with(":root"):animation.remove_track(track)
 var human=load("res://assets/humans/Animations.glb").instantiate()
 root.add_child(human)
 var human_skeleton: Skeleton3D=human.find_child("Skeleton3D",true,false)
 var human_player: AnimationPlayer=human.find_child("AnimationPlayer",true,false)
 human_player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var result:=AnimationLibrary.new()
 for name in ["Walking_Backwards","Running_Strafe_Left","Running_Strafe_Right"]:
  var selected: AnimationPlayer=player if name=="Walking_Backwards" else human_player
  var selected_skeleton: Skeleton3D=skeleton if name=="Walking_Backwards" else human_skeleton
  var mapping: Dictionary=MAP.duplicate() if name=="Walking_Backwards" else {}
  if name!="Walking_Backwards":
   for bone in destination.get_bone_count():
    var label=destination.get_bone_name(bone)
    if label!="root":mapping[label]=label
  var heading: float=0 if name=="Walking_Backwards" else PI*.5 if name=="Running_Strafe_Left" else -PI*.5
  var selected_name: String=name if name=="Walking_Backwards" else "Jog_Fwd"
  var original: Animation=selected.get_animation(selected_name)
  var clip:=Animation.new()
  clip.length=original.length
  clip.loop_mode=Animation.LOOP_LINEAR
  var tracks: Dictionary={}
  for bone in destination.get_bone_count():
   var label=destination.get_bone_name(bone)
   if mapping.has(label):
    tracks[bone]=clip.add_track(Animation.TYPE_ROTATION_3D)
    clip.track_set_path(tracks[bone],NodePath("Armature/Skeleton3D:"+label))
  selected.play(selected_name)
  var steps:=ceili(original.length*60)
  for step in steps+1:
   var time:=minf(original.length,float(step)/60)
   selected_skeleton.reset_bone_poses()
   selected.seek(minf(time,original.length-.00001),true);selected.advance(0)
   selected_skeleton.force_update_all_bone_transforms()
   var rotations: Dictionary={}
   for bone in range(destination.get_bone_count()-1,-1,-1):
    # glTF joints can arrive in child-first order; solve parents recursively.
    rotation_for(bone,destination,selected_skeleton,rotations,mapping,heading)
   for bone in tracks:
    var parent:=destination.get_bone_parent(bone)
    var local: Quaternion=rotations[bone] if parent<0 else rotations[parent].inverse()*rotations[bone]
    clip.rotation_track_insert_key(tracks[bone],time,local.normalized())
  result.add_animation(name,clip)
 var error:=ResourceSaver.save(result,"res://assets/humans/DirectionalLocomotion.tres")
 print("RETARGET_RESULT: clips=",result.get_animation_list().size()," error=",error)
 source.queue_free();target.queue_free();human.queue_free()
 quit(0 if error==OK else 1)
func rotation_for(index: int,destination: Skeleton3D,source: Skeleton3D,cache: Dictionary,mapping: Dictionary,heading: float) -> Quaternion:
 if cache.has(index):return cache[index]
 var parent:=destination.get_bone_parent(index)
 var parent_rotation:=Quaternion.IDENTITY if parent<0 else rotation_for(parent,destination,source,cache,mapping,heading)
 var label:=destination.get_bone_name(index)
 var desired: Quaternion
 if mapping.has(label):
  var original:=source.find_bone(mapping[label])
  var delta:=source.get_bone_global_pose(original).basis.get_rotation_quaternion()*source.get_bone_global_rest(original).basis.get_rotation_quaternion().inverse()
  desired=delta*destination.get_bone_global_rest(index).basis.get_rotation_quaternion()
  if SEGMENTS.has(label):
   var child:=destination.find_bone(SEGMENTS[label])
   var source_child:=source.find_bone(mapping[SEGMENTS[label]])
   var rest_direction: Vector3=(destination.get_bone_global_rest(child).origin-destination.get_bone_global_rest(index).origin).normalized()
   var posed_direction: Vector3=(source.get_bone_global_pose(source_child).origin-source.get_bone_global_pose(original).origin).normalized()
   if label.begins_with("thigh") or label.begins_with("calf") or label.begins_with("foot"):
    posed_direction=Basis(Vector3.UP,heading)*posed_direction
   desired=Quaternion(rest_direction,posed_direction)*destination.get_bone_global_rest(index).basis.get_rotation_quaternion()
  elif label in ["hand_l","hand_r"] and source.find_bone("handslot.r")>=0:
   var socket:=source.find_bone("handslot.l" if label=="hand_l" else "handslot.r")
   var axes:=source.get_bone_global_pose(socket).basis.orthonormalized()
   var forward:=axes.y
   var fingers:=axes.z
   var side:=fingers.cross(forward).normalized()
   desired=Basis(side,forward.cross(side).normalized(),forward).get_rotation_quaternion()
 else:desired=parent_rotation*destination.get_bone_rest(index).basis.get_rotation_quaternion()
 if label=="pelvis" and heading!=0:desired=Quaternion(Vector3.UP,heading*.4)*desired
 cache[index]=desired.normalized()
 return cache[index]
