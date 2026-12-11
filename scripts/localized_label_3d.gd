extends Label3D
class_name LocalizedWorldLabel

var source_text := ""

func _ready() -> void:
	font = preload("res://assets/fonts/interface_font.tres")
	# Nearby names remain readable; distant tiny labels no longer fill the horizon.
	visibility_range_end = 28.0
	visibility_range_end_margin = 4.0
	source_text = text
	refresh_language()
	get_node("/root/Localisation").language_changed.connect(refresh_language)

func refresh_language() -> void:
	text = tr(source_text)
