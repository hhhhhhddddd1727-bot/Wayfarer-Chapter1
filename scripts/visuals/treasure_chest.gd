extends Node3D
class_name TreasureChest

const Geo = preload("res://scripts/visuals/geo.gd")
var lid: Node3D
var opened := false
var opening: Tween

func _ready() -> void:
	# Shared village/valley chest: inset dark interior, plank sides and brass bands.
	Geo.box(self,Vector3(0,0.10,0),Vector3(1.1,0.20,0.72),Color("604b38"))
	Geo.box(self,Vector3(0,0.20,0),Vector3(0.93,0.08,0.56),Color("303d36"))
	for z in [-0.32,0.32]:
		for row in 3:
			Geo.box(self,Vector3(0,0.26+row*0.17,z),Vector3(1.1,0.155,0.08),Color("866746") if row%2==0 else Color("94714b"))
	for x in [-0.51,0.51]: Geo.box(self,Vector3(x,0.42,0),Vector3(0.08,0.56,0.64),Color("866746"))
	for x in [-0.38,0.38]:
		for z in [-0.367,0.367]: Geo.box(self,Vector3(x,0.40,z),Vector3(0.065,0.68,0.035),Color("d6b66b"))
	lid = Node3D.new()
	lid.name = "Lid"
	add_child(lid)
	lid.position = Vector3(0,0.73,-0.32)
	Geo.box(lid,Vector3(0,0,0.32),Vector3(1.12,0.16,0.72),Color("ac8452"))
	for x in [-0.38,0.38]: Geo.box(lid,Vector3(x,0.086,0.32),Vector3(0.065,0.025,0.72),Color("d6b66b"))
	Geo.box(lid,Vector3(0,-0.015,0.70),Vector3(0.14,0.22,0.05),Color("e4c777"))
	set_open(opened)

func set_open(value: bool, animated := false) -> void:
	opened = value
	if opening!=null and opening.is_valid(): opening.kill()
	if not is_instance_valid(lid): return
	var angle := -1.5 if opened else 0.0
	if animated:
		opening = create_tween()
		opening.tween_property(lid,"rotation:x",angle,0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else: lid.rotation.x = angle
