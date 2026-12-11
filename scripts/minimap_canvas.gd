extends Control

const FONT = preload("res://assets/fonts/interface_font.tres")
var map

func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func label(text: String, at: Vector2, color: Color, font_size := 11) -> void:
	var translated := tr(text)
	var width := FONT.get_string_size(translated,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	draw_string(FONT,at-Vector2(width*0.5,0),translated,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func diamond(at: Vector2, radius: float, color: Color, filled := true) -> void:
	var points := PackedVector2Array([at+Vector2(0,-radius),at+Vector2(radius,0),at+Vector2(0,radius),at+Vector2(-radius,0)])
	if filled: draw_colored_polygon(points,color)
	else:
		points.append(points[0])
		draw_polyline(points,color,1.5,true)

func _draw() -> void:
	if map==null or size.x<1: return
	draw_rect(Rect2(Vector2.ZERO,size),Color("334d48"))
	for cell in map.terrain:
		if cell.at.distance_to(map.player_at())>map.world_radius*1.6: continue
		var corners := PackedVector2Array()
		for offset in [Vector2.ZERO,Vector2(cell.span.x,0),cell.span,Vector2(0,cell.span.y)]: corners.append(map.world_to_map(cell.at+offset))
		draw_colored_polygon(corners,cell.color)
	# Actual stream geometry and the same path routes used by the ground shader.
	var water := PackedVector2Array()
	for z in range(-174,-71,2): water.append(map.world_to_map(Vector2(WorldExpansion.river_x(z),z)))
	draw_polyline(water,Color("77b3c0"),maxf(2,6*size.x/(map.world_radius*2)),true)
	for route in map.game.get_node("Courtyard").routes():
		var line := PackedVector2Array()
		for at in route: line.append(map.world_to_map(at))
		draw_polyline(line,Color("c7ae7b"),3,true)
	var bridge_x := WorldExpansion.river_x(-92)
	draw_line(map.world_to_map(Vector2(bridge_x-8,-92)),map.world_to_map(Vector2(bridge_x+8,-92)),Color("e0bd83"),5,true)
	for at in [Vector2(-11,-4),Vector2(11,-9),Vector2(-3,-20)]:
		var building := PackedVector2Array()
		for offset in [Vector2(-3,-3),Vector2(3,-3),Vector2(3,3),Vector2(-3,3)]: building.append(map.world_to_map(at+offset))
		draw_colored_polygon(building,Color("a58164"))
	for entry in map.markers:
		if entry.kind=="objective": continue
		var at: Vector2 = map.world_to_map(entry.at)
		if not Rect2(Vector2(10,10),size-Vector2(20,20)).has_point(at): continue
		match entry.kind:
			"landmark":
				draw_circle(at,3,Color("afceae"))
				label(entry.label,at+Vector2(0,-7),Color("eff4dc"),10)
			"npc": draw_circle(at,2.5,Color("d5e6de"))
			"forge":
				draw_rect(Rect2(at-Vector2(3,3),Vector2(6,6)),Color("efac65"))
			"checkpoint": diamond(at,4,Color("99e2dc"),false)
	# Objectives at the edge indicate a real direction; secrets obey map rules.
	for entry in map.markers:
		if entry.kind!="objective": continue
		var at: Vector2 = map.world_to_map(entry.at)
		var edge := at.clamp(Vector2(8,8),size-Vector2(8,8))
		diamond(edge,4,Color("f4c878") if entry.id.begins_with("main:") else Color("c2b4ef"))
		if edge.distance_to(at)>1:
			var outward := (at-edge).normalized()
			draw_line(edge,edge+outward*5,Color("f4c878"),1.5,true)
	var center := size*0.5
	var forward: Vector3 = -map.game.player.visual.global_transform.basis.z
	var direction := Vector2(forward.x,forward.z).normalized().rotated(map.map_angle())
	var side := direction.orthogonal()
	draw_circle(center,8,Color("183336"))
	draw_colored_polygon(PackedVector2Array([center+direction*8,center-direction*4+side*4,center-direction*4-side*4]),Color("fff7d4"))
	for entry in [["map.north",Vector2.UP],["map.east",Vector2.RIGHT],["map.south",Vector2.DOWN],["map.west",Vector2.LEFT]]:
		var at: Vector2 = center+entry[1].rotated(map.map_angle())*(size.x*0.5-12)
		label(entry[0],at+Vector2(0,4),Color("ffe5ae"),12)
	draw_rect(Rect2(Vector2.ZERO,size),Color("94ad89"),false,1)
