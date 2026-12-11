extends StaticBody3D

const Character = preload("res://scripts/visuals/adventurer.gd")
@export var npc_id: String = "esme"
var definition: Dictionary
var display_name: String
var idle_clock := 0.0
var character: Node3D

func _ready() -> void:
	definition = JSON.parse_string(FileAccess.get_file_as_string("res://data/npcs.json"))[npc_id]
	display_name = definition.name
	add_to_group("interactable")
	add_to_group("villagers")
	var collider := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.8
	collider.shape = shape
	collider.position.y = 0.9
	add_child(collider)
	var visual := Node3D.new()
	visual.set_script(Character)
	character = visual
	visual.tunic_color = Color(definition.tunic)
	visual.scarf_color = Color(definition.scarf)
	visual.hair_color = Color(definition.hair)
	visual.with_sword = false
	visual.scale = Vector3(1.12,1.0,1.0) if npc_id=="bram" else Vector3.ONE*0.94
	add_child(visual)
	var name_label := LocalizedWorldLabel.new()
	name_label.text = display_name
	name_label.position.y = 2.5
	name_label.font_size = 30
	name_label.pixel_size = 0.008
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.modulate = Color("ffe3ac")
	add_child(name_label)

func prompt() -> String:
	return ControlBindings.binding_text("interact")+"   "+tr("Talk to %s") % tr(display_name)

func interact(game: Node) -> void:
	game.open_dialogue(self)

func _process(delta: float) -> void:
	idle_clock += delta
	if not is_instance_valid(character): return
	# Short glance and scarf-adjusting gesture, without moving quest NPCs.
	character.head.rotation.y = sin(idle_clock*0.32+float(npc_id.hash()%7))*0.14
	if fmod(idle_clock+float(npc_id.hash()%12),18.0)<1.6:
		character.left_arm.rotation.x = -1.0-sin(idle_clock*2)*0.12
