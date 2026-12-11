extends RefCounted
class_name VillageGeo

static var materials: Dictionary = {}
static var meshes: Dictionary = {}

static func mat(color: Color, emission: float = 0.0) -> StandardMaterial3D:
	var key := str(color)+str(emission)
	if materials.has(key):
		return materials[key]
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.88
	if emission > 0:
		result.emission_enabled = true
		result.emission = color
		result.emission_energy_multiplier = emission
	materials[key] = result
	return result

static func mesh(parent: Node3D, primitive: Mesh, at: Vector3, color: Color, size: Vector3 = Vector3.ONE, emission: float = 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = primitive
	node.material_override = mat(color,emission)
	parent.add_child(node)
	node.position = at
	node.scale = size
	return node

static func box(parent: Node3D, at: Vector3, size: Vector3, color: Color, solid: bool = false, category: String = "wall") -> Node3D:
	if not meshes.has("box"):
		meshes.box = BoxMesh.new()
	var result := mesh(parent,meshes.box,at,color,size)
	if solid:
		EnvironmentCollision.box(result,category)
	return result

static func cylinder(parent: Node3D, at: Vector3, radius: float, height: float, color: Color, top_ratio: float = 1.0, sides: int = 8) -> MeshInstance3D:
	var key := "cyl%f:%d" % [top_ratio,sides]
	if not meshes.has(key):
		var primitive := CylinderMesh.new()
		primitive.top_radius = top_ratio
		primitive.bottom_radius = 1.0
		primitive.height = 1.0
		primitive.radial_segments = sides
		meshes[key] = primitive
	return mesh(parent,meshes[key],at,color,Vector3(radius,height,radius))

static func faceted(parent: Node3D, at: Vector3, size: Vector3, color: Color, variant: int = 0) -> MeshInstance3D:
	var key := "rock%d" % variant
	if not meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rng := RandomNumberGenerator.new()
		rng.seed = 443 + variant
		var rings: Array[PackedVector3Array] = []
		for row in 5:
			var ring := PackedVector3Array()
			var angle := PI*float(row)/4.0
			for col in 9:
				var around := TAU*float(col)/8.0
				var variation := rng.randf_range(0.85,1.12) if row>0 and row<4 else 1.0
				ring.append(Vector3(sin(angle)*cos(around),cos(angle),sin(angle)*sin(around))*variation)
			ring[8] = ring[0]
			rings.append(ring)
		for row in 4:
			for col in 8:
				triangle(st,rings[row][col],rings[row+1][col],rings[row][col+1])
				triangle(st,rings[row][col+1],rings[row+1][col],rings[row+1][col+1])
		meshes[key] = st.commit()
	return mesh(parent,meshes[key],at,color,size)

static func triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color = Color.WHITE) -> void:
	var normal := (c-a).cross(b-a).normalized()
	for v in [a,b,c]:
		st.set_normal(normal)
		st.set_color(color)
		st.add_vertex(v)

static func roof(parent: Node3D, width: float, depth: float, bottom: float, peak: float, color: Color) -> void:
	var a := Vector3(-width/2,bottom,depth/2)
	var b := Vector3(width/2,bottom,depth/2)
	var c := Vector3(0,peak,depth/2)
	var d := Vector3(-width/2,bottom,-depth/2)
	var e := Vector3(width/2,bottom,-depth/2)
	var f := Vector3(0,peak,-depth/2)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for vertices in [[a,b,c],[e,d,f],[a,c,d],[c,f,d],[c,b,e],[c,e,f]]:
		triangle(st,vertices[0],vertices[2],vertices[1])
	var result := mesh(parent,st.commit(),Vector3.ZERO,color)
	EnvironmentCollision.convex(result,"roof")

static func beam(parent: Node3D, start: Vector3, end: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var result := cylinder(parent,(start+end)*0.5,radius,start.distance_to(end),color)
	result.quaternion = Quaternion(Vector3.UP,(end-start).normalized())
	return result
