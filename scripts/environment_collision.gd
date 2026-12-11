extends RefCounted
class_name EnvironmentCollision

# Layers: world 1, player 2, enemies 4, pickups 8. Static shapes are baked
# into world dimensions so scaled/rotated asset roots don't scale physics bodies.
const WORLD := 1
const PLAYER := 2
const ENEMY := 4
const ACTORS := PLAYER | ENEMY

static func attach(source: MeshInstance3D, category: String, shape: Shape3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	source.add_child(body)
	body.top_level = true
	body.global_transform = Transform3D(source.global_basis.orthonormalized(),source.global_position)
	body.collision_layer = WORLD
	body.collision_mask = ACTORS
	body.add_to_group("environment_solids")
	body.add_to_group("solid_"+category)
	body.set_meta("category",category)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	return body

static func box(source: MeshInstance3D, category: String) -> StaticBody3D:
	var shape := BoxShape3D.new()
	shape.size = (source.mesh as BoxMesh).size * source.global_basis.get_scale().abs()
	return attach(source,category,shape)

static func cylinder(source: MeshInstance3D, category: String) -> StaticBody3D:
	var primitive := source.mesh as CylinderMesh
	var size := source.global_basis.get_scale().abs()
	var shape := CylinderShape3D.new()
	shape.radius = maxf(primitive.top_radius,primitive.bottom_radius)*maxf(size.x,size.z)
	shape.height = primitive.height*size.y
	return attach(source,category,shape)

static func convex(source: MeshInstance3D, category: String) -> StaticBody3D:
	var shape := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	var inverse := source.global_basis.orthonormalized().inverse()
	var transform := inverse*source.global_basis
	for vertex in source.mesh.get_faces():
		points.append(transform*vertex)
	shape.points = points
	return attach(source,category,shape)
