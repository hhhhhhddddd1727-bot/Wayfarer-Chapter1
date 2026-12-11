extends Node3D
@export var checkpoint_id := "village"
@export var title := "Village waystone"
var crystal: MeshInstance3D
var respawn_position: Vector3
var active := false
var phase := 0.0

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("checkpoints")
	respawn_position = global_position+Vector3(0,0,1.5)
	VillageGeo.box(self,Vector3(0,0.15,0),Vector3(0.9,0.3,0.9),Color("82989a"),true,"checkpoint")
	VillageGeo.box(self,Vector3(0,0.65,0),Vector3(0.4,1,0.4),Color("657e88"),true,"checkpoint")
	crystal = VillageGeo.faceted(self,Vector3(0,1.45,0),Vector3(0.25,0.45,0.25),Color("8adad3"))
	var label := LocalizedWorldLabel.new()
	label.text = title
	label.position.y = 2.2
	label.font_size = 24
	label.pixel_size = 0.007
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)

func _process(delta: float) -> void:
	phase += delta
	crystal.position.y = 1.45+sin(phase*1.7)*0.05
	crystal.rotation.y += delta*0.35

func set_active(value: bool) -> void:
	active = value
	crystal.material_override = VillageGeo.mat(Color("92e3ce") if value else Color("7795ab"),0.35 if value else 0.0)

func prompt() -> String:
	return ControlBindings.binding_text("interact")+"   "+tr("Rest and save at %s") % tr(title)

func interact(game: Node) -> void:
	if game.can_interact(self):
		game.activate_checkpoint(self)
