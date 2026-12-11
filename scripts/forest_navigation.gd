extends Node3D
class_name ForestNavigation

var graph := AStar3D.new()
var ready_to_route := false
var world: Node3D
var rebuild_timer: Timer

func _ready() -> void:
	add_to_group("forest_navigation")
	rebuild_timer = Timer.new()
	rebuild_timer.one_shot = true
	rebuild_timer.wait_time = 0.05
	add_child(rebuild_timer)
	rebuild_timer.timeout.connect(build)
	rebuild_timer.start()

func schedule_rebuild() -> void:
	ready_to_route = false
	rebuild_timer.start()

func build() -> void:
	graph.clear()
	var ids := {}
	var shape := CapsuleShape3D.new()
	shape.radius = 0.48
	shape.height = 1.9
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	# Ignore only the sculpted supporting ground. Raised ramps, rails, branches
	# and rock ceilings still need full standing clearance, not an ankle ray.
	for floor_body in get_tree().get_nodes_in_group("navigation_floor"): query.exclude.append(floor_body.get_rid())
	var space := get_world_3d().direct_space_state
	for z in range(-174,-23,2):
		for x in range(-52,53,2):
			var point: Vector3 = world.point(x,z,0.7)
			query.transform = Transform3D(Basis.IDENTITY,point+Vector3.UP*0.3)
			if not space.intersect_shape(query,1).is_empty(): continue
			var id := graph.get_available_point_id()
			graph.add_point(id,point)
			ids[Vector2i(x,z)] = id
	for cell: Vector2i in ids:
		for step in [Vector2i(2,0),Vector2i(0,2),Vector2i(2,2),Vector2i(-2,2)]:
			if not ids.has(cell+step): continue
			var a := graph.get_point_position(ids[cell])
			var b := graph.get_point_position(ids[cell+step])
			if absf(a.y-b.y)>1.1: continue
			query.transform = Transform3D(Basis.IDENTITY,a+Vector3.UP*0.3)
			query.motion = b-a
			var sweep := space.cast_motion(query)
			if sweep[0]>=0.999: graph.connect_points(ids[cell],ids[cell+step])
	ready_to_route = true

func route(from: Vector3, to: Vector3) -> PackedVector3Array:
	if not ready_to_route or graph.get_point_count()==0: return PackedVector3Array()
	return graph.get_point_path(graph.get_closest_point(from),graph.get_closest_point(to))
