extends Node3D

# Fixed resources, evaluated from the score clock. Seeking and replaying never
# allocates another burst, changes global time scale or grows VillageGeo caches.
const Geo = preload("res://scripts/visuals/geo.gd")
const STRAND_COUNT := 12
const SPARK_COUNT := 96
const CHUNK_COUNT := 48
var strands: Array[MeshInstance3D] = []
var fragments: Array[MeshInstance3D] = []
var fragment_origins: Array[Vector3] = []
var fragment_velocities: Array[Vector3] = []
var sparks: MultiMeshInstance3D
var front: MeshInstance3D
var strand_material: ShaderMaterial
var front_material: ShaderMaterial
var seed_rng := RandomNumberGenerator.new()

func _ready() -> void:
 seed_rng.seed = 120103
 strand_material = ShaderMaterial.new()
 strand_material.shader = preload("res://scripts/cinematic/energy_filament.gdshader")
 front_material = ShaderMaterial.new()
 front_material.shader = preload("res://scripts/cinematic/blast_front.gdshader")
 for i in STRAND_COUNT:
  var angle := TAU*i/STRAND_COUNT
  var end := Vector3(cos(angle)*(9+i%3*3),sin(i*2.7)*7,sin(angle)*(10+i%4*2))
  var strand := MeshInstance3D.new()
  strand.mesh = ribbon(end,i)
  strand.material_override = strand_material
  strand.visible = false
  add_child(strand)
  strands.append(strand)
 front = MeshInstance3D.new()
 var sphere := SphereMesh.new()
 sphere.radius = 1
 sphere.height = 2
 sphere.radial_segments = 48
 sphere.rings = 24
 front.mesh = sphere
 front.material_override = front_material
 front.visible = false
 add_child(front)
 sparks = MultiMeshInstance3D.new()
 var multi := MultiMesh.new()
 multi.transform_format = MultiMesh.TRANSFORM_3D
 multi.use_colors = true
 var spark_mesh := SphereMesh.new()
 spark_mesh.radius = .035
 spark_mesh.height = .07
 spark_mesh.radial_segments = 5
 spark_mesh.rings = 3
 var spark_material := StandardMaterial3D.new()
 spark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 spark_material.vertex_color_use_as_albedo = true
 spark_material.emission_enabled = true
 spark_material.emission = Color("ffcc73")
 spark_material.emission_energy_multiplier = 1.6
 spark_mesh.material = spark_material
 multi.mesh = spark_mesh
 multi.instance_count = SPARK_COUNT
 sparks.multimesh = multi
 add_child(sparks)
 sparks.hide()
 for i in CHUNK_COUNT:
  var side := -1.0 if i%2==0 else 1.0
  var origin := Vector3(side*12,seed_rng.randf_range(4,12),seed_rng.randf_range(-17,9))
  if i%3==0: origin = Vector3(seed_rng.randf_range(-10,10),seed_rng.randf_range(14,20),seed_rng.randf_range(-21,5))
  var piece := Geo.box(self,Vector3.ZERO,Vector3(seed_rng.randf_range(.12,.35),seed_rng.randf_range(.10,.45),seed_rng.randf_range(.10,.3)),Color("77828e")) as MeshInstance3D
  piece.hide()
  fragments.append(piece)
  var local_origin := origin-Vector3(0,7,-8)
  fragment_origins.append(local_origin)
  fragment_velocities.append(local_origin.normalized()*seed_rng.randf_range(1.8,3.8)+Vector3(seed_rng.randf_range(-1,1),seed_rng.randf_range(1,4),seed_rng.randf_range(1,3)))
 evaluate(0,false)

func vertex(tool: SurfaceTool,at: Vector3,uv: Vector2,seed_value: float) -> void:
 tool.set_normal(Vector3.UP)
 tool.set_uv(uv)
 tool.set_uv2(Vector2(seed_value,0))
 tool.add_vertex(at)

func ribbon(end: Vector3,index: int) -> ArrayMesh:
 var tool := SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 var direction := end.normalized()
 var across := direction.cross(Vector3.UP).normalized()
 var second := direction.cross(across).normalized()
 var points: Array[Vector3] = []
 for i in 11:
  var t := float(i)/10
  var jagged := sin(t*PI)*(.15+.65*t)
  points.append(end*t+across*sin(i*3.7+index)*jagged+second*cos(i*2.9+index)*jagged)
 for axis in [across,second]:
  for i in 10:
   var width_a := .16*(1-float(i)/13)
   var width_b := .16*(1-float(i+1)/13)
   var a: Vector3 = points[i]-axis*width_a
   var b: Vector3 = points[i]+axis*width_a
   var c: Vector3 = points[i+1]-axis*width_b
   var d: Vector3 = points[i+1]+axis*width_b
   var y0 := float(i)/10
   var y1 := float(i+1)/10
   var seed_value := float(index)/STRAND_COUNT
   vertex(tool,a,Vector2(0,y0),seed_value)
   vertex(tool,b,Vector2(1,y0),seed_value)
   vertex(tool,c,Vector2(0,y1),seed_value)
   vertex(tool,b,Vector2(1,y0),seed_value)
   vertex(tool,d,Vector2(1,y1),seed_value)
   vertex(tool,c,Vector2(0,y1),seed_value)
 # Two smaller forks share each strand's resource, branching from the trunk.
 for fork in 2:
  var origin: Vector3 = points[4+fork*2]
  var tip := end*.88+across*(2.2 if fork==0 else -1.8)+second*(1.7-fork*3)
  for i in 5:
   var a0 := float(i)/5
   var a1 := float(i+1)/5
   var p: Vector3 = origin.lerp(tip,a0)+second*sin(i*4+index)*.24
   var q: Vector3 = origin.lerp(tip,a1)+second*sin((i+1)*4+index)*.24
   var width := .048*(1-a0*.65)
   var seed_value := float(index)/STRAND_COUNT
   vertex(tool,p-across*width,Vector2(0,a0),seed_value)
   vertex(tool,p+across*width,Vector2(1,a0),seed_value)
   vertex(tool,q-across*width,Vector2(0,a1),seed_value)
   vertex(tool,p+across*width,Vector2(1,a0),seed_value)
   vertex(tool,q+across*width,Vector2(1,a1),seed_value)
   vertex(tool,q-across*width,Vector2(0,a1),seed_value)
 return tool.commit()

func evaluate(time: float,active: bool) -> void:
 visible = active
 var charge := smoothstep(98.5,102.5,time)
 strand_material.set_shader_parameter("story_time",time)
 strand_material.set_shader_parameter("strength",charge if active else 0.0)
 front_material.set_shader_parameter("story_time",time)
 front_material.set_shader_parameter("strength",(1-smoothstep(104,107,time)) if active else 0.0)
 for i in strands.size():
  strands[i].visible = active and time>98.8+float(i%4)*.12
  strands[i].rotation = Vector3(sin(time*1.4+i)*.035,cos(time*1.2+i)*.045,sin(time*1.8+i)*.025)*charge
  strands[i].scale = Vector3.ONE*(.90+sin(time*11+i)*.05)
 front.visible = active and time>102.25
 front.scale = Vector3.ONE*maxf(.1,(time-102.25)*12.0)
 sparks.visible = active and time>99.1
 for i in SPARK_COUNT:
  var age := fmod(maxf(0,time-99.1)+float(i)*.019,1.9)
  var angle := i*2.39996+age*.2
  var pitch := sin(i*1.7)*.7
  var direction := Vector3(cos(angle),pitch,sin(angle)).normalized()
  var radius := age*(3+charge*8)
  var at := direction*radius+Vector3(0,-age*age*.7,0)
  var basis := Basis.looking_at(direction,Vector3.UP).scaled(Vector3(1,1,2.0+charge*5))
  sparks.multimesh.set_instance_transform(i,Transform3D(basis,at))
  sparks.multimesh.set_instance_color(i,Color("ffde92").lerp(Color("b39bea"),float(i%4)/6))
 for i in fragments.size():
  var age := maxf(0,time-102.1-float(i%8)*.045)
  var piece := fragments[i]
  piece.visible = active and age>0
  piece.position = fragment_origins[i]+fragment_velocities[i]*age+Vector3(0,-age*age*1.25,0)
  piece.rotation = Vector3(sin(i)*age*.8,cos(i)*age*.5,age*.7)
