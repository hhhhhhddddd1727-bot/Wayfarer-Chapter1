extends RefCounted
class_name CombatTargeting

var actor: CharacterBody3D
var target: Node3D
var hidden_time := 0.0
func _init(player: CharacterBody3D) -> void:
	actor = player
func clear() -> void:
	target = null
	hidden_time = 0
func visible(enemy: Node3D) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(actor.global_position+Vector3.UP,enemy.global_position+Vector3.UP,1)
	ray.exclude = [actor.get_rid()]
	return actor.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
func candidates() -> Array[Node3D]:
	var result: Array[Node3D] = []
	var camera: Camera3D = actor.spring_arm.get_node("Camera3D")
	var size := actor.get_viewport().get_visible_rect().size
	for enemy in actor.get_tree().get_nodes_in_group("enemies"):
		if enemy.dead or actor.global_position.distance_to(enemy.global_position)>actor.combat_config.lock_range or not visible(enemy):
			continue
		var at: Vector3 = enemy.global_position+Vector3.UP
		if camera.is_position_behind(at):
			continue
		var screen := camera.unproject_position(at)
		if Rect2(Vector2.ZERO,size).grow(32).has_point(screen):
			result.append(enemy)
	return result
func toggle() -> void:
	if is_instance_valid(target):
		clear()
		return
	var best := INF
	var camera: Camera3D = actor.spring_arm.get_node("Camera3D")
	var center := actor.get_viewport().get_visible_rect().size*0.5
	for enemy in candidates():
		var score := camera.unproject_position(enemy.global_position+Vector3.UP).distance_to(center)+actor.global_position.distance_to(enemy.global_position)*3
		if score<best:
			best = score
			target = enemy
func switch_target(step: int) -> void:
	var options := candidates()
	var camera: Camera3D = actor.spring_arm.get_node("Camera3D")
	options.sort_custom(func(a: Node3D,b: Node3D): return camera.unproject_position(a.global_position).x<camera.unproject_position(b.global_position).x)
	if options.is_empty():
		clear()
	else:
		var index := options.find(target)
		target = options[posmod(index+step,options.size())]
		hidden_time = 0
func tick(delta: float) -> void:
	if not is_instance_valid(target):
		clear()
		return
	if target.dead or actor.dead or actor.global_position.distance_to(target.global_position)>actor.combat_config.lock_range:
		clear()
		return
	hidden_time = 0.0 if visible(target) else hidden_time+delta
	if hidden_time>=actor.combat_config.lock_obstruction_grace:
		clear()
