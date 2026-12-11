extends RefCounted

# Private, bounded facial adaptations on the licensed baked head geometry.
# Imported meshes, UVs, source materials and outfit skeletons stay unchanged.
static func build(head: MeshInstance3D) -> void:
 var source := head.mesh as ArrayMesh
 var output := ArrayMesh.new()
 var definition: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/farewell_acting.json"))
 var eye_surface: int = definition.face_surfaces.eyes
 var brow_surface: int = definition.face_surfaces.brows
 output.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
 for name in ["blink","worry","soften"]:output.add_blend_shape(name)
 var eye_centers: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]
 for surface in source.get_surface_count():
  if surface!=eye_surface:continue
  var points: PackedVector3Array = source.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
  var counts := [0,0]
  for point in points:
   var side := 0 if point.x<0 else 1
   eye_centers[side]+=point
   counts[side]+=1
  for side in 2:eye_centers[side]/=maxi(1,counts[side])
 var materials: Array[Material] = []
 for surface in source.get_surface_count():
  materials.append(head.get_active_material(surface))
  var base: Array = source.surface_get_arrays(surface)
  var points: PackedVector3Array = base[Mesh.ARRAY_VERTEX]
  var shapes: Array[Array] = []
  for shape in 3:
   var arrays: Array = []
   arrays.resize(Mesh.ARRAY_MAX)
   var targets := PackedVector3Array()
   for point in points:
    var eye := eye_centers[0 if point.x<0 else 1]
    var delta := Vector3.ZERO
    var inner := 1-smoothstep(.018,.065,absf(point.x))
    if shape==0:
     if surface==eye_surface:delta.y=(eye.y-point.y)*.94
     elif point.z>eye.z-.015 and surface!=brow_surface:
      var mask := exp(-pow((point.x-eye.x)/.018,2)-pow((point.y-eye.y-.008)/.019,2))
      delta.y = (-.014 if point.y>eye.y else .003)*mask
     elif surface==brow_surface and point.y<eye.y+.016:
      delta.y=(eye.y-point.y)*.75
    elif surface==brow_surface and point.y>eye.y+.017:
     delta.y = (.011*inner-.003*(1-inner)) if shape==1 else (-.002*inner+.002*(1-inner))
    elif surface!=eye_surface and point.z>.075:
     var mouth := exp(-pow((absf(point.x)-.030)/.014,2)-pow((point.y-.052)/.014,2))
     delta.y = (-.0035 if shape==1 else .002)*mouth
    targets.append(point+delta)
   arrays[Mesh.ARRAY_VERTEX] = targets
   if base[Mesh.ARRAY_NORMAL]!=null:
    arrays[Mesh.ARRAY_NORMAL] = base[Mesh.ARRAY_NORMAL].duplicate()
   if base[Mesh.ARRAY_TANGENT]!=null:
    arrays[Mesh.ARRAY_TANGENT] = base[Mesh.ARRAY_TANGENT].duplicate()
   shapes.append(arrays)
  output.add_surface_from_arrays(source.surface_get_primitive_type(surface),base,shapes)
  output.surface_set_material(surface,source.surface_get_material(surface))
 head.mesh = output
 for surface in materials.size():head.set_surface_override_material(surface,materials[surface])

static func apply(head: MeshInstance3D,blink: float,worry: float,soften: float) -> void:
 head.set_blend_shape_value(0,clampf(blink,0,1))
 head.set_blend_shape_value(1,clampf(worry,0,1))
 head.set_blend_shape_value(2,clampf(soften,0,1))
