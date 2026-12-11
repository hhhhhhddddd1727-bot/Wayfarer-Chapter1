extends Node3D
# Original steel blade, retaining the established local blade-contact anchors.
func _ready() -> void:
 var tool := SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rows: Array[PackedVector3Array] = []
 for row in [Vector3(.22,.045,.013),Vector3(1.02,.035,.012),Vector3(1.168,0,0)]:
  rows.append(PackedVector3Array([Vector3(-row.y,row.x,0),Vector3(0,row.x,row.z),Vector3(row.y,row.x,0),Vector3(0,row.x,-row.z)]))
 for step in 2:
  for side in 4:
   var next := (side+1)%4
   var triangle: Array[Vector3] = [rows[step][side],rows[step][next],rows[step+1][side]]
   if step==0:triangle.append_array([rows[step][next],rows[step+1][next],rows[step+1][side]])
   for point in triangle:tool.add_vertex(point)
 tool.generate_normals()
 var blade := MeshInstance3D.new()
 blade.name = "Blade"
 blade.mesh = tool.commit()
 blade.material_override = metal(Color("bbc6c9"),.32)
 add_child(blade)
 var guard := MeshInstance3D.new()
 var shape := BoxMesh.new()
 shape.size = Vector3(.27,.035,.055)
 guard.mesh = shape
 guard.position.y = .2
 guard.material_override = metal(Color("b39a62"),.5)
 add_child(guard)
 var grip := MeshInstance3D.new()
 var handle := CylinderMesh.new()
 handle.top_radius = .023;handle.bottom_radius = .026;handle.height = .19
 handle.radial_segments = 12
 grip.mesh = handle
 grip.position.y = .085
 var leather := StandardMaterial3D.new()
 leather.albedo_color = Color("594838");leather.roughness = .9
 grip.material_override = leather
 add_child(grip)
 var pommel := MeshInstance3D.new()
 var end := SphereMesh.new()
 end.radius = .028;end.height = .045;end.radial_segments = 12;end.rings = 6
 pommel.mesh = end;pommel.position.y = -.022
 pommel.material_override = metal(Color("b39a62"),.5)
 add_child(pommel)
func metal(color: Color,roughness: float) -> StandardMaterial3D:
 var result := StandardMaterial3D.new()
 result.albedo_color = color;result.metallic = .72;result.roughness = roughness
 return result
