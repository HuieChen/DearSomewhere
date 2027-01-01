extends RefCounted
## Layout helpers shared by the bound editions and Xanni's public register.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Editions = preload("res://scripts/bookshop/editions.gd")
const Hands = preload("res://scripts/rebuild/character_handwriting.gd")
const INK := Color("382e2b")
const FALLBACK := Color("624538")
const BREAKS := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE

static func ink(parent: Control, words: String, at: Rect2, pt: int, tone := INK,
		centred := false, pen: Font = null, minimum := 20, leading := 4) -> Label:
	var face := pen if pen else Editions.FACE
	var text := Label.new()
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_font_override("font", face)
	text.add_theme_color_override("font_color", tone)
	text.add_theme_constant_override("line_spacing", leading)
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centred else HORIZONTAL_ALIGNMENT_LEFT
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.clip_text = true
	text.set_meta("print_box", at)
	text.accessibility_name = words
	# Use the actual book type or the owner's writing face. Leave leading and
	# the paragraph breaks in the measurement. Neither edition uses a scroll.
	for n in range(pt, minimum - 1, -1):
		var extent := face.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, at.size.x - 5.0, n, -1, BREAKS)
		var line_count := ceili(extent.y / face.get_height(n))
		if n == minimum or extent.y + leading * maxi(line_count - 1, 0) + 4 <= at.size.y:
			text.add_theme_font_size_override("font_size", n)
			break
	text.text = words
	UI.place(text, parent, at)
	return text

static func art(parent: Control, pic: Texture2D, at: Rect2, angle := 0.0) -> TextureRect:
	var sheet := TextureRect.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sheet.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sheet.texture = pic
	UI.place(sheet, parent, at)
	sheet.pivot_offset = at.size * .5
	sheet.rotation_degrees = angle
	return sheet

static func key(parent: Control, id: String, title: String, at: Rect2, callback: Callable, inset := false) -> Button:
	var b := UI.ink_action(parent, title, at, callback) if inset else UI.paper_action(parent, title, at, callback)
	b.name = id
	b.accessibility_name = title
	UI.fit_action(b, 24)
	return b

static func hand(who: String, en: bool) -> Font:
	return Hands.font_for(who, en)
