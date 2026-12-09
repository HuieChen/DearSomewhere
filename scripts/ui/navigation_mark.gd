extends RefCounted
## The conversation stationery sets the silhouette for all directional controls.
## A texture keeps its proportions in English, Chinese and handwritten captions.
const ROTATION := {"▼":0, "◀":90, "▲":180, "▶":270}
const PATH := "M4 5.5 Q2.4 3 5.4 3 H26.6 Q29.6 3 28 5.5 L17.8 24 Q16 27.2 14.2 24 Z"
static var _textures:Dictionary = {}

static func texture(mark:String, edge:int = 18) -> Texture2D:
	var key := mark + str(edge)
	if not _textures.has(key):
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 32 32"><path transform="rotate(%d 16 16)" fill="white" d="%s"/></svg>' % [edge, edge, ROTATION[mark], PATH]
		var image := Image.new()
		if image.load_svg_from_string(svg) != OK: return null
		_textures[key] = ImageTexture.create_from_image(image)
	return _textures[key]

static func caption(button:Button, value:String, edge:int = 18) -> void:
	button.text = value
	var label := value.strip_edges()
	var mark := label.left(1)
	var leading := ROTATION.has(mark)
	if not leading:
		mark = label.right(1)
		if not ROTATION.has(mark):
			if button.has_meta("navigation_mark"):
				button.icon = null
				button.remove_meta("navigation_mark")
			return
	button.text = (label.substr(1) if leading else label.left(-1)).strip_edges()
	button.icon = texture(mark, edge)
	button.set_meta("navigation_mark", mark)
	if button.text.is_empty() and button.accessibility_name.is_empty():
		var names:Dictionary = {"▲":["向上","Up"], "▼":["向下","Down"], "◀":["上一页","Previous"], "▶":["下一页","Next"]}
		button.accessibility_name = names[mark][int(TranslationServer.get_locale().begins_with("en"))]
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if button.text.is_empty() else (HORIZONTAL_ALIGNMENT_LEFT if leading else HORIZONTAL_ALIGNMENT_RIGHT)
	for state:String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var ink := "font_color" if state == "normal" else "font_" + state + "_color"
		button.add_theme_color_override("icon_" + state + "_color", button.get_theme_color(ink))
