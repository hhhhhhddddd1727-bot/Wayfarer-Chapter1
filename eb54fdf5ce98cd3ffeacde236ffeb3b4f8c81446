extends RefCounted

const MASONRY = preload("res://scripts/cinematic/masonry.gdshader")

static func dress(root: Node3D) -> int:
 # This palette is local to the cinematic; never alter imported rig materials
 # or VillageGeo's shared cache. Apply only after architectural batching.
 var palette: Dictionary = {}
 var count := 0
 for node in root.find_children("*","MeshInstance3D",true,false):
  if not node.material_override is StandardMaterial3D: continue
  var original := node.material_override as StandardMaterial3D
  if original.emission_enabled or original.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED: continue
  var color := original.albedo_color
  var kind := -1
  if color.is_equal_approx(Color("d6ad66")): kind = 2
  elif color.is_equal_approx(Color("283e5c")): kind = 1
  elif color.is_equal_approx(Color("334859")) or color.is_equal_approx(Color("847f77")): kind = 3
  elif color.is_equal_approx(Color("bdc1c2")) or color.is_equal_approx(Color("c9b69a")) or color.is_equal_approx(Color("899398")) or color.is_equal_approx(Color("465269")) or color.is_equal_approx(Color("bdc1c2").darkened(.18)) or color.is_equal_approx(Color("bdc1c2").darkened(.22)): kind = 0
  if kind < 0: continue
  var key := str(color)+str(kind)
  if not palette.has(key):
   var material := ShaderMaterial.new()
   material.shader = MASONRY
   material.set_shader_parameter("base_color",color)
   material.set_shader_parameter("surface_kind",kind)
   palette[key] = material
  node.material_override = palette[key]
  count += 1
 return count
