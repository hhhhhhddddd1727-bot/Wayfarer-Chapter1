extends Control
class_name AdventureItemIcon

# Original compact vector silhouettes, shared by satchel and forge.
var item_id := ""
const COLORS := {"moonleaf":"77c5dd","river_bloom":"e8c276","ambercap":"cf9857","windward_blade":"8eddd1","traveller_sword":"bac6c9","windheart":"9aede0","iron_ore":"9faab3","coin":"e9bb67"}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	if size.x<=0: return
	var unit := minf(size.x,size.y)/64
	draw_set_transform(size*0.5,0,Vector2.ONE*unit)
	var color := Color(COLORS.get(item_id,"d9bf89"))
	draw_circle(Vector2.ZERO,28,Color("19373c"))
	match item_id:
		"traveller_sword","windward_blade":
			draw_colored_polygon(PackedVector2Array([Vector2(-2,17),Vector2(17,-17),Vector2(23,-24),Vector2(24,-12),Vector2(4,20)]),color)
			draw_line(Vector2(-7,11),Vector2(9,23),Color("e6b578"),4,true)
			draw_line(Vector2(0,17),Vector2(-10,29),Color("93704d"),5,true)
		"tonic":
			draw_rect(Rect2(Vector2(-6,-22),Vector2(12,7)),Color("bfa37d"))
			draw_line(Vector2(0,-15),Vector2(0,-6),Color("b5d7d2"),10,true)
			draw_circle(Vector2(0,8),16,Color("aed0cc"))
			draw_circle(Vector2(0,10),12,Color("ca7775"))
			draw_line(Vector2(-6,0),Vector2(-8,10),Color("e9f7e7"),2,true)
		"moonleaf","river_bloom":
			draw_line(Vector2(0,22),Vector2(0,-14),Color("7daf83"),3,true)
			if item_id=="moonleaf":
				draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(-17,-9),Vector2(-16,-24),Vector2(0,-9)]),color)
				draw_colored_polygon(PackedVector2Array([Vector2(0,13),Vector2(17,2),Vector2(16,-12),Vector2(0,3)]),color)
			else:
				for index in 6: draw_circle(Vector2(0,-9)+Vector2.UP.rotated(index*TAU/6)*9,6,color)
				draw_circle(Vector2(0,-9),5,Color("faf1c3"))
		"ambercap":
			draw_rect(Rect2(Vector2(-4,0),Vector2(8,20)),Color("dac3a1"))
			draw_colored_polygon(PackedVector2Array([Vector2(-23,0),Vector2(-17,-13),Vector2(0,-23),Vector2(17,-13),Vector2(23,0)]),color)
			draw_circle(Vector2(-8,-9),3,Color("f5d99c"))
			draw_circle(Vector2(9,-5),2,Color("f5d99c"))
		"coin":
			draw_circle(Vector2.ZERO,21,color)
			draw_arc(Vector2.ZERO,15,0,TAU,32,Color("b78045"),2,true)
			draw_line(Vector2(0,-9),Vector2(0,9),Color("fff0ba"),4,true)
			draw_line(Vector2(-7,0),Vector2(7,0),Color("fff0ba"),4,true)
		"iron_ore":
			draw_colored_polygon(PackedVector2Array([Vector2(-23,16),Vector2(-18,-9),Vector2(0,-20),Vector2(23,-4),Vector2(19,17)]),color)
			draw_colored_polygon(PackedVector2Array([Vector2(-18,-9),Vector2(0,-20),Vector2(7,1),Vector2(-2,15)]),Color("c6c9ba"))
		"windheart":
			draw_circle(Vector2.ZERO,22,Color("345b60"))
			draw_colored_polygon(PackedVector2Array([Vector2(0,-24),Vector2(14,0),Vector2(0,24),Vector2(-14,0)]),color)
			draw_line(Vector2(0,-16),Vector2(0,12),Color("e8ffe8"),3,true)
		"forge_core":
			for index in 8:
				var direction := Vector2.UP.rotated(index*TAU/8)
				draw_line(direction*12,direction*24,Color("b78759"),7,true)
			draw_circle(Vector2.ZERO,17,Color("d3a66c"))
			draw_circle(Vector2.ZERO,7,Color("19373c"))
		"oath_fragment":
			draw_rect(Rect2(Vector2(-18,-21),Vector2(36,42)),Color("d7c9a3"))
			for y in [-11,-3,5,13]: draw_line(Vector2(-11,y),Vector2(11,y),Color("668b80"),2,true)
		"lost_relic":
			draw_arc(Vector2(0,-18),5,PI,TAU,10,Color("dbdbca"),3,true)
			draw_colored_polygon(PackedVector2Array([Vector2(-17,17),Vector2(-9,-13),Vector2(9,-13),Vector2(17,17)]),Color("c5d7d3"))
			draw_circle(Vector2(0,20),4,Color("f7de97"))
		_:
			draw_arc(Vector2.ZERO,20,0,TAU,32,Color("cfb377"),4,true)
			var points := PackedVector2Array()
			for index in 10: points.append(Vector2.UP.rotated(index*TAU/10)*(16 if index%2==0 else 7))
			draw_colored_polygon(points,Color("99c6b4") if item_id=="windward_seal" else Color("e3bd73"))
