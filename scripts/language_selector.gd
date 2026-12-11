extends OptionButton

func _ready() -> void:
	get_node("/root/Localisation").language_changed.connect(refresh_language)
	refresh_language()

func refresh_language() -> void:
	selected = 1 if get_node("/root/Localisation").language=="zh_CN" else 0
