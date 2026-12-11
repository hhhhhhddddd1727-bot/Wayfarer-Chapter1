extends Node3D
class_name CombatVFX
const Geo = preload("res://scripts/visuals/geo.gd")
const RIBBON_LIFE := 0.12
const MAX_SAMPLES := 12
const COLORS := [Color("81ead9"),Color("ffd58b"),Color("d3b3ff")]
var player: CharacterBody3D
var slots: Array[Dictionary] = []
var trail: MeshInstance3D
var arc: MeshInstance3D
var shockwave: MeshInstance3D
var samples: Array[Vector3] = []
var bases: Array[Vector3] = []
var ages: Array[float] = []
var swing_id := -1
var spawned := 0
var wave_time := 0.0
var tint := Color.WHITE
var heavy := false

func effect_mesh() -> MeshInstance3D:
 var node := MeshInstance3D.new()
 add_child(node)
 var material := StandardMaterial3D.new()
 material.vertex_color_use_as_albedo = true
 material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 material.cull_mode = BaseMaterial3D.CULL_DISABLED
 material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 material.disable_receive_shadows = true
 material.no_depth_test = false
 node.material_override = material
 node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.hide()
 return node

func _ready() -> void:
 process_mode = Node.PROCESS_MODE_PAUSABLE
 add_to_group("combat_vfx")
 var spark := SphereMesh.new()
 spark.radius = 0.035
 spark.height = 0.07
 spark.radial_segments = 5
 spark.rings = 2
 for i in 12:
  var particle := CPUParticles3D.new()
  add_child(particle)
  particle.mesh = spark
  particle.amount = 8
  particle.one_shot = true
  particle.lifetime = 0.32
  particle.explosiveness = 1
  particle.direction = Vector3.UP
  particle.spread = 100
  particle.gravity = Vector3(0,-5,0)
  particle.initial_velocity_min = 1.4
  particle.initial_velocity_max = 3.8
  particle.scale_amount_min = 0.4
  particle.scale_amount_max = 1.0
  particle.emitting = false
  particle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  slots.append({"node":particle,"remaining":0.0})
 trail = effect_mesh()
 arc = effect_mesh()
 shockwave = effect_mesh()

func clear_effects() -> void:
 for slot in slots:
  slot.node.emitting = false
  slot.remaining = 0
 samples.clear()
 bases.clear()
 ages.clear()
 wave_time = 0
 trail.hide()
 arc.hide()
 shockwave.hide()

func live_count() -> int:
 var count := 0
 for slot in slots:
  if slot.remaining>0: count += 1
 return count

func play(kind: String, at: Vector3, strong: bool = false) -> void:
 if kind in ["swing","heavy","hurt","exhausted"]: return
 if Preferences.values.quality=="Low" and kind=="footstep": return
 if kind=="impact" and strong:
  wave_time = 0.32
  var ground_y := at.y-0.95
  var world := get_parent().get_node_or_null("Courtyard")
  if world and world.has_method("height_at"): ground_y = world.height_at(at.x,at.z)+0.045
  shockwave.global_position = Vector3(at.x,ground_y,at.z)
 for slot in slots:
  if slot.remaining>0: continue
  var node: CPUParticles3D = slot.node
  node.global_position = at+Vector3.UP*0.05
  node.amount = 4 if Preferences.values.quality=="Low" else 14 if strong else 8
  node.lifetime = 0.38 if strong else 0.28
  node.initial_velocity_max = 4.8 if strong else 3.0
  var color := Color("debd85")
  if kind in ["impact","death"]: color = Color("ffc879") if strong else tint
  elif kind=="heal": color = Color("86d2b5")
  elif kind=="stagger": color = Color("c7a4e5")
  node.material_override = Geo.mat(color,0.65 if kind in ["impact","stagger","heal"] else 0.0)
  node.restart()
  node.emitting = true
  slot.remaining = 0.48
  spawned += 1
  return

func vertex(st: SurfaceTool, at: Vector3, alpha: float) -> void:
 st.set_color(Color(tint.r,tint.g,tint.b,alpha))
 st.add_vertex(at)

func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, old_alpha: float, new_alpha: float) -> void:
 vertex(st,a,old_alpha)
 vertex(st,b,old_alpha)
 vertex(st,c,new_alpha)
 vertex(st,a,old_alpha)
 vertex(st,c,new_alpha)
 vertex(st,d,new_alpha)

func rebuild_ribbons() -> void:
 if samples.size()<2:
  trail.hide()
  arc.hide()
  return
 var ribbon := SurfaceTool.new()
 var edge := SurfaceTool.new()
 ribbon.begin(Mesh.PRIMITIVE_TRIANGLES)
 edge.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in samples.size()-1:
  var old_alpha := clampf(1-ages[i]/RIBBON_LIFE,0,1)
  var new_alpha := clampf(1-ages[i+1]/RIBBON_LIFE,0,1)
  quad(ribbon,bases[i],samples[i],samples[i+1],bases[i+1],old_alpha*0.22,new_alpha*0.35)
  var a := bases[i].lerp(samples[i],0.84)
  var b := bases[i].lerp(samples[i],1.035)
  var c := bases[i+1].lerp(samples[i+1],1.035)
  var d := bases[i+1].lerp(samples[i+1],0.84)
  quad(edge,a,b,c,d,old_alpha*0.65,new_alpha*0.88)
 trail.mesh = ribbon.commit()
 arc.mesh = edge.commit()
 trail.show()
 arc.show()

func windup(points: PackedVector3Array, progress: float) -> void:
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var a := to_local(points[0])
 var b := to_local(points[1])
 var width := (b-a).normalized().cross(Vector3.RIGHT).normalized()*0.035
 if width.length_squared()<0.001: width = Vector3.RIGHT*0.035
 quad(st,a-width,a+width,b+width,b-width,0.3+progress*0.3,0.4+progress*0.4)
 arc.mesh = st.commit()
 arc.show()

func update_wave(delta: float) -> void:
 wave_time = maxf(0,wave_time-delta)
 shockwave.visible = wave_time>0
 if wave_time<=0: return
 var progress := 1-wave_time/0.32
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var saved_tint := tint
 tint = Color("ffdda6")
 var radius := 0.2+progress*1.45
 for i in 32:
  var a := Vector3(cos(i*TAU/32),0,sin(i*TAU/32))
  var b := Vector3(cos((i+1)*TAU/32),0,sin((i+1)*TAU/32))
  quad(st,a*(radius-0.07),a*radius,b*radius,b*(radius-0.07),(1-progress)*0.5,(1-progress)*0.5)
 shockwave.mesh = st.commit()
 tint = saved_tint

func _process(delta: float) -> void:
 for slot in slots:
  slot.remaining = maxf(0,float(slot.remaining)-delta)
  if slot.remaining<=0: slot.node.emitting = false
 update_wave(delta)
 for i in ages.size(): ages[i] += delta
 while not ages.is_empty() and (ages[0]>=RIBBON_LIFE or samples.size()>MAX_SAMPLES):
  ages.pop_front()
  samples.pop_front()
  bases.pop_front()
 if not is_instance_valid(player) or player.actions==null: return
 var attacking: bool = player.actions.state=="attack"
 var active: bool = attacking and player.actions.phase()=="active"
 if attacking and swing_id!=player.attack_serial:
  swing_id = player.attack_serial
  samples.clear()
  bases.clear()
  ages.clear()
  heavy = player.actions.kind=="heavy"
  tint = Color("ffc981") if heavy else COLORS[clampi(player.actions.combo-1,0,2)]
 var points: PackedVector3Array = player.visual.blade_points()
 if active:
  var tip := to_local(points[1])
  if samples.is_empty() or samples[-1].distance_squared_to(tip)>0.00001:
   samples.append(tip)
   bases.append(to_local(points[0]))
   ages.append(0.0)
 rebuild_ribbons()
 if attacking and heavy and player.actions.phase()=="startup":
  windup(points,clampf(player.actions.elapsed/float(player.actions.attack_data.startup),0,1))
