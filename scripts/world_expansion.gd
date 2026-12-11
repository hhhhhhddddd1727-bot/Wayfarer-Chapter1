extends RefCounted
class_name WorldExpansion
const Geo = preload("res://scripts/visuals/geo.gd")

static func river_x(z: float) -> float:
	return 21.0+sin(z*0.045)*4.0

static func reserved(x: float,z: float) -> bool:
	if z>=-68: return false
	if z<=-72 and z>=-174 and absf(x-river_x(z))<5: return true
	if absf(x+4)<7 and z<-98 and z>-116: return true
	if absf(x+30)<12 and z<-136 and z>-168: return true
	for entry in AdventureContent.data().objects:
		if Vector2(x-entry.at[0],z-entry.at[1]).length()<2.3: return true
	for entry in AdventureContent.data().pickups:
		if Vector2(x-entry.at[0],z-entry.at[1]).length()<1.5: return true
	return false

static func build(world: Node3D) -> void:
	build_tower(world)
	build_cave(world)
	build_river(world)
	build_camp(world)
	# Different stands frame clear routes and destinations; trunks have colliders.
	for i in 125:
		var x: float = world.rng.randf_range(-52,52)
		var z: float = world.rng.randf_range(-170,-67)
		if world.near_path(x,z) or reserved(x,z): continue
		world.tree(world.point(x,z),world.rng.randf_range(0.8,1.45),i%4==0,world.LEAVES[i%5])
	for at in [Vector2(-4,-77),Vector2(-1,-98),Vector2(-19,-128),Vector2(-14,-136),Vector2(30,-89.5)]:
		world.lantern(world.point(at.x,at.y),true)
	for landmark in AdventureContent.data().landmarks:
		if landmark.id in ["village","shrine"]: continue
		world.label_at(landmark.name.to_upper(),world.point(landmark.at[0],landmark.at[1],4),22)
	for i in 24:
		var x: float = world.rng.randf_range(-50,50)
		var z: float = world.rng.randf_range(-174,-70)
		if world.near_path(x,z) or reserved(x,z): continue
		EnvironmentCollision.convex(Geo.faceted(world,world.point(x,z,0.3),Vector3(1.0,0.8,1.2),world.STONES[i%4],i%3),"rock")

static func build_tower(world: Node3D) -> void:
	var tower := Node3D.new()
	tower.name = "WindwardWatchtower"
	world.add_child(tower)
	tower.position = world.point(-4,-109)
	for x in [-2.4,2.4]:
		for z in [-2.4,2.4]:
			Geo.box(tower,Vector3(x,3,z),Vector3(0.5,6,0.5),Color("655445"),true,"prop")
		Geo.beam(tower,Vector3(x,0,-2.4),Vector3(x,5,2.4),0.15,Color("8f7053"))
	Geo.box(tower,Vector3(0,4.88,0),Vector3(5.5,0.24,5.5),Color("ae8b5f"),true,"platform")
	for x in [-2.65,2.65]:
		for y in [5.6,6.2]:
			Geo.box(tower,Vector3(x,y,0),Vector3(0.16,0.15,5.5),Color("8f7053"),true,"fence")
	Geo.box(tower,Vector3(0,5.65,-2.65),Vector3(5.5,0.8,0.16),Color("8f7053"),true,"fence")
	Geo.roof(tower,6.4,6.4,7.1,8.8,Color("678b87"))
	# Walkable ascending ramp, dressed with treads; no teleport/ladder shortcut.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a: Vector3 = world.point(-5.5,-94,0.08)
	var b: Vector3 = world.point(-2.5,-94,0.08)
	var c: Vector3 = tower.position+Vector3(-1.5,5,2.75)
	var d: Vector3 = tower.position+Vector3(1.5,5,2.75)
	Geo.triangle(st,a,c,b,Color.WHITE)
	Geo.triangle(st,b,c,d,Color.WHITE)
	var ramp := Geo.mesh(world,st.commit(),Vector3.ZERO,Color("a58a61"))
	ramp.create_trimesh_collision()
	ramp.get_child(0).add_to_group("solid_terrain")
	for i in 24:
		var left := a.lerp(c,float(i)/23)
		var right := b.lerp(d,float(i)/23)
		Geo.beam(world,left+Vector3.UP*0.025,right+Vector3.UP*0.025,0.035,Color("c7a577"))
	for side in [-1,1]:
		var start := (a if side<0 else b)+Vector3.UP
		var end := (c if side<0 else d)+Vector3.UP
		EnvironmentCollision.cylinder(Geo.beam(world,start,end,0.07,Color("7f6148")),"fence")

static func build_cave(world: Node3D) -> void:
	var base: Vector3 = world.point(-30,-152)
	for side in [-1,1]:
		for i in 4:
			var at: Vector3 = world.point(-30+side*12,-140-i*7,4.5)
			EnvironmentCollision.convex(Geo.faceted(world,at,Vector3(4.5,7,5.4),Color("6a7c86"),i%3),"cliff")
	# A real covered cave, with an open southern entrance and a rock back wall.
	EnvironmentCollision.convex(Geo.faceted(world,base+Vector3(0,10,0),Vector3(14.5,5.4,15),Color("839a92"),1),"cliff")
	EnvironmentCollision.convex(Geo.faceted(world,world.point(-30,-170,5),Vector3(13,8,3.5),Color("667b83"),2),"cliff")
	for x in [-39,-21]:
		Geo.box(world,world.point(x,-140,2.5),Vector3(1.3,5,1.3),Color("a4b5aa"),true)
	Geo.box(world,world.point(-30,-140,5.2),Vector3(19,0.8,1.5),Color("a4b5aa"),true)
	# Three actual carved seasonal reliefs beside the entrance clue.
	for i in 3:
		var mural := Node3D.new()
		world.add_child(mural)
		mural.position = world.point(-35+i*4,-140.8,2.0)
		Geo.box(mural,Vector3.ZERO,Vector3(2.4,2,0.16),Color("7c9694"))
		var color: Color = [Color("a8c989"),Color("dfc678"),Color("d39b77")][i]
		if i==1:
			Geo.cylinder(mural,Vector3(0,0,0.15),0.5,0.12,color,1,12).rotation.x = PI/2
			for j in 8:
				var angle := j*TAU/8
				Geo.beam(mural,Vector3(cos(angle),sin(angle),0.2)*0.65,Vector3(cos(angle),sin(angle),0.2)*0.85,0.035,color)
		else:
			Geo.beam(mural,Vector3(0,-0.6,0.15),Vector3(0,0.6,0.15),0.04,color)
			for j in 3:
				var sign := 1 if j%2==0 else -1
				var center := Vector3(sign*0.30,-0.25+j*0.3,0.22)
				var leaves := SurfaceTool.new()
				leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
				Geo.triangle(leaves,center+Vector3(-0.32,0,0),center+Vector3(0,0.20,0),center+Vector3(0.32,0,0))
				Geo.triangle(leaves,center+Vector3(-0.32,0,0),center+Vector3(0.32,0,0),center+Vector3(0,-0.20,0))
				Geo.mesh(mural,leaves.commit(),Vector3.ZERO,color)
	for x in [-36,-24]:
		var light := OmniLight3D.new()
		world.add_child(light)
		light.position = world.point(x,-150,3)
		light.light_color = Color("5fc9ce")
		light.light_energy = 1.0
		light.omni_range = 12
		Geo.faceted(world,light.position,Vector3(0.3,0.8,0.3),Color("71d4c7"),1).material_override = Geo.mat(Color("71d4c7"),1.4)

static func build_river(world: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-174,-71,2):
		var x := river_x(z)
		var nx := river_x(z+2)
		var h: float = world.raw_height(x+4,z)-0.58
		var nh: float = world.raw_height(nx+4,z+2)-0.58
		var a := Vector3(x-3,h,z)
		var b := Vector3(x+3,h,z)
		var c := Vector3(nx-3,nh,z+2)
		var d := Vector3(nx+3,nh,z+2)
		Geo.triangle(st,a,b,c,Color.WHITE)
		Geo.triangle(st,b,d,c,Color.WHITE)
	var stream := MeshInstance3D.new()
	stream.name = "Silverrun"
	stream.mesh = st.commit()
	var water := ShaderMaterial.new()
	water.shader = preload("res://assets/stream.gdshader")
	stream.material_override = water
	world.add_child(stream)
	# Collision stays the shallow stream bed; water is a cheap single mesh.
	var x := river_x(-92)
	var h: float = maxf(world.height_at(x-5,-92),world.height_at(x+5,-92))+0.25
	for i in 22:
		Geo.box(world,Vector3(x-5.25+i*0.5,h,-92),Vector3(0.47,0.18,3.1),Color("a17e57"),true,"bridge")
	for z in [-93.5,-90.5]:
		for i in 5:
			Geo.box(world,Vector3(x-5+i*2.5,h+0.65,z),Vector3(0.15,1.4,0.15),Color("7b5c43"),true,"fence")
		EnvironmentCollision.cylinder(Geo.beam(world,Vector3(x-5,h+1.2,z),Vector3(x+5,h+1.2,z),0.06,Color("7b5c43")),"fence")
	# Low bank ramps meet the bridge deck without a >step-height lip.
	for side in [-1,1]:
		var ramps := SurfaceTool.new()
		ramps.begin(Mesh.PRIMITIVE_TRIANGLES)
		var a: Vector3 = world.point(x+side*8,-93.5,0.06)
		var b: Vector3 = world.point(x+side*8,-90.5,0.06)
		var c := Vector3(x+side*5.6,h+0.1,-93.5)
		var d := Vector3(x+side*5.6,h+0.1,-90.5)
		if side<0:
			Geo.triangle(ramps,a,c,b,Color.WHITE)
			Geo.triangle(ramps,b,c,d,Color.WHITE)
		else:
			Geo.triangle(ramps,a,b,c,Color.WHITE)
			Geo.triangle(ramps,b,d,c,Color.WHITE)
		var ramp := Geo.mesh(world,ramps.commit(),Vector3.ZERO,Color("a17e57"))
		ramp.create_trimesh_collision()
		ramp.get_child(0).add_to_group("solid_terrain")
	var hut := Node3D.new()
	world.add_child(hut)
	hut.position = world.point(38,-90)
	for offset in [Vector3(-2,1,0),Vector3(2,1,0)]: Geo.box(hut,offset,Vector3(0.2,2,0.2),Color("866343"),true)
	Geo.roof(hut,5,4,2,3.3,Color("749695"))
	for i in 9:
		var z := -78-i*10
		var bank_x := river_x(z)-3.8
		for j in 3: Geo.cylinder(world,world.point(bank_x+j*0.25,z,0.55),0.018,1.1,Color("89a359"),1,5)
	# Stillwater reflects the clue's leaning birch, not the flowing Silverrun.
	Geo.cylinder(world,world.point(-44,-105,-0.015),2.8,0.035,Color("70aaa6"),1,32)
	var birch := Node3D.new()
	world.add_child(birch)
	birch.position = world.point(-47,-109)
	EnvironmentCollision.cylinder(Geo.beam(birch,Vector3.ZERO,Vector3(1.8,5.8,0),0.23,Color("d6d5b5")),"tree")
	for i in 4: Geo.faceted(birch,Vector3(1.2+i*0.3,4.5+i*0.5,0),Vector3(2,1.2,1.8),Color("83b58e"),i%3)

static func build_camp(world: Node3D) -> void:
	var camp := Node3D.new()
	world.add_child(camp)
	camp.position = world.point(-28,-124)
	for side in [-1,1]:
		var sheet := Geo.box(camp,Vector3(side*0.7,1,0),Vector3(0.1,2.5,3.3),Color("c5986b"))
		sheet.rotation.z = side*0.62
	Geo.beam(camp,Vector3(0,2,-1.8),Vector3(0,2,1.8),0.07,Color("684f3a"))
	for i in 7:
		var angle := i*TAU/7
		Geo.faceted(camp,Vector3(3+cos(angle)*0.5,0.12,2+sin(angle)*0.5),Vector3(0.2,0.18,0.22),Color("83918c"))
