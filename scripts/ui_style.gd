extends RefCounted

const INK := Color("e9eee6")
const MUTED := Color("a7b9b4")
const GOLD := Color("e9ad62")
const FONT = preload("res://assets/fonts/interface_font.tres")

static func make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font = FONT
	theme.default_font_size = 20
	theme.set_color("font_color", "Label", INK)
	theme.set_color("font_color", "Button", INK)
	theme.set_color("font_hover_color", "Button", Color("172f32"))
	theme.set_color("font_focus_color", "Button", INK)
	for state in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("253f42") if state == "normal" or state == "focus" else GOLD
		style.border_color = GOLD if state == "focus" else Color("456165")
		style.set_border_width_all(2 if state == "focus" else 1)
		style.set_corner_radius_all(5)
		style.content_margin_left = 24
		style.content_margin_right = 24
		style.content_margin_top = 16
		style.content_margin_bottom = 16
		theme.set_stylebox(state, "Button", style)
	return theme

static func label(text: String, size: int, color: Color = INK) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", size)
	result.add_theme_color_override("font_color", color)
	return result

static func button(text: String, callback: Callable) -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size = Vector2(300,58)
	result.pressed.connect(func():
		var director := result.get_node_or_null("/root/AudioDirector")
		if director: director.play_sfx(result,"ui_cancel" if text.begins_with("Back") or text.begins_with("Cancel") else "ui_confirm")
		callback.call())
	result.mouse_entered.connect(func():
		var director := result.get_node_or_null("/root/AudioDirector")
		if director: director.play_sfx(result,"ui_hover"))
	return result
