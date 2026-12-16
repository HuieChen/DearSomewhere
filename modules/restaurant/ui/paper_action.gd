extends Button
## Small illustrated paper tabs; standard Button keyboard/focus/input behavior.
const UI = preload("res://scripts/ui/paper_ui.gd")
const INK := Color("503d2c")
const ACCENT := Color("80502d")
const HONEY := Color("edc280")

# Keep the stationery cut and type, with toasted paper for the next cooking step.
static func style(button: BaseButton, embedded := false, primary := false) -> void:
	UI.apply_button_style(button, embedded)
	for key in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color",
			"font_hover_pressed_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		button.add_theme_color_override(key, INK)
	button.add_theme_color_override("font_disabled_color", Color("827567"))
	if embedded or primary:
		var inset := Vector2(9, 4) if embedded else UI.ACTION_INSET
		var hover := Color("f6d59c") if primary else Color("f5e4c7")
		var pressed := Color("dca766") if primary else Color("e5ccaa")
		if primary:
			button.add_theme_stylebox_override("normal", UI.label_stock(HONEY, inset))
		button.add_theme_stylebox_override("hover", UI.label_stock(hover, inset))
		for state in ["pressed", "hover_pressed"]:
			button.add_theme_stylebox_override(state, UI.label_stock(pressed, inset))
	if not embedded:
		warm_focus(button)
	if button is OptionButton:
		var menu:PopupMenu = button.get_popup()
		menu.add_theme_color_override("font_color", INK)
		menu.add_theme_color_override("font_hover_color", INK)
		menu.add_theme_stylebox_override("hover", UI.style(Color("f5e4c7"), Color.TRANSPARENT, 8))

static func warm_focus(button: BaseButton) -> void:
	var focus := button.get_theme_stylebox("focus") as StyleBoxTexture
	if focus:
		focus.modulate_color = Color("83491938")

var symbol := "book"
var accent := Color("9a583d")
func _ready() -> void:
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	style(self, true)
	add_theme_font_size_override("font_size", 22)
	for state in ["normal", "hover", "hover_pressed", "pressed", "disabled"]:
		var box := get_theme_stylebox(state).duplicate() as StyleBox
		box.content_margin_left = 54 if not symbol.is_empty() else 10
		box.content_margin_right = 10
		add_theme_stylebox_override(state, box)
	resized.connect(queue_redraw)

func _draw() -> void:
	if symbol.is_empty(): return
	var p := Vector2(27, size.y * 0.5)
	var ink := accent if not disabled else Color("9b9b8c")
	if symbol == "book":
		for side in [-1, 1]:
			var poly := PackedVector2Array([p, p + Vector2(side * 19, -4), p + Vector2(side * 19, -23), p + Vector2(0, -19)])
			poly += PackedVector2Array([p])
			poly = Transform2D(0, Vector2(0, 11)) * poly
			draw_polyline(poly, ink, 2.5, true)
	else:
		draw_arc(p, 17, 0, TAU, 32, ink, 2, true)
		draw_polyline(PackedVector2Array([p + Vector2(-8, 0), p + Vector2(-1, 7), p + Vector2(10, -7)]), ink, 3, true)
