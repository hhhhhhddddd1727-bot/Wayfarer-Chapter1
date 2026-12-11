extends Node3D

const Geo = preload("res://scripts/visuals/geo.gd")
const LEAVES := [Color("99be47"),Color("77a649"),Color("4e9564"),Color("b2cd55"),Color("448478")]
const STONES := [Color("829698"),Color("a4adb0"),Color("a6a3ba"),Color("8d8fa6")]
const HOUSE_LOTS := [Vector3(-11,0,-4),Vector3(11,0,-9),Vector3(-3,0,-20)]
const PATHS := [
	[Vector2(0,27),Vector2(0,14),Vector2(1,5),Vector2(0,-6),Vector2(0,-15),Vector2(5,-27),Vector2(3,-39),Vector2(0,-52)],
	[Vector2(0,1),Vector2(-5,1),Vector2(-11,0)],
	[Vector2(0,-4),Vector2(6,-4),Vector2(11,-5)],
	[Vector2(0,-12),Vector2(-3,-16)],
	[Vector2(0,13),Vector2(10,13),Vector2(17,13)],
	[Vector2(3,-27),Vector2(-7,-29),Vector2(-12,-32),Vector2(-13,-43),Vector2(-16,-51)],
	[Vector2(0,-52),Vector2(7,-51),Vector2(12,-52),Vector2(23,-52)],
	[Vector2(23,-52),Vector2(29,-47),Vector2(29,-41),Vector2(7,-37)]]
const PATH_WIDTHS := [2.8,2.2,2.2,2.0,1.8,1.35,1.65,1.2]
var rng := RandomNumberGenerator.new()
var environment: Environment
var grass_count: int = 0
var ground_material: ShaderMaterial
const NORTH_EDGE := -180.0
var cached_routes: Array = []

func routes() -> Array:
	if cached_routes.is_empty():
		cached_routes = PATHS.duplicate()
		for route in AdventureContent.data().paths:
			var points: Array[Vector2] = []
			for at in route: points.append(Vector2(at[0],at[1]))
			cached_routes.append(points)
	return cached_routes

func route_width(index: int) -> float:
	return PATH_WIDTHS[index] if index<PATH_WIDTHS.size() else 2.0

func raw_height(x: float, z: float) -> float:
	var blend := smoothstep(18.0,35.0,Vector2(x,z+4).length())
	var original := blend*(1.3+sin(x*0.085)*1.6+sin(z*0.105)*1.1+sin(x*0.16+z*0.07)*0.65)
	var valley := smoothstep(68,92,-z)
	var hills := 3.0+sin(x*0.052)*2.4+cos(z*0.05)*2.0
	var height := lerpf(original,hills,valley)
	# Leave the old map unchanged; sculpt a shallow stream only in the valley.
	var river := 1.0-smoothstep(2.6,5.0,absf(x-WorldExpansion.river_x(z)))
	if z < -72 and z > -176: height -= river*1.25*valley
	return height

func height_at(x: float, z: float) -> float:
	# Match the terrain's actual two-metre triangles, including plant roots.
	var gx := floorf(x/2.0)*2.0
	var gz := floorf(z/2.0)*2.0
	var fx := (x-gx)/2.0
	var fz := (z-gz)/2.0
	var a := raw_height(gx,gz)
	var b := raw_height(gx+2,gz)
	var c := raw_height(gx,gz+2)
	var d := raw_height(gx+2,gz+2)
	return a+(b-a)*fx+(c-a)*fz if fx+fz<=1 else d+(c-d)*(1-fx)+(b-d)*(1-fz)

func point(x: float, z: float, offset: float = 0.0) -> Vector3:
	return Vector3(x,height_at(x,z)+offset,z)

func _ready() -> void:
	rng.seed = 29107
	build_terrain()
	build_paths()
	build_building(HOUSE_LOTS[0],"The Fox & Fern",7.0,6.0,Color("b5685b"),0)
	build_building(HOUSE_LOTS[1],"Emberforge",6.0,6.0,Color("4c7c8c"),1)
	build_building(HOUSE_LOTS[2],"Moonleaf Cottage",5.5,5.0,Color("548b7b"),2)
	build_village_props()
	build_forest()
	WorldExpansion.build(self)
	build_vegetation()
	build_landmarks()
	build_world_boundary()
	build_lighting()
	StaticVisualBatch.build(self)
	Preferences.apply_world(self)

func build_terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Backing landscape extends behind the impassable, visible cliff perimeter.
	for z in range(-224,112,2):
		for x in range(-112,112,2):
			var a := point(x,z)
			var b := point(x+2,z)
			var c := point(x,z+2)
			var d := point(x+2,z+2)
			var tint := Color.WHITE * rng.randf_range(0.94,1.05)
			Geo.triangle(st,a,b,c,tint)
			Geo.triangle(st,b,d,c,tint)
	var terrain := MeshInstance3D.new()
	terrain.mesh = st.commit()
	var ground := ShaderMaterial.new()
	ground.shader = preload("res://assets/ground.gdshader")
	ground_material = ground
	terrain.material_override = ground
	add_child(terrain)
	terrain.create_trimesh_collision()
	var terrain_body := terrain.get_child(0) as StaticBody3D
	terrain_body.collision_layer = EnvironmentCollision.WORLD
	terrain_body.collision_mask = EnvironmentCollision.ACTORS
	terrain_body.add_to_group("solid_terrain")
	terrain_body.add_to_group("navigation_floor")
	var terrace := Node3D.new()
	add_child(terrace)
	terrace.position = point(17,9)
	Geo.box(terrace,Vector3(0,0.7,0),Vector3(6,1.4,4),STONES[1],true)
	for i in 6:
		Geo.box(terrace,Vector3(0,0.12*(i+1),4.0-i*0.45),Vector3(3,0.24*(i+1),0.5),STONES[1],true)
	EnvironmentCollision.convex(Geo.faceted(terrace,Vector3(0,2.2,0),Vector3(0.6,1.0,0.6),Color("71c5bd")),"rock")

func path_line(points: Array[Vector2], width: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(points.size()-1):
		var from := points[index]
		var to := points[index+1]
		var side := (to-from).orthogonal().normalized()*width*0.5
		var steps := ceili(from.distance_to(to))
		for step in steps:
			var p := from.lerp(to,float(step)/steps)
			var q := from.lerp(to,float(step+1)/steps)
			var a := point(p.x+side.x,p.y+side.y,0.045)
			var b := point(p.x-side.x,p.y-side.y,0.045)
			var c := point(q.x+side.x,q.y+side.y,0.045)
			var d := point(q.x-side.x,q.y-side.y,0.045)
			var color := Color("b69a6b")*rng.randf_range(0.97,1.04)
			Geo.triangle(st,a,b,c,color)
			Geo.triangle(st,b,d,c,color)
	var instance := MeshInstance3D.new()
	instance.mesh = st.commit()
	var material := Geo.mat(Color.WHITE).duplicate() as StandardMaterial3D
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	instance.material_override = material
	add_child(instance)

func build_paths() -> void:
	var segments: Array[Vector4] = []
	var widths := PackedFloat32Array()
	var all_routes := routes()
	for index in all_routes.size():
		var route: Array = all_routes[index]
		for i in route.size()-1:
			segments.append(Vector4(route[i].x,route[i].y,route[i+1].x,route[i+1].y))
			widths.append(route_width(index))
	var count := segments.size()
	while segments.size()<64:
		segments.append(Vector4.ZERO)
		widths.append(0)
	ground_material.set_shader_parameter("path_segments",segments)
	ground_material.set_shader_parameter("path_widths",widths)
	ground_material.set_shader_parameter("path_count",count)
	ground_material.set_shader_parameter("lots",[Vector4(-11,-4,3.7,3.2),Vector4(11,-9,3.2,3.2),Vector4(-3,-20,2.95,2.7)])

func build_building(at: Vector3, title: String, width: float, depth: float, roof_color: Color, variant: int) -> void:
	var root := Node3D.new()
	root.name = title.replace(" ","")
	add_child(root)
	root.position = at
	var wood := Color("654335")
	var plaster := Color("edd6a4") if variant!=1 else Color("c7bbb0")
	Geo.box(root,Vector3(0,0.2,0),Vector3(width+0.4,0.4,depth+0.4),Color("929392"),true)
	Geo.box(root,Vector3(0,1.7,0),Vector3(width,3.0,depth),plaster,true,"house")
	Geo.roof(root,width+1.0,depth+1.0,3.15,5.2 if variant==0 else 4.7,roof_color)
	for x in [-width/2,width/2,0.0]:
		Geo.box(root,Vector3(x,1.8,depth/2+0.04),Vector3(0.18,3.0,0.2),wood)
	for y in [0.45,2.9]:
		Geo.box(root,Vector3(0,y,depth/2+0.06),Vector3(width,0.18,0.18),wood)
	for side in [-1.0,1.0]:
		Geo.beam(root,Vector3(side*(width+0.9)/2,3.17,(depth+1.02)/2),Vector3(0,5.22 if variant==0 else 4.72,(depth+1.02)/2),0.09,wood)
		Geo.box(root,Vector3(side*width*0.30,1.9,depth/2+0.12),Vector3(1.15,1.0,0.16),wood)
		Geo.box(root,Vector3(side*width*0.30,1.9,depth/2+0.22),Vector3(0.9,0.75,0.10),Color("ffd58a"))
		Geo.box(root,Vector3(side*width*0.30,1.9,depth/2+0.3),Vector3(0.08,0.8,0.1),wood)
		Geo.box(root,Vector3(side*width*0.30,1.9,depth/2+0.3),Vector3(1,0.08,0.1),wood)
		Geo.box(root,Vector3(side*width*0.30,1.2,depth/2+0.32),Vector3(1.3,0.28,0.4),Color("996440"))
		for j in 5:
			Geo.faceted(root,Vector3(side*width*0.30-0.5+j*0.25,1.45,depth/2+0.35),Vector3(0.13,0.16,0.13),Color("df9d9a"),j%3)
	Geo.box(root,Vector3(0,1.2,depth/2+0.12),Vector3(1.25,2,0.18),wood,true,"door")
	for x in [-0.45,-0.15,0.15,0.45]:
		Geo.box(root,Vector3(x,1.2,depth/2+0.23),Vector3(0.23,1.8,0.05),Color("a37043"))
	Geo.faceted(root,Vector3(0.38,1.25,depth/2+0.3),Vector3(0.08,0.08,0.08),Color("e5bd61"))
	Geo.box(root,Vector3(0,0.18,depth/2+0.7),Vector3(1.8,0.36,1.2),STONES[1],true)
	for side in [-1.0,1.0]:
		for row in 5:
			var t := float(row)/5.0
			var x: float = side*(width+1)*0.5*(1.0-t)
			var y := lerpf(3.15,5.2 if variant==0 else 4.7,t)+0.06
			Geo.box(root,Vector3(x,y,0),Vector3(0.06,0.065,depth+1.05),roof_color.darkened(0.15))
	Geo.box(root,Vector3(width*0.3,4.1,-depth*0.2),Vector3(0.75,2.4,0.8),Color("aa9e93"),true)
	for i in 6:
		Geo.box(root,Vector3(width*0.3,3.2+i*0.36,-depth*0.2),Vector3(0.84,0.08,0.9),Color("7e797c"))
	Geo.box(root,Vector3(0,2.95,depth/2+0.22),Vector3(3.7,0.38,0.12),wood)
	label_at(title,Vector3(0,2.95,depth/2+0.295),26,root)
	lantern(at+Vector3(-width/2-0.3,1.9,depth/2+0.3),false)
	if variant==1:
		Geo.box(root,Vector3(width/2+1.3,0.4,1),Vector3(1.4,0.8,1.2),Color("606371"),true)
		Geo.box(root,Vector3(width/2+1.3,0.95,1),Vector3(1.9,0.35,0.7),Color("4f5364"))
	if variant==2:
		for i in 3:
			mushroom(at+Vector3(width/2+0.5+i*0.35,0,1.3),0.35,Color("ce7caf"))

func tree(at: Vector3, scale_value: float, pine: bool, color: Color) -> void:
	var root := Node3D.new()
	add_child(root)
	root.position = at
	root.scale = Vector3.ONE*scale_value
	root.rotation.y = rng.randf_range(0,TAU)
	var trunk := Color("7b5943")
	EnvironmentCollision.cylinder(Geo.beam(root,Vector3.ZERO,Vector3(0.2,4.6,0),0.22,trunk),"tree")
	if pine:
		for i in 4:
			Geo.cylinder(root,Vector3(0.15,2.5+i*1.0,0),1.9-i*0.35,2.1,color.lightened(i*0.025),0.0,7)
			for j in 3:
				var angle := TAU*float(j)/3.0+i*1.1
				EnvironmentCollision.cylinder(Geo.beam(root,Vector3(0,1.8+i,0),Vector3(cos(angle)*(1.9-i*0.3),1.65+i,sin(angle)*(1.9-i*0.3)),0.07,trunk),"branch")
	else:
		for i in 5:
			var angle := TAU*float(i)/5
			var tip := Vector3(cos(angle)*1.2,3.5+rng.randf()*1.1,sin(angle)*1.2)
			EnvironmentCollision.cylinder(Geo.beam(root,Vector3(0.1,2.1,0),tip,0.11,trunk),"branch")
			Geo.faceted(root,tip+Vector3(0,0.8,0),Vector3(1.65,1.35,1.5),color.lightened(rng.randf_range(0,0.09)),i%3)
		Geo.faceted(root,Vector3(0,5.4,0),Vector3(1.4,1.2,1.4),color,2)

func build_forest() -> void:
	for i in 74:
		var x := rng.randf_range(-54,54)
		var z := rng.randf_range(-63,43)
		if absf(x)<8 or Vector2(x,z+5).length()<20 or (z < -28 and x > -21 and x < 36):
			continue
		tree(point(x,z),rng.randf_range(0.85,1.5),i%3==0,LEAVES[i%LEAVES.size()])
	for data in [Vector3(-20,0,4),Vector3(22,0,1),Vector3(-16,0,-16),Vector3(17,0,-22),Vector3(-9,0,17),Vector3(12,0,22)]:
		tree(point(data.x,data.z),1.1,false,LEAVES[3])

func build_village_props() -> void:
	for data in [Vector3(-6,0,6),Vector3(6,0,-3),Vector3(4,0,-17),Vector3(-2,0,20),Vector3(4,0,-31)]:
		lantern(point(data.x,data.z),true)
	for side in [-1.0,1.0]:
		for i in 7:
			var at := point(side*(7+i*1.0),11+i*0.10)
			Geo.box(self,at+Vector3(0,0.65,0),Vector3(0.14,1.3,0.15),Color("8c6747"),true,"fence")
			if i<6:
				for y in [0.45,0.95]:
					EnvironmentCollision.cylinder(Geo.beam(self,at+Vector3(0,y,0),point(side*(8+i),11+(i+1)*0.10,y),0.055,Color("b58b57")),"fence")
	for at in [Vector3(-15,0,0),Vector3(-14,0,1),Vector3(14.5,0,-4),Vector3(7.5,0,-5)]:
		barrel(at)
	for at in [Vector3(15,0,-13),Vector3(16,0,-12),Vector3(-7,0,-21)]:
		crate(at)
	EnvironmentCollision.cylinder(Geo.cylinder(self,Vector3(-5,0.45,-9),1.2,0.9,STONES[0],1.0,12),"well")
	Geo.cylinder(self,Vector3(-5,0.85,-9),1.2,0.15,STONES[1],1.0,12)
	Geo.cylinder(self,Vector3(-5,0.94,-9),0.90,0.05,Color("476b89"),1.0,12)
	for x in [-6.3,-3.7]:
		Geo.box(self,Vector3(x,1.6,-9),Vector3(0.15,3.2,0.18),Color("70523c"),true)
	var wellroof := Node3D.new()
	add_child(wellroof)
	wellroof.position = Vector3(-5,0,-9)
	Geo.roof(wellroof,3.2,2.3,3,3.8,Color("678d91"))
	for i in 9:
		var at := Vector3(-8+i*2.0,3.1+sin(float(i)/8*PI)*0.7,2)
		Geo.cylinder(self,at,0.17,0.5,[Color("d7998e"),Color("e5c96c"),Color("7dbeb0")][i%3],0.0,3).rotation.z = PI
	Geo.beam(self,Vector3(-8,3.1,2),Vector3(8,3.1,2),0.018,Color("796650"))
	var sign_root := Node3D.new()
	sign_root.name = "VillageSign"
	add_child(sign_root)
	sign_root.position = Vector3(3,0,15)
	Geo.box(sign_root,Vector3(0,0.8,0),Vector3(0.15,1.6,0.15),Color("7d5940"),true,"prop")
	Geo.box(sign_root,Vector3(0,1.7,0),Vector3(2.7,0.65,0.16),Color("7d5940"),true,"prop")
	label_at("FERNHOLLOW",Vector3(0,1.72,0.095),24,sign_root)

func barrel(at: Vector3) -> void:
	EnvironmentCollision.cylinder(Geo.cylinder(self,at+Vector3(0,0.52,0),0.46,1.04,Color("ad7849"),0.92,10),"barrel")
	for y in [0.18,0.8]:
		Geo.cylinder(self,at+Vector3(0,y,0),0.46,0.08,Color("5c696b"),1.0,10)
	Geo.cylinder(self,at+Vector3(0,1.03,0),0.41,0.035,Color("cd9a60"),1.0,10)

func crate(at: Vector3) -> void:
	Geo.box(self,at+Vector3(0,0.45,0),Vector3(0.9,0.9,0.9),Color("aa8051"),true,"crate")
	for y in [0.12,0.8]:
		Geo.box(self,at+Vector3(0,y,0.46),Vector3(1,0.09,0.06),Color("614b36"))
	Geo.beam(self,at+Vector3(-0.4,0.1,0.49),at+Vector3(0.4,0.85,0.49),0.04,Color("614b36"))

func lantern(at: Vector3, pole: bool) -> void:
	var p := at
	if pole:
		Geo.box(self,p+Vector3(0,1.15,0),Vector3(0.13,2.3,0.13),Color("62503d"),true,"prop")
		p.y += 2.3
	Geo.box(self,p,Vector3(0.28,0.38,0.28),Color("f4cb82"))
	Geo.cylinder(self,p+Vector3(0,0.29,0),0.28,0.25,Color("5f6064"),0.0,5)
	Geo.box(self,p-Vector3(0,0.25,0),Vector3(0.4,0.08,0.4),Color("5f6064"))
	var light := OmniLight3D.new()
	add_child(light)
	light.position = p
	light.light_color = Color("ffbc72")
	light.light_energy = 0.7
	light.omni_range = 3
	light.shadow_enabled = false

func mushroom(at: Vector3, size: float, color: Color) -> void:
	Geo.cylinder(self,at+Vector3(0,size*0.5,0),size*0.16,size,Color("f1d0b5"))
	Geo.faceted(self,at+Vector3(0,size,0),Vector3(size*0.8,size*0.35,size*0.8),color,2)

func build_vegetation() -> void:
	var grass_st := SurfaceTool.new()
	grass_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var angle := float(i)*2.4
		var side := Vector3(cos(angle),0,sin(angle))*0.033
		var bend := Vector3(-sin(angle),0,cos(angle))*0.11
		var middle := bend*0.4+Vector3.UP*(0.15+i%2*0.025)
		var tip := bend+Vector3.UP*(0.29+i%3*0.04)
		for triangle in [[-side,side,middle+side*0.55],[-side,middle+side*0.55,middle-side*0.55],[middle-side*0.55,middle+side*0.55,tip]]:
			for v in triangle:
				grass_st.set_normal((Vector3.UP+Vector3(cos(angle),0,sin(angle))*0.22).normalized())
				grass_st.set_uv(Vector2(0,clampf(v.y/tip.y,0,1)))
				grass_st.set_color(Color.WHITE)
				grass_st.add_vertex(v)
	var chunks: Dictionary = {}
	var noise := FastNoiseLite.new()
	noise.seed = 1987
	noise.frequency = 0.10
	var clearings: Array[Vector3] = []
	for tree_body in get_tree().get_nodes_in_group("solid_tree"):
		# Restrict to this world (the menu and tests can coexist in one tree).
		if is_ancestor_of(tree_body):
			clearings.append(tree_body.global_position-Vector3.UP*tree_body.get_child(0).shape.height*0.5)
	for i in 135000:
		var x := rng.randf_range(-53,53)
		var z := rng.randf_range(-174,40)
		if near_path(x,z) or near_house(x,z) or (z < -28 and z > -66 and x > -21 and x < 36) or WorldExpansion.reserved(x,z):
			continue
		if rng.randf()>clampf(0.74+noise.get_noise_2d(x,z)*0.5,0.22,1.0):
			continue
		var cleared := false
		for center in clearings:
			if Vector2(x-center.x,z-center.z).length()<0.65+rng.randf()*0.15:
				cleared = true
				break
		if cleared:
			continue
		var key := Vector2i(floori(x/16),floori(z/16))
		if not chunks.has(key):
			chunks[key] = {"transforms":[],"colors":[]}
		var scale_value := rng.randf_range(0.65,1.3)
		var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(scale_value,rng.randf_range(0.65,1.3),scale_value))
		chunks[key].transforms.append(Transform3D(basis,point(x,z,-0.025)))
		chunks[key].colors.append(Color(1.0,rng.randf_range(0.95,1.04),rng.randf_range(0.86,1.03))*rng.randf_range(0.88,1.08))
	var grass_mesh := grass_st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/grass.gdshader")
	for data in chunks.values():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = grass_mesh
		mm.instance_count = data.transforms.size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,data.transforms[i])
			mm.set_instance_color(i,data.colors[i])
		var patch := MultiMeshInstance3D.new()
		patch.multimesh = mm
		patch.material_override = mat
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		patch.add_to_group("grass_chunks")
		add_child(patch)
		grass_count += mm.instance_count
	var stems := SurfaceTool.new()
	stems.begin(Mesh.PRIMITIVE_TRIANGLES)
	for flower_color in [Color("eacd67"),Color("c986bc"),Color("b8ded5"),Color("759fc7")]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 110:
			var x := rng.randf_range(-37,37)
			var z := rng.randf_range(-52,30)
			if near_path(x,z) or near_house(x,z) or (z < -28 and x > -21 and x < 36):
				continue
			var at := point(x,z,0.35)
			# Root the flowers in the same triangle-exact terrain as the grass.
			var base := point(x,z,-0.01)
			for side in [Vector3(0.015,0,0),Vector3(0,0,0.015)]:
				Geo.triangle(stems,base-side,at-side,at+side)
				Geo.triangle(stems,base-side,at+side,base+side)
				Geo.triangle(stems,at+side,at-side,base-side)
				Geo.triangle(stems,base+side,at+side,base-side)
			for petal in 5:
				var angle := petal*TAU/5
				var tip := at+Vector3(cos(angle),0.04,sin(angle))*0.2
				Geo.triangle(st,at,tip+Vector3(-0.07,0,0.04),tip+Vector3(0.07,0,-0.04))
		var m := Geo.mesh(self,st.commit(),Vector3.ZERO,flower_color)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Geo.mesh(self,stems.commit(),Vector3.ZERO,Color("476941")).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 40:
		var x := rng.randf_range(-35,35)
		var z := rng.randf_range(-55,30)
		if near_path(x,z) or near_house(x,z) or (z < -28 and x > -21 and x < 36):
			continue
		Geo.faceted(self,point(x,z,0.4),Vector3(0.8,0.7,0.8),LEAVES[i%5],i%3)
		if i%2==0:
			mushroom(point(x+0.8,z),rng.randf_range(0.3,0.65),Color("c877aa"))
	for i in 38:
		var x := rng.randf_range(-38,38)
		var z := rng.randf_range(-61,30)
		if near_path(x,z) or near_house(x,z) or (z < -28 and x > -21 and x < 36):
			continue
		EnvironmentCollision.convex(Geo.faceted(self,point(x,z,0.35),Vector3(1.0,0.8,0.8)*rng.randf_range(0.4,1.3),STONES[i%4],i%3),"rock")

func near_house(x: float, z: float) -> bool:
	for at in HOUSE_LOTS:
		if absf(x-at.x)<5.0 and absf(z-at.z)<4.2:
			return true
	return false

func near_path(x: float, z: float) -> bool:
	var p := Vector2(x,z)
	var all_routes := routes()
	for index in all_routes.size():
		var route: Array = all_routes[index]
		for i in route.size()-1:
			var closest := Geometry2D.get_closest_point_to_segment(p,route[i],route[i+1])
			if p.distance_to(closest)<route_width(index)*0.5+0.18:
				return true
	return false

func build_landmarks() -> void:
	for side in [-1.0,1.0]:
		for i in 12:
			var at := Vector3(side*(48+rng.randf()*10),4,-64+i*9)
			EnvironmentCollision.convex(Geo.faceted(self,at,Vector3(10,rng.randf_range(8,16),9),STONES[i%4],i%3),"cliff")
			EnvironmentCollision.convex(Geo.faceted(self,at+Vector3(0,8,0),Vector3(9,2.5,9),Color("708c65"),i%3),"cliff")
	for i in 9:
		Geo.faceted(self,Vector3(-120+i*30,8,-228-rng.randf()*20),Vector3(25,19+i%3*5,23),Color("849db5").lightened(i%2*0.05),i%3)
	var shrine := Node3D.new()
	add_child(shrine)
	shrine.position = point(0,-52)
	for x in [-2.2,2.2]:
		Geo.box(shrine,Vector3(x,2.1,0),Vector3(0.8,4.2,0.9),STONES[1],true)
		Geo.box(shrine,Vector3(x,0.2,0),Vector3(1.3,0.4,1.4),STONES[0])
	Geo.box(shrine,Vector3(0,4.4,0),Vector3(5.2,0.7,1.1),STONES[1],true)
	EnvironmentCollision.convex(Geo.faceted(shrine,Vector3(0,2.6,0),Vector3(0.6,1.0,0.35),Color("72cfd0")),"rock")
	label_at("THE WINDWARD SHRINE",Vector3(0,4.4,0.565),28,shrine)

func build_world_boundary() -> void:
	# Overlapping convex cliff meshes have the same silhouettes as their physics.
	# No invisible wall at the old terrain edge; every side ends in dressed rock.
	var perimeter: Array[Vector2] = []
	for x in range(-62,63,6):
		perimeter.append(Vector2(x,NORTH_EDGE))
		perimeter.append(Vector2(x,64))
	for z in range(int(NORTH_EDGE)+6,64,6):
		perimeter.append(Vector2(-64,z))
		perimeter.append(Vector2(64,z))
	for i in perimeter.size():
		var p := perimeter[i]
		var side := absf(p.x)>63
		var dimensions := Vector3(8,12+i%4,8)
		var cliff := Geo.faceted(self,point(p.x,p.y,6),dimensions,STONES[i%4],i%3)
		EnvironmentCollision.convex(cliff,"boundary")
		Geo.faceted(self,point(p.x,p.y,16+i%3),Vector3(6,3,6),LEAVES[(i+2)%5].darkened(0.23),i%3)
		if i%3==0:
			var base := p+Vector2(-signf(p.x)*8 if side else 0,0 if side else -signf(p.y)*8)
			Geo.faceted(self,point(base.x,base.y,0.6),Vector3(1.3,1.1,1.2),LEAVES[i%5],i%3)

func build_lighting() -> void:
	var holder := WorldEnvironment.new()
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("327cb1")
	sky_mat.sky_horizon_color = Color("8dbfd7")
	sky_mat.ground_horizon_color = Color("c5cec1")
	sky_mat.ground_bottom_color = Color("7f9990")
	sky_mat.sun_angle_max = 12
	sky.sky_material = sky_mat
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("a8c9d7")
	environment.ambient_light_energy = 0.36
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.0
	environment.fog_enabled = true
	environment.fog_light_color = Color("b3c9cf")
	environment.fog_density = 0.0018
	environment.fog_sky_affect = 0.18
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		environment.ssao_enabled = true
		environment.ssao_radius = 0.75
		environment.ssao_intensity = 1.1
		environment.glow_enabled = true
		environment.glow_intensity = 0.18
		environment.glow_hdr_threshold = 1.6
	holder.environment = environment
	add_child(holder)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-32,0)
	sun.light_color = Color("ffe3b9")
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	sun.light_angular_distance = 1.2
	sun.directional_shadow_max_distance = 75
	add_child(sun)

func label_at(text: String, at: Vector3, size: int = 26, mount: Node3D = null) -> Label3D:
	var label := LocalizedWorldLabel.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.007
	label.modulate = Color("fff0d3")
	label.outline_modulate = Color("493e41")
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.double_sided = false
	label.add_to_group("fixed_world_text")
	(mount if mount!=null else self).add_child(label)
	label.position = at
	return label
