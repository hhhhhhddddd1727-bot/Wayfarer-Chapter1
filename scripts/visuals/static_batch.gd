extends RefCounted
class_name StaticVisualBatch

static func collect(root: Node, nodes: Array[MeshInstance3D]) -> void:
	for child in root.get_children():
		if child is MeshInstance3D and child.material_override is StandardMaterial3D:
			nodes.append(child)
		collect(child,nodes)

static func build(world: Node3D) -> void:
	# Keep source nodes/colliders for identity and physics; only merge static visuals.
	var sources: Array[MeshInstance3D] = []
	collect(world,sources)
	var groups: Dictionary = {}
	for source in sources:
		var material := source.material_override
		var key := material.get_instance_id()
		if not groups.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			groups[key] = {"tool":st,"material":material}
		for surface in source.mesh.get_surface_count():
			groups[key].tool.append_from(source.mesh,surface,world.global_transform.affine_inverse()*source.global_transform)
		source.visible = false
	for data in groups.values():
		var node := MeshInstance3D.new()
		node.mesh = data.tool.commit()
		node.material_override = data.material
		world.add_child(node)
