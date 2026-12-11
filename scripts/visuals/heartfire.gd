extends RefCounted

# One authored silhouette for capital, recovered ember and traveler's pendant.
const Geo = preload("res://scripts/visuals/geo.gd")

static func flame(parent: Node3D, at: Vector3, size: float = 1.0) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.position = at
	root.scale = Vector3.ONE*size
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[PackedVector3Array] = []
	for row in [[-0.65,0.12,0.0],[-0.22,0.44,0.0],[0.28,0.32,0.07],[0.82,0.16,0.15],[1.3,0.0,0.34]]:
		var ring := PackedVector3Array()
		for i in 9:
			var angle := TAU*i/8.0
			ring.append(Vector3(cos(angle)*row[1]+row[2],row[0],sin(angle)*row[1]*0.62))
		rings.append(ring)
	for j in 4:
		for i in 8:
			Geo.triangle(st,rings[j][i],rings[j+1][i],rings[j][i+1])
			Geo.triangle(st,rings[j][i+1],rings[j+1][i],rings[j+1][i+1])
	Geo.mesh(root,st.commit(),Vector3.ZERO,Color("ffba4d"),Vector3.ONE,1.8)
	Geo.faceted(root,Vector3(0,0.12,-0.17),Vector3(0.15,0.55,0.14),Color("fff0bc"),1).material_override = Geo.mat(Color("fff0bc"),2.4)
	return root

static func waystone(parent: Node3D, at: Vector3, size: float = 1.0) -> MeshInstance3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.position = at
	root.scale = Vector3.ONE*size
	Geo.box(root,Vector3(0,0.15,0),Vector3(0.9,0.3,0.9),Color("82989a"))
	Geo.box(root,Vector3(0,0.65,0),Vector3(0.4,1,0.4),Color("657e88"))
	return Geo.faceted(root,Vector3(0,1.45,0),Vector3(0.25,0.45,0.25),Color("8adad3"))
