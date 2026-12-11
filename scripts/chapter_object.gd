extends Node3D

var definition: Dictionary
var chapter: Node3D

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("chapter_objects")

func prompt() -> String:
	var title: String = tr(definition.title)
	if definition.id in ["leaf","star","sun","inscription"]:
		title = get_node("/root/Localisation").text("puzzle."+definition.id)
		if definition.id=="inscription" and chapter.puzzle.hint_available:
			title += " · "+get_node("/root/Localisation").text("puzzle.hint_button")
	return "%s  •  %s" % [get_node("/root/ControlBindings").binding_text("interact"),title]

func interact(game: Node) -> void:
	if game.can_interact(self):
		chapter.interact(definition)
