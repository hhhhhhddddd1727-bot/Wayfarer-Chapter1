extends Area3D

const Geo = preload("res://scripts/visuals/geo.gd")
@export var item_id: String = "moonleaf"
@export var amount: int = 1
@export var persistent_id: String = ""
var display_name: String
var collected: bool = false
var visual: Node3D
var phase: float = 0.0

func _ready() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	display_name = data[item_id].name
	add_to_group("interactable")
	add_to_group("pickups")
	visual = Node3D.new()
	add_child(visual)
	if item_id=="iron_ore":
		Geo.faceted(visual,Vector3(0,0.25,0),Vector3(0.55,0.35,0.5),Color("79838b"),2)
		for i in 3: Geo.faceted(visual,Vector3((i-1)*0.18,0.45,0),Vector3(0.1,0.1,0.16),Color("c0bca4"),i)
	elif item_id=="ambercap":
		Geo.cylinder(visual,Vector3(0,0.2,0),0.08,0.4,Color("dac6a0"),0.7,8)
		Geo.faceted(visual,Vector3(0,0.4,0),Vector3(0.4,0.18,0.35),Color("cf9b53"),2)
	else:
		build_herb()
	var label := LocalizedWorldLabel.new()
	label.font = preload("res://assets/fonts/interface_font.tres")
	label.text = display_name
	label.position.y = 1.0
	label.font_size = 22
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color("b6dfed")
	add_child(label)

func build_herb() -> void:
	for i in 3:
		var at := Vector3((i-1)*0.20,0.3+i*0.08,0)
		Geo.cylinder(visual,at*0.5,0.025,at.y,Color("518b7a"),1,5)
		Geo.faceted(visual,at,Vector3(0.13,0.28,0.08),Color("70c8e2") if item_id=="moonleaf" else Color("d4b553"),i)
		Geo.faceted(visual,at+Vector3(0,0.18,0),Vector3(0.07,0.08,0.07),Color("b9e2df") if item_id=="moonleaf" else Color("f5df95"),i)

func _process(delta: float) -> void:
	phase += delta
	visual.position.y = sin(phase*2.3)*0.04

func prompt() -> String:
	return ControlBindings.binding_text("interact")+"   "+tr("Gather %s") % tr(display_name)

func interact(game: Node) -> void:
	if collected or not game.can_interact(self):
		return
	if game.inventory.add_item(item_id,amount):
		if not persistent_id.is_empty() and not persistent_id in game.collected_ids:
			game.collected_ids.append(persistent_id)
		AudioDirector.play_sfx(self,"pickup")
		collected = true
		remove_from_group("interactable")
		remove_from_group("pickups")
		game.notify("Gathered: %s × %d",[display_name,amount])
		queue_free()
