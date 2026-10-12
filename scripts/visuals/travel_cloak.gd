extends RefCounted
static func build(skeleton: Skeleton3D) -> ShaderMaterial:
 var chest := skeleton.find_bone("spine_03")
 var hips := skeleton.find_bone("pelvis")
 var rest := skeleton.get_bone_global_rest(chest)
 var tool := SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 for row in 12:
  for column in 16:
   for corner: Vector2 in [Vector2(column,row),Vector2(column+1,row),Vector2(column,row+1),Vector2(column+1,row),Vector2(column+1,row+1),Vector2(column,row+1)]:
    var t := corner.y/12
    var across := corner.x/16*2-1
    var width := lerpf(.28,.38,t)
    var lower := smoothstep(.15,.9,t)
    tool.set_bones(PackedInt32Array([0,1,0,0]))
    tool.set_weights(PackedFloat32Array([1-lower,lower,0,0]))
    tool.set_uv(Vector2(corner.x/16,t))
    tool.add_vertex(rest*Vector3(across*width,.12-t*.86+absf(across)*t*.045,-.20-t*.24+cos(across*PI*3)*t*.04))
 tool.generate_normals()
 var cloak := MeshInstance3D.new()
 cloak.name = "TravelCloak"
 cloak.mesh = tool.commit()
 var skin := Skin.new()
 skin.add_bind(chest,skeleton.get_bone_global_rest(chest).affine_inverse())
 skin.add_bind(hips,skeleton.get_bone_global_rest(hips).affine_inverse())
 cloak.skin = skin
 cloak.skeleton = NodePath("..")
 var material := ShaderMaterial.new()
 material.shader = preload("res://scripts/visuals/travel_cloak.gdshader")
 cloak.material_override = material
 skeleton.add_child(cloak)
 return material
