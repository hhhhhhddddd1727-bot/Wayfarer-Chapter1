extends Node

signal language_changed
var language := ""
var source_by_translation: Dictionary = {}

func _ready() -> void:
	# TranslationServer handles inherited UI translation and live locale changes.
	for code in ["en","zh_CN"]:
		var messages: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/locales/"+code+".json"))
		var translation := Translation.new()
		translation.locale = code
		for key in messages:
			translation.add_message(key,messages[key])
			if str(key).contains(".") and not str(key).contains(" "):
				source_by_translation[messages[key]] = key
		TranslationServer.add_translation(translation)
	Preferences.changed.connect(apply_preferences)
	apply_preferences()

func apply_preferences() -> void:
	var next: String = Preferences.values.get("language","en")
	if next not in ["en","zh_CN"]: next = "en"
	if next==language: return
	language = next
	TranslationServer.set_locale(language)
	language_changed.emit()

func text(key: String) -> String:
	return TranslationServer.translate(key)

func source_key(value: String) -> String:
	# Cutscene/puzzle helpers historically pass resolved stable-key text.
	# Keep its source identity when a modal stays open during a locale change.
	return source_by_translation.get(value,value)

func format_text(key: String, arguments: Array = []) -> String:
	var values: Array = []
	for value in arguments:
		values.append(text(value) if value is String else value)
	return text(key) % values if not values.is_empty() else text(key)

func set_language(code: String) -> void:
	if code in ["en","zh_CN"]: Preferences.set_value("language",code)

func selector() -> OptionButton:
	var button := OptionButton.new()
	button.set_script(preload("res://scripts/language_selector.gd"))
	button.name = "LanguageSelector"
	button.add_item("English")
	button.add_item("简体中文")
	button.selected = 1 if language=="zh_CN" else 0
	button.item_selected.connect(func(index: int): set_language("en" if index==0 else "zh_CN"))
	return button
