extends RefCounted
# Shared two-bone solve for authored prop/weapon contacts on the humanoid rig.
static func turn(skeleton: Skeleton3D,index: int,from: Vector3,to: Vector3,weight: float = 1.0) -> void:
 if from.length_squared()<.000001 or to.length_squared()<.000001:return
 var delta:=Quaternion(from.normalized(),to.normalized())
 var rotation:=skeleton.get_bone_global_pose(index).basis.get_rotation_quaternion()
 var parent:=skeleton.get_bone_parent(index)
 var parent_rotation:=skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion()
 skeleton.set_bone_pose_rotation(index,skeleton.get_bone_pose_rotation(index).slerp(parent_rotation.inverse()*delta*rotation,weight))
 skeleton.force_update_all_bone_transforms()
static func reach(skeleton: Skeleton3D,upper: int,lower: int,wrist: int,target: Vector3,weight: float = 1.0) -> void:
 skeleton.force_update_all_bone_transforms()
 var shoulder:=skeleton.get_bone_global_pose(upper).origin
 var elbow:=skeleton.get_bone_global_pose(lower).origin
 var hand:=skeleton.get_bone_global_pose(wrist).origin
 var a:=shoulder.distance_to(elbow)
 var b:=elbow.distance_to(hand)
 var distance:=clampf(shoulder.distance_to(target),absf(a-b)+.002,(a+b)*.995)
 var direction:=(target-shoulder).normalized()
 var pole:=(Vector3.DOWN-direction*Vector3.DOWN.dot(direction)).normalized()
 var along:=(a*a-b*b+distance*distance)/(2*distance)
 var height:=sqrt(maxf(0,a*a-along*along))
 var desired_elbow:=shoulder+direction*along+pole*height
 turn(skeleton,upper,elbow-shoulder,desired_elbow-shoulder,weight)
 elbow=skeleton.get_bone_global_pose(lower).origin
 hand=skeleton.get_bone_global_pose(wrist).origin
 var reachable:=shoulder+direction*distance
 turn(skeleton,lower,hand-elbow,reachable-elbow,weight)
