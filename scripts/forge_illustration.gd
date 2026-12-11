extends Control

var remaining := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func strike() -> void:
	remaining = 0.85
	queue_redraw()

func _process(delta: float) -> void:
	if remaining<=0: return
	remaining = maxf(0,remaining-delta)
	queue_redraw()

func _draw() -> void:
	var center := size*0.5
	draw_circle(center,110,Color("19383c"))
	draw_colored_polygon(PackedVector2Array([center+Vector2(-90,30),center+Vector2(92,30),center+Vector2(70,52),center+Vector2(24,61),center+Vector2(25,92),center+Vector2(56,105),center+Vector2(-58,105),center+Vector2(-27,90),center+Vector2(-26,60),center+Vector2(-65,52)]),Color("748d90"))
	draw_rect(Rect2(center+Vector2(-78,25),Vector2(144,8)),Color("adbbb3"))
	draw_colored_polygon(PackedVector2Array([center+Vector2(-55,22),center+Vector2(65,22),center+Vector2(78,13),center+Vector2(62,10),center+Vector2(-55,14)]),Color("e5b370") if remaining>0 else Color("bfcac3"))
	draw_line(center+Vector2(-64,9),center+Vector2(-64,29),Color("d3a15c"),5,true)
	draw_line(center+Vector2(-65,18),center+Vector2(-92,18),Color("836346"),7,true)
	var elapsed := 0.85-remaining
	var strike_phase := fmod(elapsed+0.15,0.3)/0.3 if remaining>0 else 0.0
	var striking := remaining>0 and elapsed<0.45
	var angle := 0.8*(1-sin(strike_phase*PI)) if striking else 0.8
	var pivot := center+Vector2(65,-44)
	var tip := pivot+Vector2(-45,58).rotated(angle)
	draw_line(pivot,tip,Color("b18555"),9,true)
	draw_set_transform(tip,angle)
	draw_rect(Rect2(Vector2(-18,-9),Vector2(36,18)),Color("a4b4b5"))
	draw_set_transform(Vector2.ZERO)
	if striking:
		for index in 12:
			var direction := Vector2.UP.rotated(-1.3+index*0.22)
			var at := center+Vector2(12,15)+direction*(8+strike_phase*65)
			draw_line(at,at+direction*5,Color(1,0.75,0.3,1-strike_phase),2,true)
