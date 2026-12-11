extends RefCounted
const Geo = preload("res://scripts/visuals/geo.gd")
static var roof_shader: Shader

static func roof(parent: Node3D,width: float,depth: float,bottom: float,peak: float,sets: Node3D) -> void:
 sets.gable(parent,width,depth,bottom,peak)
 if roof_shader==null:
  roof_shader = Shader.new()
  roof_shader.code = preload("res://scripts/cinematic/masonry.gdshader").code.replace("render_mode diffuse_burley;","render_mode diffuse_burley, cull_disabled;")
 for node in parent.get_children():
  if node is MeshInstance3D and node.mesh is ArrayMesh:
   # Roof sheets have an exposed underside at eaves and the frontispiece.
   # Use a private two-sided slate surface, preserving shared imported materials.
   var material := ShaderMaterial.new()
   material.shader = roof_shader
   material.set_shader_parameter("base_color",Color("283e5c"))
   material.set_shader_parameter("surface_kind",1)
   node.material_override = material

# Original modular cathedral massing and lancet/tracery geometry. Both the
# prosperous landmark and its ruined footprint use the same authored identities.
static func lancet(parent: Node3D,at: Vector3,width: float,height: float,ruined: bool) -> void:
 var points: Array[Vector3] = [Vector3(-width*.5,0,0),Vector3(-width*.5,height*.62,0)]
 for i in range(1,9):
  var t := i/8.0
  points.append(Vector3(-width*.5*(1-t*t),height*(.62+.38*t),0))
 for i in range(7,-1,-1):
  var t := i/8.0
  points.append(Vector3(width*.5*(1-t*t),height*(.62+.38*t),0))
 points.append(Vector3(width*.5,0,0))
 points.append(points[0])
 var glass := SurfaceTool.new()
 glass.begin(Mesh.PRIMITIVE_TRIANGLES)
 var center := Vector3(0,height*.32,-.035)
 for i in range(points.size()-1):
  Geo.triangle(glass,center,points[i]+Vector3(0,0,-.035),points[i+1]+Vector3(0,0,-.035))
  Geo.beam(parent,at+points[i],at+points[i+1],.12,Color("bdc1c2").darkened(.18) if ruined else Color("d6ad66"))
 Geo.mesh(parent,glass.commit(),at,Color("233c46") if ruined else Color("75aab7"))
 Geo.beam(parent,at,at+Vector3(0,height,0),.06,Color("d6ad66") if not ruined else Color("88928e"))
 for y in [.25,.5,.72]:
  var span := width*.42 if y<.6 else width*.30
  Geo.beam(parent,at+Vector3(-span,height*y,.025),at+Vector3(span,height*y,.025),.045,Color("d6ad66") if not ruined else Color("88928e"))

static func build(parent: Node3D,base: Vector3,ruined: bool,sets: Node3D) -> void:
 var definition: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/valedorn_architecture.json"))
 var stone := Color("bdc1c2").darkened(.18) if ruined else Color("bdc1c2")
 var trim := stone if ruined else Color("d6ad66")
 var nave: Dictionary = definition.nave
 var nave_height: float = 7 if ruined else nave.height
 Geo.box(parent,base+Vector3(0,nave_height*.5,nave.z),Vector3(nave.width,nave_height,nave.depth),stone)
 if not ruined:
  var roof := Node3D.new()
  parent.add_child(roof)
  roof.position = base+Vector3(0,0,nave.z)
  roof(roof,nave.width+1.4,nave.depth+1.8,nave.height,nave.roof_peak,sets)
 # The rear plinth stays behind the inhabited upper wards rather than burying
 # nearby houses. Its footprint survives the 120-year aftermath.
 var terrace: Dictionary = definition.terrace
 Geo.box(parent,base+Vector3(0,-1.4,terrace.z),Vector3(terrace.width,2.8,terrace.depth),stone)
 for side in [-1,1]:
  var wing: Dictionary = definition.wings
  var height: float = 5.5 if ruined else wing.height
  Geo.box(parent,base+Vector3(side*wing.x,height*.5,wing.z),Vector3(wing.width,height,wing.depth),stone)
  var roof := Node3D.new()
  parent.add_child(roof)
  roof.position = base+Vector3(side*wing.x,0,wing.z)
  if not ruined: roof(roof,wing.width+1.5,wing.depth+1.7,wing.height,wing.roof_peak,sets)
  else:
   # An incomplete roof rib conveys absence without replacing the landmark.
   Geo.beam(roof,Vector3(-4,height,-5),Vector3(0,height+3,-5),.22,stone)
  for z in definition.wing_window_z:
   var facade := Node3D.new()
   parent.add_child(facade)
   facade.position = base+Vector3(side*(wing.x+wing.width*.5+.035),0,z)
   facade.rotation.y = side*PI*.5
   lancet(facade,Vector3(0,1,0),1.7,3.4 if ruined else 6.8,ruined)
  for z in definition.buttress_z:
   var foot := base+Vector3(side*12.5,0,z)
   Geo.box(parent,foot+Vector3(0,4 if not ruined else 2,0),Vector3(1,8 if not ruined else 4,1.1),stone)
   if not ruined:
    Geo.cylinder(parent,foot+Vector3.UP*9,.65,2,trim,0,6)
    var last := base+Vector3(side*6,15,z)
    for i in range(1,13):
     var t := i/12.0
     var next := base+Vector3(side*lerpf(6,12.5,t),lerpf(15,7,t)+sin(t*PI)*3,z)
     Geo.beam(parent,last,next,.32,stone)
     last = next
    var facade := Node3D.new()
    parent.add_child(facade)
    facade.position = base+Vector3(side*6.03,9,z)
    facade.rotation.y = side*PI*.5
    lancet(facade,Vector3.ZERO,1.6,6.2,false)
  # Front wing portals and paired glazing read at the bridge camera distance.
  var front := base+Vector3(side*wing.x,0,wing.z+wing.depth*.5+.05)
  sets.arch(parent,front,2.7,5.0,.35,trim)
  if not ruined:
   for offset in [-2.8,2.8]: lancet(parent,front+Vector3(offset,2.1,.03),1.2,6.6,false)
 for spec in definition.transept_towers:
  sets.tower(parent,base+Vector3(spec.x,0,spec.z),7 if ruined else spec.height,2.0,ruined)
 # Gabled frontispiece and small pinnacles link the earlier rose window to the
 # new long nave, making the whole structure read as one designed building.
 if not ruined:
  var frontispiece := Node3D.new()
  parent.add_child(frontispiece)
  frontispiece.position = base+Vector3(0,0,7.3)
  roof(frontispiece,13,1.0,14.2,23,sets)
  for x in [-10,-5,5,10]:
   Geo.cylinder(parent,base+Vector3(x,17,7.8),.32,2.7,trim,0,6)
