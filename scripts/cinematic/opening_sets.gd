extends Node3D

const Geo = preload("res://scripts/visuals/geo.gd")
const Heart = preload("res://scripts/visuals/heartfire.gd")
const Actor = preload("res://scripts/cinematic_actor.gd")
const IVORY = Color("bdc1c2")
const GOLD = Color("d6ad66")
const BLUE = Color("283e5c")
var city: Node3D
var hall: Node3D
var ruins: Node3D
var wild: Node3D
var city_buildings: Array[Node3D] = []
var city_rest_heights: Array[float] = []
var dressed_surfaces := 0
var citizens: Array[Node3D] = []
var echoes: Array[Node3D] = []
var queen: Node3D
var child: Node3D
var king: Node3D
var scholar: Node3D
var flame: Node3D
var garden_stone: MeshInstance3D
var ruin_material: StandardMaterial3D
var season_material: StandardMaterial3D
var ruin_stone: MeshInstance3D
var core_light: OmniLight3D
var shockwave: MeshInstance3D
var rupture_effect: Node3D
var city_front: MeshInstance3D
var city_front_material: ShaderMaterial
var fracture: Array[MeshInstance3D] = []
var debris: Array[MeshInstance3D] = []
var monsters: Array[Node3D] = []
var monster_animators: Array[AnimationPlayer] = []
var motes: CPUParticles3D
var ash: CPUParticles3D
var season_trees: Array[MeshInstance3D] = []
var attendants: Array[Node3D] = []
var rng := RandomNumberGenerator.new()
var city_only := false
var farewell_acting: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/farewell_acting.json"))

func stage(label: String) -> Node3D:
 var result := Node3D.new()
 result.name = label
 add_child(result)
 return result

func _ready() -> void:
 rng.seed = 120180
 city = stage("Valedorn")
 if city_only:
  build_city()
  dressed_surfaces = preload("res://scripts/cinematic/surfaces.gd").dress(self)
  return
 hall = stage("RoyalHeartfireHall")
 ruins = stage("ForgottenCapital")
 wild = stage("TheHollow")
 build_city()
 build_hall()
 build_ruins()
 build_wilderness()
 dressed_surfaces = preload("res://scripts/cinematic/surfaces.gd").dress(self)

func register_building(building: Node3D) -> void:
 city_buildings.append(building)
 city_rest_heights.append(building.position.y)

func bake(root: Node3D) -> void:
 StaticVisualBatch.build(root)
 # Cinematic set dressing has no gameplay identities/colliders to retain.
 # Discard hidden source meshes after merging; keep only the batched surfaces.
 for node in root.find_children("*","MeshInstance3D",true,false):
  if not node.visible:
   node.get_parent().remove_child(node)
   node.free()

func gable(parent: Node3D,width: float,depth: float,bottom: float,peak: float) -> void:
 var tool := SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 var a := Vector3(-width*.5,bottom,depth*.5)
 var b := Vector3(width*.5,bottom,depth*.5)
 var c := Vector3(0,peak,depth*.5)
 var d := Vector3(-width*.5,bottom,-depth*.5)
 var e := Vector3(width*.5,bottom,-depth*.5)
 var f := Vector3(0,peak,-depth*.5)
 for tri in [[a,c,b],[e,f,d],[a,d,c],[c,d,f],[c,f,b],[b,f,e]]:
  Geo.triangle(tool,tri[0],tri[1],tri[2])
 Geo.mesh(parent,tool.commit(),Vector3.ZERO,BLUE)
 for ends in [[a,c],[c,b],[d,f],[f,e],[c,f]]:
  Geo.beam(parent,ends[0],ends[1],.075,GOLD)

func townhouse(parent: Node3D,variant: int) -> void:
 var height := 5.8+float(variant%3)*.7
 Geo.box(parent,Vector3(0,height*.5,0),Vector3(5,height,6),IVORY if variant%2 else Color("c9b69a"))
 gable(parent,5.9,7.0,height,height+2.8)
 # Facades have recessed glazing, lintels, sill ledges and projecting bays.
 for side in [-1,1]:
  for x in [-1.4,1.4]:
   for y in [1.8,height-1.7]:
    Geo.box(parent,Vector3(x,y,side*3.025),Vector3(.9,1.35,.12),Color("806957"))
    Geo.box(parent,Vector3(x,y,side*3.10),Vector3(.61,1.09,.035),Color("f5d19a"))
    Geo.box(parent,Vector3(x,y-.74,side*3.15),Vector3(1.18,.16,.35),IVORY)
    Geo.box(parent,Vector3(x,y,side*3.13),Vector3(.055,1.12,.055),GOLD)
    arch(parent,Vector3(x,y-.85,side*3.14),1.12,2.0,.15,IVORY)
  for y in [.25,height*.5,height+.12]:
   Geo.box(parent,Vector3(0,y,side*3.15),Vector3(5.45,.18,.35),GOLD)
  Geo.box(parent,Vector3(0,1.18,side*3.09),Vector3(.85,2.36,.14),Color("423e3d"))
  arch(parent,Vector3(0,0,side*3.22),1.1,2.8,.24,IVORY)
 for x in [-2.48,2.48]:
  Geo.box(parent,Vector3(x,height*.5,0),Vector3(.3,height+.4,6.3),IVORY)
 Geo.box(parent,Vector3(1.2,height+1.5,-1.8),Vector3(.6,2.9,.7),IVORY)
 Geo.box(parent,Vector3(1.2,height+3,-1.8),Vector3(.85,.2,.92),GOLD)
 if variant%3==0:
  Geo.box(parent,Vector3(0,height-.6,3.65),Vector3(2.3,2.25,1.25),IVORY)
  Geo.box(parent,Vector3(0,height-.6,4.3),Vector3(1.5,1.5,.06),Color("f5d19a"))
  for x in [-.7,0,.7]: Geo.box(parent,Vector3(x,height-.6,4.36),Vector3(.075,1.7,.08),GOLD)
  var dormer := Node3D.new()
  parent.add_child(dormer)
  dormer.position = Vector3(0,0,3.6)
  gable(dormer,2.7,1.7,height+.65,height+1.7)

func actor(parent: Node3D,role: String,at: Vector3,turn: float = 0.0) -> Node3D:
 var result := Node3D.new()
 result.set_script(Actor)
 result.role = role
 result.position = at
 result.rotation.y = turn
 parent.add_child(result)
 return result

func arch(parent: Node3D,at: Vector3,width: float,height: float,depth: float,color: Color) -> void:
 # Original voussoir arch, open passage; no filler box behind the opening.
 var radius := width*0.5
 for x in [-radius,radius]:
  Geo.box(parent,at+Vector3(x,(height-radius)*0.5,0),Vector3(0.55,height-radius,depth),color)
 for i in 16:
  var theta := PI*(i+0.5)/16
  var stone := Geo.box(parent,at+Vector3(cos(theta)*radius,height-radius+sin(theta)*radius,0),Vector3(radius*PI/16+0.05,0.5,depth),color)
  stone.rotation.z = theta-PI*0.5

func ring(parent: Node3D,at: Vector3,radius: float,color: Color,thickness: float = 0.06) -> MeshInstance3D:
 var mesh := TorusMesh.new()
 mesh.inner_radius = radius-thickness
 mesh.outer_radius = radius+thickness
 mesh.rings = 48
 mesh.ring_segments = 8
 return Geo.mesh(parent,mesh,at,color,Vector3.ONE,0.7)

func tower(parent: Node3D,at: Vector3,height: float,radius: float,ruined: bool = false) -> void:
 Geo.cylinder(parent,at+Vector3(0,height*0.5,0),radius,height,IVORY,0.86,12)
 for level in [0.25,0.6,0.88]:
  Geo.cylinder(parent,at+Vector3(0,height*level,0),radius*1.06,0.25,GOLD,1,12)
 if not ruined:
  Geo.cylinder(parent,at+Vector3(0,height+radius*1.4,0),radius*1.4,radius*3.0,BLUE,0,12)
  Geo.cylinder(parent,at+Vector3(0,height+radius*3,0),0.10,2.0,GOLD,0,8)
 for y in [height*0.3,height*0.62]:
  for i in 6:
   var angle := TAU*i/6
   var pane := Geo.box(parent,at+Vector3(sin(angle)*radius,y,cos(angle)*radius),Vector3(0.5,1.5,0.08),Color("f5d19a") if not ruined else Color("334450"))
   pane.rotation.y = angle
 for i in 8:
  var angle := TAU*i/8
  var foot := at+Vector3(sin(angle)*radius*.97,0,cos(angle)*radius*.97)
  var buttress := Geo.box(parent,foot+Vector3.UP*height*.42,Vector3(.28,height*.84,.45),IVORY)
  buttress.rotation.y = angle
  if not ruined:
   Geo.cylinder(parent,foot+Vector3.UP*(height*.86),.23,1.8,GOLD,0,6)

func palace(parent: Node3D,ruined: bool = false) -> void:
 var base := Vector3(0,0 if ruined else 7,-35)
 if ruined:
  var stone := IVORY.darkened(.18)
  # Roofless shell: staggered wall ends, open bays and surviving rose-window
  # masonry replace the formerly complete rectangular palace box.
  Geo.box(parent,base+Vector3(0,3,-6.5),Vector3(22,6,1.0),stone)
  for side in [-1,1]:
   for section in 6:
    var height := 6.0+float((section*3+(1 if side<0 else 0))%5)
    Geo.box(parent,base+Vector3(side*10.5,height*.5,-5.5+section*2.2),Vector3(1,height,2.25),stone)
   Geo.box(parent,base+Vector3(side*7,5,7),Vector3(3,10,1.1),stone)
  Geo.box(parent,base+Vector3(0,10.5,6.5),Vector3(7,5.8,1.0),stone)
  for x in [-2.8,-1.1,1.3,2.6]:
   Geo.box(parent,base+Vector3(x,13.5+absf(x)*.12,7),Vector3(.65,1.0+absf(x)*.3,1.0),stone)
 else:
  Geo.box(parent,base+Vector3(0,7,0),Vector3(22,14,14),IVORY)
  Geo.box(parent,base+Vector3(0,14,0),Vector3(25,0.7,16),GOLD)
 for x in [-12,-7,7,12]: tower(parent,base+Vector3(x,0,0),(12 if abs(x)==7 else 8) if ruined else (28 if abs(x)==7 else 21),1.6,ruined)
 tower(parent,base+Vector3(0,0,-4),41 if not ruined else 9,2.2,ruined)
 for x in [-10,-5,5,10]:
  Geo.box(parent,base+Vector3(x,7,7.8),Vector3(.5,14,1.2),IVORY)
  if not ruined: Geo.cylinder(parent,base+Vector3(x,15,7.8),.5,3,GOLD,0,6)
 var rose := ring(parent,base+Vector3(0,11,7.3),2.1,GOLD,.13)
 rose.rotation.x = PI*.5
 for i in 8:
  var angle := TAU*i/8
  Geo.beam(parent,base+Vector3(0,11,7.4),base+Vector3(cos(angle)*2,11+sin(angle)*2,7.4),.045,GOLD)
 Geo.faceted(parent,base+Vector3(0,11,7.25),Vector3(1.9,1.9,.04),Color("75aab7") if not ruined else Color("233c46"))
 for x in range(-9,10,3):
  if ruined and x in [-3,6]: continue
  arch(parent,base+Vector3(x,0,7.2),2.2,8,0.6,GOLD if not ruined else IVORY)
  Geo.box(parent,base+Vector3(x,9,7.05),Vector3(1.1,2.5,0.1),Color("ffd79f") if not ruined else Color("233641"))
 for y in [4,11]:
  if not ruined: Geo.box(parent,base+Vector3(0,y,7.15),Vector3(22,0.18,0.4),GOLD)
 preload("res://scripts/cinematic/valedorn_architecture.gd").build(parent,base,ruined,self)

func build_city() -> void:
 var landscape := Node3D.new()
 city.add_child(landscape)
 var terrain := SurfaceTool.new()
 terrain.begin(Mesh.PRIMITIVE_TRIANGLES)
 for z in range(-180,141,10):
  for x in range(-180,181,10):
   var points: Array[Vector3] = []
   for offset in [Vector2(0,0),Vector2(10,0),Vector2(0,10),Vector2(10,10)]:
    var px: float = x+offset.x
    var pz: float = z+offset.y
    var outside := smoothstep(48,90,Vector2(px,pz+25).length())
    var y := -2+outside*(5+sin(px*.06)*5+cos(pz*.052)*4)
    if pz>17 and pz<43: y = -4.2
    points.append(Vector3(px,y,pz))
   Geo.triangle(terrain,points[0],points[1],points[2])
   Geo.triangle(terrain,points[1],points[3],points[2])
 Geo.mesh(landscape,terrain.commit(),Vector3.ZERO,Color("5c7459"))
 # Three stepped terraces and open arched causeway produce a strong silhouette.
 for row in 3:
  var z := -row*16.0
  Geo.box(landscape,Vector3(0,row*2.4-1,z),Vector3(66-row*14,2,16),Color("899398"))
  for x in [-33+row*7,33-row*7]:
   Geo.box(landscape,Vector3(x,row*2.4+1,z),Vector3(0.6,2.4,16),IVORY)
   for k in 8: Geo.box(landscape,Vector3(x,row*2.4+2.7,z-7+k*2),Vector3(0.9,0.8,0.7),IVORY)
 for i in 6:
  arch(landscape,Vector3(0,-3,13+i*5),7,7,1,IVORY)
 Geo.box(landscape,Vector3(0,1,25),Vector3(8,0.65,35),IVORY)
 for x in [-4,4]:
  Geo.box(landscape,Vector3(x,1.9,25),Vector3(0.35,1.5,35),IVORY)
  for z in range(10,44,4):
   Geo.box(landscape,Vector3(x,2.8,z),Vector3(0.7,0.7,0.7),GOLD)
   Geo.faceted(landscape,Vector3(x,3.45,z),Vector3(0.18,0.32,0.18),Color("96e8db")).material_override = Geo.mat(Color("96e8db"),1.0)
 var water := Geo.box(landscape,Vector3(0,-3.2,29),Vector3(340,0.12,27),Color("42858f"))
 var river_surface := ShaderMaterial.new()
 river_surface.shader = preload("res://scripts/cinematic/river.gdshader")
 water.material_override = river_surface
 for i in 36:
  var x := (i%2*2-1)*(13+(i/2%6)*2.8)
  var z := 3-(i/12)*16-(i/2%6)*2.0
  var building := Node3D.new()
  city.add_child(building)
  building.position = Vector3(x,float(i/12)*2.4,z)
  building.scale = Vector3.ONE*(.70+float(i%4)*.085)
  townhouse(building,i)
  bake(building)
  register_building(building)
 # Lower wards follow the river banks and climb toward the royal district.
 # Deliberate lanes between blocks preserve a readable avenue in close shots.
 for ward in 2:
  for row in 5:
   for column in 7:
    var building := Node3D.new()
    city.add_child(building)
    var x := (1 if ward==0 else -1)*(38+column*7.2)
    var z := 6-row*10.0
    building.position = Vector3(x,-.5+float(row)*.65,z)
    building.rotation.y = (-.12 if ward==0 else .12)+sin(row*3+column)*.10
    building.scale = Vector3.ONE*(.76+float((row+column)%4)*.08)
    townhouse(building,row*7+column)
    bake(building)
    register_building(building)
 # Retaining walls and river arcades visually bind the wards to the capital.
 for side in [-1,1]:
  Geo.box(landscape,Vector3(side*59,-.3,10),Vector3(48,3,1.4),IVORY)
  Geo.box(landscape,Vector3(side*59,1.25,10),Vector3(49,.22,1.8),GOLD)
  for i in 10:
   var x: float = side*(37+i*4.8)
   arch(landscape,Vector3(x,-2,10.9),3.4,3.4,.24,IVORY)
   Geo.box(landscape,Vector3(x,-.4,10.71),Vector3(2.9,2.7,.03),Color("465269"))
  for z in range(-44,9,10):
   Geo.box(landscape,Vector3(side*61,.18,z),Vector3(47,.2,2.0),Color("847f77"))
 var palace_node := Node3D.new()
 city.add_child(palace_node)
 palace(palace_node)
 bake(palace_node)
 palace_node.set_meta("royal_landmark",true)
 register_building(palace_node)
 # Ordered avenue, garden terraces, planters and small trees soften masonry.
 for i in range(0,24):
  var z := 8-i*2
  Geo.box(landscape,Vector3(0,.09+floorf(float(i)/8)*2.4,z),Vector3(7,.12,1.8),Color("847f77"))
 for x in [-9,9]:
  for z in [2,-11,-25]:
   var y := 0.0 if z==2 else 2.4 if z==-11 else 4.8
   Geo.box(landscape,Vector3(x,y+.25,z),Vector3(2,.5,3),GOLD)
   Geo.cylinder(landscape,Vector3(x,y+2,z),.15,3.5,Color("4b4542"),.65,8)
   Geo.faceted(landscape,Vector3(x,y+4,z),Vector3(1.2,1.8,1.2),Color("608b6a"))
 for i in 34:
  var x := (i%2*2-1)*(45+float(i%6)*7)
  var z := -65+float(i/2)*6
  var y := 6+sin(x*.06)*5+cos(z*.052)*4
  Geo.cylinder(landscape,Vector3(x,y+2,z),.22,4,Color("4b4542"),.65,7)
  Geo.faceted(landscape,Vector3(x,y+4,z),Vector3(2.8,3.2,2.8),Color("466f62"),i%3)
 highlands(landscape)
 bake(landscape)
 for i in 7:
  citizens.append(actor(city,"citizen",Vector3(-1.8+(i%3)*1.8,1.35,12+i*3),PI if i%2 else 0.0))
 var garden := Node3D.new()
 garden.position = Vector3.ZERO
 city.add_child(garden)
 for i in 5:
  var angle := TAU*i/5
  # Keep the garden wholly on the first terrace. The old radius crossed the
  # elevated processional steps and cut through one crystal near the camera.
  var p := Vector3(cos(angle)*7,0,sin(angle)*7)
  var crystal := Heart.waystone(garden,p,1.8)
  crystal.material_override = Geo.mat(Color("92e3ce"),1)
  Geo.beam(garden,p+Vector3.UP*0.08,Vector3(0,0.08,0),0.045,Color("68c8c1"))
 garden_stone = Heart.waystone(garden,Vector3.ZERO,2.4)
 garden_stone.material_override = Geo.mat(Color("92e3ce"),1.4)

func build_hall() -> void:
 var architecture := Node3D.new()
 hall.add_child(architecture)
 Geo.box(architecture,Vector3(0,-0.35,-5),Vector3(36,0.7,46),Color("334859"))
 # A processional aisle and carved medallions replace the previous grid floor.
 for x in [-5.8,5.8]: Geo.box(architecture,Vector3(x,0.012,-5),Vector3(.12,.018,44),GOLD)
 for z in [-20,1,10]:
  ring(architecture,Vector3(0,.035,z),1.4,GOLD,.035)
  ring(architecture,Vector3(0,.035,z),1.15,GOLD,.018)
  for i in 8:
   var angle := TAU*i/8
   Geo.beam(architecture,Vector3(0,.04,z),Vector3(cos(angle)*1.10,.04,z+sin(angle)*1.10),.018,GOLD)
 for x in [-13,13]:
  for z in range(-23,18,7):
   Geo.cylinder(architecture,Vector3(x,4.5,z),0.75,9,IVORY,0.82,16)
   for ring_y in [.2,.55,8.45,8.8]:
    Geo.cylinder(architecture,Vector3(x,ring_y,z),1.05,.2,IVORY,1,16)
   for flute in 12:
    var angle := TAU*flute/12
    Geo.cylinder(architecture,Vector3(x+cos(angle)*.70,4.5,z+sin(angle)*.70),.075,7.6,IVORY,1,8)
   for y in [0.4,3,8.8]: Geo.cylinder(architecture,Vector3(x,y,z),0.95,0.3,GOLD,1,16)
   if x<0: arch(architecture,Vector3(0,0,z),26,22,0.6,GOLD)
   var banner := Geo.box(architecture,Vector3(x*1.005,10,z+1),Vector3(0.08,4,1.3),BLUE)
   banner.rotation.y = 0.2
 # Vaulted ceiling: connected rib bays and a dark blue roof surface.
 var vault := SurfaceTool.new()
 vault.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 32:
  var a := PI*i/32
  var b := PI*(i+1)/32
  var p := Vector3(cos(a)*13.2,9+sin(a)*13.2,0)
  var q := Vector3(cos(b)*13.2,9+sin(b)*13.2,0)
  Geo.triangle(vault,p+Vector3(0,0,-26),q+Vector3(0,0,-26),p+Vector3(0,0,18))
  Geo.triangle(vault,q+Vector3(0,0,-26),q+Vector3(0,0,18),p+Vector3(0,0,18))
 var ceiling := Geo.mesh(architecture,vault.commit(),Vector3.ZERO,BLUE)
 var ceiling_mat := Geo.mat(BLUE).duplicate() as StandardMaterial3D
 ceiling_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
 ceiling.material_override = ceiling_mat
 for x in [-16,16]:
  Geo.box(architecture,Vector3(x,7,-5),Vector3(1,14,46),Color("465269"))
  for z in range(-23,18,7):
   var niche := Node3D.new()
   architecture.add_child(niche)
   niche.position = Vector3(x*.97,0,z)
   niche.rotation.y = PI*.5
   arch(niche,Vector3.ZERO,4,9,.24,IVORY)
   Geo.box(niche,Vector3(0,4.7,-.07),Vector3(3.3,6.8,.08),BLUE)
   for level in [2,5.5,7.5]:
    Geo.box(niche,Vector3(0,level,.07),Vector3(3.4,.09,.1),GOLD)
 Geo.box(architecture,Vector3(0,11,-27),Vector3(36,22,1),Color("283143"))
 for x in [-8,0,8]:
  arch(architecture,Vector3(x,0,-25),7,17,1,IVORY)
  Geo.box(architecture,Vector3(x,9,-25.3),Vector3(5,13,0.08),Color("405f75"))
  for y in [4,8,12,15]: Geo.box(architecture,Vector3(x,y,-25.15),Vector3(5.5,0.08,0.15),GOLD)
  Geo.box(architecture,Vector3(x,9,-25.1),Vector3(0.1,14,0.15),GOLD)
  for row in 7:
   for col in 4:
    var tint: Color = [Color("7b91ab"),Color("b89063"),Color("7a718e")][(row+col)%3]
    var glass := Geo.box(architecture,Vector3(x-1.875+col*1.25,3.75+row*1.75,-25.08),Vector3(1.16,1.65,.055),tint)
    glass.material_override = Geo.mat(tint,.35)
  var rose := ring(architecture,Vector3(x,16,-25.00),1.15,GOLD,.075)
  rose.rotation.x = PI*.5
  for i in 8:
   var angle := TAU*i/8
   Geo.beam(architecture,Vector3(x,16,-24.9),Vector3(x+cos(angle),16+sin(angle),-24.9),.032,GOLD)
 for i in 5:
  Geo.cylinder(architecture,Vector3(0,0.11+i*0.14,-8),5.6-i*.4,0.28,IVORY if i%2 else Color("496274"),1,48)
 for radius in [3.5,5.1,6.5]: ring(architecture,Vector3(0,0.06,-8),radius,GOLD,0.035)
 # Eight ceremonial supports cradle the flame, leaving the foreground open.
 for i in 8:
  var angle := TAU*i/8
  var p := Vector3(cos(angle)*3.6,0,sin(angle)*3.6-8)
  Geo.cylinder(architecture,p+Vector3.UP*1.6,0.28,3.2,IVORY,0.6,12)
  Geo.beam(architecture,p+Vector3.UP*3.1,Vector3(p.x*.45,4.7,-8+(p.z+8)*.45),0.10,GOLD)
 for x in [-7,7]:
  Geo.cylinder(architecture,Vector3(x,0.5,3),1,1,IVORY,0.8,16)
  Geo.faceted(architecture,Vector3(x,1.5,3),Vector3(0.18,0.6,0.18),Color("ffb861")).material_override = Geo.mat(Color("ffb861"),1.7)
 # Research table with charts, carved staves and an incomplete binding circle.
 Geo.box(architecture,Vector3(-2,0.9,-1),Vector3(3,0.15,1.8),Color("473945"))
 for x in [-3.2,-0.8]: Geo.box(architecture,Vector3(x,0.45,-1),Vector3(0.15,0.9,1.5),GOLD)
 for i in 4: Geo.box(architecture,Vector3(-3+i*.6,1,-1),Vector3(.45,.02,.65),Color("d4c49f"))
 ring(architecture,Vector3(-1.8,1.04,-1),0.5,Color("68ccc4"),.02)
 # Queen's side aisle: carved window, hanging blue drape, bench and candles.
 var aisle := Node3D.new()
 architecture.add_child(aisle)
 aisle.position = Vector3(14,0,3)
 aisle.rotation.y = PI*.5
 arch(aisle,Vector3.ZERO,5,7,.3,GOLD)
 Geo.box(architecture,Vector3(7.9,2.2,3),Vector3(.12,4.5,5),BLUE)
 Geo.box(architecture,Vector3(5.4,.55,3),Vector3(.9,.15,.8),IVORY)
 for x in [5.1,5.7]: Geo.box(architecture,Vector3(x,.25,3),Vector3(.12,.5,.65),GOLD)
 bake(architecture)
 # Bounded translucent geometry supplies light shafts in both renderers.
 var shaft_material := ShaderMaterial.new()
 shaft_material.shader = preload("res://scripts/cinematic/light_shaft.gdshader")
 for i in 3:
  var shaft := MeshInstance3D.new()
  var cone := CylinderMesh.new()
  cone.top_radius = .5
  cone.bottom_radius = 3.5
  cone.height = 23
  cone.radial_segments = 32
  shaft.mesh = cone
  shaft.material_override = shaft_material
  hall.add_child(shaft)
  shaft.position = Vector3(-8+i*8,8,-14)
  shaft.rotation.x = -.85
  var rim := SpotLight3D.new()
  hall.add_child(rim)
  rim.position = Vector3(-8+i*8,16,-24)
  rim.rotation_degrees = Vector3(-50,0,0)
  rim.light_color = Color("ffe2b8")
  rim.light_energy = 2.0
  rim.spot_range = 32
  rim.spot_angle = 24
  rim.spot_attenuation = .7
  rim.shadow_enabled = true
 flame = Heart.flame(hall,Vector3(0,7,-8),2.6)
 for i in 3:
  var halo := ring(flame,Vector3(0,.2,0),.8+i*.23,GOLD,.025)
  halo.rotation_degrees = Vector3(70+i*15,i*60,25)
 core_light = OmniLight3D.new()
 hall.add_child(core_light)
 core_light.position = Vector3(0,6,-8)
 core_light.light_color = Color("ffc17c")
 core_light.omni_range = 26
 core_light.light_energy = 3
 var farewell_key := OmniLight3D.new()
 hall.add_child(farewell_key)
 farewell_key.position = Vector3(6.4,3.5,5.2)
 farewell_key.light_color = Color("ffdfb7")
 farewell_key.light_energy = 1.35
 farewell_key.omni_range = 6
 queen = actor(hall,"queen",Vector3(4.2,0,3),-PI*.5)
 child = actor(hall,"child",Vector3(5.3,.62,3),PI*.5)
 king = actor(hall,"king",Vector3(3,0,-1),0.7)
 scholar = actor(hall,"scholar",Vector3(-2,0,-2),PI)
 for i in 4: attendants.append(actor(hall,"citizen",Vector3(-8+i*5,0,-17),PI))
 rupture_effect = preload("res://scripts/cinematic/rupture_effect.gd").new()
 hall.add_child(rupture_effect)
 rupture_effect.position = Vector3(0,7,-8)
 shockwave = rupture_effect.front
 fracture = rupture_effect.strands
 debris = rupture_effect.fragments
 city_front = MeshInstance3D.new()
 city_front.mesh = shockwave.mesh
 city_front_material = ShaderMaterial.new()
 city_front_material.shader = preload("res://scripts/cinematic/blast_front.gdshader")
 city_front.material_override = city_front_material
 city_front.position = Vector3(0,19,-35)
 city.add_child(city_front)
 city_front.hide()
 motes = particles(hall,Vector3(0,6,-8),180,Color("ffd98e"),Vector3.UP,Vector3(3,4,3),1.2,4)

func particles(parent: Node3D,at: Vector3,count: int,color: Color,direction: Vector3,volume: Vector3,speed: float,lifetime: float) -> CPUParticles3D:
 var p := CPUParticles3D.new()
 parent.add_child(p)
 p.position = at
 p.amount = count
 p.lifetime = lifetime
 p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
 p.emission_box_extents = volume
 p.direction = direction
 p.spread = 30
 p.gravity = Vector3.ZERO
 p.initial_velocity_min = speed*.6
 p.initial_velocity_max = speed
 p.scale_amount_min = .02
 p.scale_amount_max = .07
 var sphere := SphereMesh.new()
 sphere.radius = 1
 sphere.height = 2
 p.mesh = sphere
 p.mesh.material = Geo.mat(color,1)
 p.color = color
 return p

func build_ruins() -> void:
 season_material = Geo.mat(Color("596e68")).duplicate() as StandardMaterial3D
 var static_root := Node3D.new()
 ruins.add_child(static_root)
 backdrop(static_root,Color("4b5b59"))
 palace(static_root,true)
 for i in 10:
  var x := -25+i*5.5
  var h := 3.0+float(i%4)*1.1
  var column := Geo.cylinder(static_root,Vector3(x,h*.5,-12+sin(i)*8),.65,h,IVORY.darkened(.22),.8,9)
  column.rotation.z = sin(i*4)*.12
 for i in 85:
  Geo.faceted(static_root,Vector3(rng.randf_range(-40,40),.2,rng.randf_range(-35,20)),Vector3(rng.randf_range(.3,1.1),rng.randf_range(.2,.7),rng.randf_range(.4,1.1)),Color("667571"),i%3)
 for i in 16:
  var p := Vector3(-30+i*4,0,-17-abs(sin(i))*15)
  Geo.cylinder(static_root,p+Vector3.UP*3,.3,6,Color("443d43"),.55,7)
  var leaves := Geo.faceted(ruins,p+Vector3.UP*6,Vector3(2.5,3,2.5),Color("596e68"),i%3)
  leaves.material_override = season_material
  season_trees.append(leaves)
  Geo.beam(static_root,p+Vector3.UP*3,p+Vector3(1.7,5,0),.12,Color("443d43"))
 for i in 12:
  Geo.beam(static_root,Vector3(-13+i*.5,0,-28),Vector3(-13+i*.5,8,-29+sin(i)),.09,Color("54685c"))
 bake(static_root)
 ruin_stone = Heart.waystone(ruins,Vector3.ZERO,1.8)
 ruin_material = Geo.mat(Color("7795ab"),.1).duplicate() as StandardMaterial3D
 ruin_stone.material_override = ruin_material
 for i in 3:
  var echo := actor(ruins,"citizen",Vector3(-3+i*3,0,-2),float(i))
  for mesh in echo.model.find_children("*","MeshInstance3D",true,false):
   for surface in mesh.mesh.get_surface_count():
    var mat := mesh.get_active_material(surface) as StandardMaterial3D
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    mat.albedo_color = Color(.5,.8,.9,.25)
    mat.emission_enabled = true
    mat.emission = Color("5faabb")
  echoes.append(echo)
 ash = particles(ruins,Vector3(0,8,-8),150,Color("b5b4b0"),Vector3.DOWN,Vector3(28,8,28),.5,9)

func build_wilderness() -> void:
 var scenery := Node3D.new()
 wild.add_child(scenery)
 backdrop(scenery,Color("253c3c"))
 for i in 24:
  var x := (i%2*2-1)*rng.randf_range(4,18)
  var z := rng.randf_range(-24,16)
  Geo.cylinder(scenery,Vector3(x,4,z),.35,8,Color("3d3e46"),.5,9)
  Geo.faceted(scenery,Vector3(x,8,z),Vector3(2.3,3.8,2.3),Color("294e50"),i%3)
  Geo.beam(scenery,Vector3(x,5,z),Vector3(x-signf(x)*1.8,7,z+.3),.2,Color("3d3e46"))
 for i in 14: Geo.faceted(scenery,Vector3(rng.randf_range(-7,7),.4,rng.randf_range(-5,10)),Vector3(1.2,.7,1),Color("435e61"),i%3)
 arch(scenery,Vector3(0,0,-6),7,6,1,IVORY.darkened(.3))
 bake(scenery)
 for i in 3:
  var wrapper := Node3D.new()
  wild.add_child(wrapper)
  var scene: PackedScene = [preload("res://assets/monsters/orc.glb"),preload("res://assets/monsters/mushnub.glb"),preload("res://assets/monsters/stone-warrior.glb")][i]
  var model := scene.instantiate()
  wrapper.add_child(model)
  model.scale = Vector3.ONE*[.59,.395,1.0][i]
  model.rotation.y = PI
  var ap: AnimationPlayer = model.find_child("AnimationPlayer",true,false)
  ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  for library_name in ap.get_animation_library_list():
   var library := ap.get_animation_library(library_name).duplicate(true) as AnimationLibrary
   ap.remove_animation_library(library_name)
   ap.add_animation_library(library_name,library)
   for clip_name in library.get_animation_list():
    var clip := library.get_animation(clip_name)
    for track in range(clip.get_track_count()-1,-1,-1):
     var path := str(clip.track_get_path(track))
     if path.ends_with(":Root") or path.ends_with(":root") or path.ends_with(":Body"): clip.remove_track(track)
  var names := ap.get_animation_list()
  for name in names:
   if str(name).get_slice("|",1) in ["Walk","Run"] or name=="Walking_A":
    ap.play(name)
    break
  monsters.append(wrapper)
  monster_animators.append(ap)

func update(time: float,id: String) -> void:
 city.visible = id in ["capital","bridge","network","silence"]
 hall.visible = id in ["heartfire","research","ritual","farewell","interruption","rupture"]
 ruins.visible = id in ["years","memories"]
 wild.visible = id=="hollow"
 core_light.light_energy = (2.8+sin(time*2.4)*.3) if hall.visible else 0
 flame.position.y = 7+sin(time*.7)*.25
 flame.rotation.y = time*.12
 garden_stone.rotation.y = time*.2
 motes.emitting = hall.visible
 ash.emitting = ruins.visible
 for i in citizens.size():
  var citizen := citizens[i]
  citizen.position.z = 11+fmod(time*(.65 if i%2 else -.6)+i*4+50,27)
  citizen.pose("Walking_A",time*.65)
 var failing := clampf((time-49)/13,0,1)
 if id=="heartfire" or id=="research":
  flame.scale = Vector3.ONE*(2.6-failing*.3)
  core_light.light_energy *= 1-failing*.65+sin(time*9)*failing*.12
 for i in attendants.size():
  attendants[i].pose("Block" if rupture_phase(time)>0 else "Idle",time+i*.7,.4)
 king.pose("Use_Item" if id=="research" else "Idle",fmod(time,4),.4)
 scholar.pose("Interact" if id=="research" else "Spellcasting",time if id!="research" else fmod(time-49,3.5),.2)
 king.position = Vector3(3,0,-1)
 scholar.position = Vector3(-2,0,-2)
 if id in ["ritual","interruption","rupture"]:
  scholar.position = Vector3(-3,0,-5)
  scholar.rotation.y = -PI*.25
  king.position = Vector3(3,0,-5)
 queen.position = Vector3(4.2,0,3)
 queen.rotation.y = -PI*.5
 child.position = Vector3(5.3,.62,3)
 child.visible = id in ["farewell","heartfire","research","ritual"]
 queen.pose("Idle",time,1)
 child.pose("Sit_Chair_Idle",time,1)
 queen.pendant.visible = id=="farewell" and time<81.5
 child.pendant.visible = id=="farewell" and time>=81.5
 if id=="farewell":
  var phase := time-77
  # Approach within arm reach; the pendant gesture gives way to an embrace.
  var together := smoothstep(0,5,phase)
  queen.position.x += together*.52
  child.position.x -= together*.12
  child.position.y -= together*.10
  queen.pose("Kneel",1.1,1)
  child.pose("Sit_Chair_Idle",time,1)
  child.rotation.y = PI*.5
  queen.lean_toward(child,together*.10*(1-smoothstep(88.5,90,time)))
  queen.embrace(child,together)
  child.face(queen,together*.65)
  var touch: float = smoothstep(farewell_acting.hand_touch[0],farewell_acting.hand_touch[1],time)*(1-smoothstep(88.5,90,time))
  child.reach("l",queen.bone_world("wrist.r")+Vector3(0,.015,0),touch)
  child.reach("r",queen.bone_world("wrist.l")+Vector3(0,.015,0),touch)
  var glance: Array = farewell_acting.pendant_glance
  var look_down: float = smoothstep(glance[0],glance[1],time)*(1-smoothstep(glance[1],glance[2],time))
  child.face_target(child.pendant.global_position,look_down*.85)
  queen.soften_hands(together)
  child.soften_hands(touch)
  queen.expression(blink_at(time,farewell_acting.queen_blinks),farewell_acting.worry*(1-touch*.3),touch*farewell_acting.comfort)
  child.expression(blink_at(time,farewell_acting.child_blinks),farewell_acting.worry*.6*(1-touch*.5),touch*farewell_acting.comfort)
 elif id=="interruption":
  var phase := time-90
  queen.position = Vector3(4.2,0,3).lerp(Vector3(1.8,0,-3),smoothstep(0,7,phase))
  queen.rotation.y = .4
  queen.pose("Running_A",phase*.8)
  queen.rotation.z = 0
 else: queen.rotation.z = 0
 var rupture := clampf((time-98)/9,0,1) if id=="rupture" else 0.0
 if rupture>0:
  core_light.light_energy = 3+rupture*9
  flame.scale = Vector3.ONE*(2.6+rupture*2)
  flame.rotation.z = sin(time*15)*rupture*.17
  queen.position = Vector3(1.8,0,-3)+Vector3(0,0,smoothstep(102,104,time)*1.2)
  queen.rotation.y = .4
  queen.pose("Block",minf(time-98,.7))
  king.position += Vector3(.5,0,smoothstep(102,104,time)*1.5)
  king.pose("Hit_A",minf(time-98,.3))
  scholar.pose("Spellcast_Raise",minf(time-98,.9))
 rupture_effect.evaluate(time,id=="rupture")
 city_front.visible = id=="silence" and time<108.4
 city_front.scale = Vector3.ONE*maxf(1,(time-106.8)*80)
 city_front_material.set_shader_parameter("story_time",time)
 city_front_material.set_shader_parameter("strength",1-smoothstep(107.25,108.4,time))
 if id=="silence":
  var loss := smoothstep(107.2,112,time)
  for i in city_buildings.size():
   city_buildings[i].position.y = city_rest_heights[i]-loss*(70 if city_buildings[i].has_meta("royal_landmark") else 15+i*.25)
   city_buildings[i].rotation.z = loss*sin(i*3)*.25
  for citizen in citizens: citizen.hide()
 else:
  for i in city_buildings.size():
   city_buildings[i].position.y = city_rest_heights[i]
   city_buildings[i].rotation.z = 0
  for citizen in citizens: citizen.show()
 if id=="years":
  var season := (time-113)/14
  season_material.albedo_color = Color("7b875a").lerp(Color("8c6959"),sin(season*PI*4)*.5+.5)
 for i in echoes.size():
  echoes[i].pose("Idle",time,.5)
  echoes[i].visible = id=="memories" and time<135+i*.8
  var alpha := .27*(1-smoothstep(129+i,135+i*.8,time))
  for mesh in echoes[i].model.find_children("*","MeshInstance3D",true,false):
   for surface in mesh.mesh.get_surface_count():
    var mat := mesh.get_active_material(surface) as StandardMaterial3D
    mat.albedo_color.a = alpha
 ruin_stone.rotation.y = time*.1
 ruin_material.emission_energy_multiplier = maxf(0,.15+sin(time*7)*.12)
 for i in monsters.size():
  monsters[i].position = Vector3(-2.4+i*2.5,0,-5+clampf(time-139,0,12)*(.45-i*.06))
  monsters[i].rotation.y = PI+.10*sin(time*.3+i)
  var ap := monster_animators[i]
  if ap.current_animation!="": ap.seek(fmod(time,ap.current_animation_length),true)


func blink_at(time: float,times: Array) -> float:
 for start in times:
  var progress: float = (time-float(start))/float(farewell_acting.blink_duration)
  if progress>=0 and progress<=1:return sin(progress*PI)
 return 0.0

func rupture_phase(time: float) -> float:
 return clampf((time-98)/9,0,1) if time>=98 and time<107 else 0.0

func landscape_height(x: float,z: float) -> float:
 return smoothstep(42,100,Vector2(x,z).length())*(4+sin(x*.039)*4+cos(z*.046)*3)

func highland_height(x: float,z: float) -> float:
 var ridge := -168+sin(x*.017)*22+sin(x*.041)*8
 var crest := 44+sin(x*.024)*19+cos(x*.051)*13
 var envelope := exp(-pow((z-ridge)/47,2))
 var foothill := sin(x*.061+z*.032)*4+cos(z*.071)*3
 return 3+envelope*(crest+foothill)

func highlands(parent: Node3D) -> void:
 var tool := SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 for z in range(-280,-79,8):
  for x in range(-260,261,8):
   var a := Vector3(x,highland_height(x,z),z)
   var b := Vector3(x+8,highland_height(x+8,z),z)
   var c := Vector3(x,highland_height(x,z+8),z+8)
   var d := Vector3(x+8,highland_height(x+8,z+8),z+8)
   var snow := smoothstep(43,61,(a.y+b.y+c.y+d.y)*.25)
   var color := Color("607789").lerp(Color("c3c7c3"),snow*.65)
   Geo.triangle(tool,a,b,c,color)
   Geo.triangle(tool,b,d,c,color)
 var mountain := Geo.mesh(parent,tool.commit(),Vector3.ZERO,Color.WHITE)
 var material := StandardMaterial3D.new()
 material.vertex_color_use_as_albedo = true
 material.albedo_color = Color("607789")
 material.roughness = .96
 mountain.material_override = material

func backdrop(parent: Node3D,color: Color) -> void:
 # Extend well beyond every cinematic frustum; no miniature platform edges.
 var terrain := SurfaceTool.new()
 terrain.begin(Mesh.PRIMITIVE_TRIANGLES)
 for z in range(-360,361,20):
  for x in range(-360,361,20):
   var a := Vector3(x,landscape_height(x,z)-.05,z)
   var b := Vector3(x+20,landscape_height(x+20,z)-.05,z)
   var c := Vector3(x,landscape_height(x,z+20)-.05,z+20)
   var d := Vector3(x+20,landscape_height(x+20,z+20)-.05,z+20)
   Geo.triangle(terrain,a,b,c)
   Geo.triangle(terrain,b,d,c)
 Geo.mesh(parent,terrain.commit(),Vector3.ZERO,color)
 for i in 60:
  var angle := TAU*i/60
  var radius := 55+float(i%7)*12
  var x := cos(angle)*radius
  var z := sin(angle)*radius-20
  var y := landscape_height(x,z)
  Geo.cylinder(parent,Vector3(x,y+3,z),.25,6,Color("394546"),.6,7)
  for level in 3:
   Geo.cylinder(parent,Vector3(x,y+4.5+level*1.3,z),2.4-level*.45,4.8-level*.6,color.lightened(.06+level*.02),0,9)
 for i in 8:
  Geo.faceted(parent,Vector3(-140+i*40,12,-190+sin(i)*15),Vector3(28,25+float(i%3)*12,30),Color("415b6b"),i%3)
