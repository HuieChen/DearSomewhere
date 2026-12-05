extends Control
## Read-only pages inside the carried, authored notebook.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Letter = preload("res://scripts/campaign/first_letter_sheet.gd")
const PaperMap = preload("res://scripts/rebuild/final_paper_map.gd")
const CLOSED = preload("res://assets/authoring/grandma_notebook_20261205/closed.png")
const OPEN = preload("res://assets/authoring/grandma_notebook_20261205/open.png")
const COUNTS := [2, 4, 6, 8, 12]
const SPLITS := [3, 3, 2, 3, 3, 3, 3, 3, 4, 4, 4, 4]
# Artwork position within each spread. Both languages share the same composition.
const COLLAGES := [
	Rect2(913, 116, 411, 195), Rect2(873, 114, 467, 222),
	Rect2(280, 433, 451, 287), Rect2(913, 383, 419, 343),
	Rect2(900, 118, 430, 190), Rect2(887, 331, 457, 209),
	Rect2(878, 351, 467, 169), Rect2(885, 404, 456, 181),
	Rect2(915, 113, 399, 196), Rect2(882, 336, 457, 227),
	Rect2(882, 349, 460, 176), Rect2(883, 428, 455, 160),
]
const ACCENTS := [
	Rect2(917, 552, 411, 179), Rect2(303, 594, 403, 144),
	Rect2(906, 628, 402, 105), Rect2(300, 628, 395, 106),
	Rect2(924, 478, 406, 248), Rect2(293, 515, 428, 219),
	Rect2(293, 482, 423, 248), Rect2(308, 562, 410, 167),
	Rect2(915, 578, 405, 157), Rect2(302, 565, 410, 170),
	Rect2(306, 624, 406, 111), Rect2(293, 624, 432, 109),
]
# Number of paragraphs on the facing leaf before the pasted article.
const TEXT_AROUND_ART := {5: 1, 6: 1, 7: 2, 9: 2, 10: 2, 11: 3}
const PAPER_AREA := Rect2(251, 102, 1104, 671)
const INK := Color("463937")
const NAV_INK := Color("795953")
const LAST_SEEN_COUNT := &"grandma_notebook_last_seen_count"
var _host: Control
var _leaf: Control
var _close_button: Button
var _previous: Button
var _next: Button
var _tabs: Array[Button] = []
var _page := 0
var _count := 0
var _turn_motion: Tween

static func show_book(host: Control) -> void:
	var journey = host.campaign.journey
	if not journey.active() or not journey.state.evidence.has("notebook"):
		return
	var root: Control = host._overlay()
	root.name = "GrandmaNotebook"
	host.campaign.hide_journey_note_for_closeup()
	var reader = (load("res://scripts/campaign/grandma_notebook.gd") as GDScript).new()
	reader.name = "GrandmaNotebookReader"
	UI.place(reader, root, Rect2(0, 0, 1600, 900))
	reader._configure(host)
	host.sound.play("paper")

func _configure(host: Control) -> void:
	_host = host
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art_size := Vector2(1200.0, 1200.0 * OPEN.get_height() / OPEN.get_width())
	var art := UI.texture(self, "", Rect2((Vector2(1600, 900) - art_size) * .5, art_size))
	art.texture = OPEN
	art.name = "GrandmaNotebookArtwork"
	art.mouse_filter = MOUSE_FILTER_IGNORE
	_leaf = Control.new()
	_leaf.name = "JournalLeafContent"
	_leaf.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_leaf)
	_close_button = _button("CloseGrandmaNotebook", "×", Rect2(1333, 77, 54, 54), _host._dismiss_modal.bind(true))
	_previous = _button("JournalPrevious", "‹", Rect2(269, 730, 64, 48), _turn.bind(-1))
	_next = _button("JournalNext", "›", Rect2(1274, 730, 64, 48), _turn.bind(1))
	for index in COUNTS.size():
		var tab := _button("JournalDay%d" % (index + 1), str(index + 1), Rect2(1380, 211 + index * 69, 58, 36), _jump_day.bind(index))
		tab.add_theme_font_size_override("font_size", 23)
		_tabs.append(tab)
	_count = _unlocked_count()
	_refresh_navigation(int(host.get_meta(LAST_SEEN_COUNT, COUNTS[0])))
	host.set_meta(LAST_SEEN_COUNT, _count)
	_render_page()
	_host.preferences.changed.connect(_preference_changed)
	_close_button.grab_focus()

func _unlocked_count() -> int:
	return COUNTS[clampi(int(_host.campaign.journey.state.get("day", 1)), 1, COUNTS.size()) - 1]

func _process(_delta: float) -> void:
	var count := _unlocked_count()
	if count == _count: return
	var before := _count
	_count = count
	if not _valid_page(_page):
		_page = _count - 1
		_render_page()
	_refresh_navigation(before)
	_host.set_meta(LAST_SEEN_COUNT, _count)

func _valid_page(index: int) -> bool:
	return index >= 0 and index < _unlocked_count()

func _preference_changed(key: String, _value: Variant) -> void:
	if key != "language": return
	_refresh_navigation(_unlocked_count())
	_render_page()

func _jump_day(index: int) -> void:
	var first: int = 0 if index == 0 else COUNTS[index - 1]
	_open_page(first)

func _turn(delta: int) -> void:
	if _open_page(_page + delta): return
	if is_instance_valid(_turn_motion) and _turn_motion.is_running(): return
	_leaf.position.x = 0
	_turn_motion = create_tween()
	_turn_motion.tween_property(_leaf, "position:x", -3.5 * delta, .08)
	_turn_motion.tween_property(_leaf, "position:x", 0.0, .16)
	_host.sound.play("flip")

func _open_page(index: int) -> bool:
	if not _valid_page(index): return false
	if index == _page: return true
	var direction := signi(index - _page)
	_page = index
	_render_page()
	_refresh_navigation(_unlocked_count())
	_leaf.position.x = 7.0 * direction
	_leaf.modulate.a = .72
	_turn_motion = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	_turn_motion.tween_property(_leaf, "position:x", 0.0, .22)
	_turn_motion.tween_property(_leaf, "modulate:a", 1.0, .22)
	_host.sound.play("flip")
	return true

func _input(event: InputEvent) -> void:
	if not is_instance_valid(_host) or _host.modal != get_parent(): return
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_LEFT:
			_turn(-1)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_RIGHT:
			_turn(1)
			get_viewport().set_input_as_handled()

func _button(id: String, caption: String, bounds: Rect2, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.pressed.connect(action)
	UI.apply_button_style(button, true)
	UI.place(button, self, bounds)
	button.name = id
	button.add_theme_font_override("font", UI.ACTION_FONT)
	button.add_theme_font_size_override("font_size", 36)
	button.add_theme_color_override("font_color", NAV_INK)
	button.add_theme_color_override("font_hover_color", Color("533832"))
	button.add_theme_color_override("font_focus_color", INK)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	return button

func _refresh_navigation(before: int) -> void:
	_close_button.accessibility_name = _host._tr("合上外婆的本子", "Close Grandma’s notebook")
	_previous.accessibility_name = _host._tr("上一页", "Previous page")
	_next.accessibility_name = _host._tr("下一页", "Next page")
	_previous.modulate.a = 1.0 if _page > 0 else .38
	_next.modulate.a = 1.0 if _valid_page(_page + 1) else .38
	for index in _tabs.size():
		var tab := _tabs[index]
		var first: int = 0 if index == 0 else COUNTS[index - 1]
		tab.accessibility_name = _host._tr("第 %d 日", "Day %d") % (index + 1)
		tab.disabled = not _valid_page(first)
		var selected: bool = _page >= first and _page < COUNTS[index]
		var stock := StyleBoxFlat.new()
		stock.bg_color = Color("d8a48d") if selected else Color("e5c598")
		stock.set_corner_radius_all(2)
		tab.add_theme_stylebox_override("normal", stock)
		var hover := stock.duplicate() as StyleBoxFlat
		hover.bg_color = Color("eed3ad")
		tab.add_theme_stylebox_override("hover", hover)
		tab.add_theme_stylebox_override("pressed", stock)
		var shut := stock.duplicate() as StyleBoxFlat
		shut.bg_color = Color("c29b91")
		tab.add_theme_stylebox_override("disabled", shut)
		tab.add_theme_color_override("font_disabled_color", Color("785c54"))
		tab.position.x = 1404.0 if selected else (1365.0 if tab.disabled else 1388.0)
		tab.modulate.a = .57 if tab.disabled else 1.0
		if before > 0 and first >= before and not tab.disabled:
			var target_x := tab.position.x
			tab.position.x -= 20
			create_tween().set_trans(Tween.TRANS_SINE).tween_property(tab, "position:x", target_x, .28)

func _render_page() -> void:
	if not _valid_page(_page): return
	if is_instance_valid(_turn_motion): _turn_motion.kill()
	_leaf.position = Vector2.ZERO
	_leaf.modulate.a = 1
	for child in _leaf.get_children():
		_leaf.remove_child(child)
		child.queue_free()
	var file := "res://data/campaign/grandma_journal/p%02d.json" % (_page + 1)
	var entry: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
	_leaf.set_meta("entry_id", entry.id)
	var locale: String = _host.preferences.values.language
	var english := locale == "en"
	var hand: Font = Letter.EN_HAND if english else Letter.ZH_HAND
	var left := Rect2(264, 122, 476, 611)
	var right := Rect2(872, 130, 475, 603)
	var artwork: Rect2 = COLLAGES[_page]
	var paper_path := "res://assets/authoring/grandma_journal_20261205/paper_p%02d.png" % (_page + 1)
	UI.texture(_leaf, paper_path, PAPER_AREA).name = "JournalPaper"
	var text_around_art: int = TEXT_AROUND_ART.get(_page, 0)
	if _page == 1:
		_render_map(artwork)
	else:
		var piece := UI.texture(_leaf, "", artwork)
		piece.name = "JournalCollage"
		piece.texture = load("res://assets/authoring/grandma_journal_20261205/p%02d.png" % (_page + 1)) as Texture2D
		piece.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		piece.mouse_filter = MOUSE_FILTER_IGNORE

	if text_around_art > 0:
		right.end.y = artwork.position.y - 9
	elif _page == 2:
		left.end.y = artwork.position.y - 9
	elif artwork.position.y < 300:
		var bottom := right.end.y
		right.position.y = artwork.end.y + 10
		right.end.y = bottom
	else:
		right.end.y = artwork.position.y - 9

	var accent_path := "res://assets/authoring/grandma_journal_20261205/accent_p%02d.png" % (_page + 1)
	var accent_bounds: Rect2 = ACCENTS[_page]
	UI.texture(_leaf, accent_path, accent_bounds).name = "JournalAccent"
	if accent_bounds.position.x < 800:
		left.end.y = minf(left.end.y, accent_bounds.position.y - 8)
	else:
		right.end.y = minf(right.end.y, accent_bounds.position.y - 8)

	var paragraphs: Array = entry[locale]
	var split: int = SPLITS[_page]
	_write("GrandmaNotebookEntry", paragraphs.slice(0, split), left, hand, english)
	if text_around_art > 0:
		var inset_end := split + text_around_art
		_write("GrandmaNotebookContinuation", paragraphs.slice(split, inset_end), right, hand, english)
		var after_art := artwork.end.y + 10
		var tail := Rect2(right.position.x + 4, after_art, right.size.x - 4, 733 - after_art)
		_write("GrandmaNotebookTail", paragraphs.slice(inset_end), tail, hand, english)
	else:
		_write("GrandmaNotebookContinuation", paragraphs.slice(split), right, hand, english)
	var number := UI.label(_leaf, "%02d" % (_page + 1), Rect2(1055, 748, 112, 38), 25, NAV_INK)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.add_theme_font_override("font", hand)
	number.mouse_filter = MOUSE_FILTER_IGNORE

func _write(node_name: String, paragraphs: Array, bounds: Rect2, hand: Font, english: bool) -> void:
	var writing := UI.body(_leaf, "\n\n".join(PackedStringArray(paragraphs)), bounds, 28 if english else 26)
	writing.name = node_name
	writing.add_theme_font_override("normal_font", hand)
	writing.add_theme_color_override("default_color", INK)
	writing.add_theme_constant_override("line_separation", -6 if english else 1)
	writing.selection_enabled = false
	writing.scroll_active = false
	writing.clip_contents = true
	writing.mouse_filter = MOUSE_FILTER_IGNORE

func _render_map(bounds: Rect2) -> void:
	var clipping := UI.texture(_leaf, "res://assets/authoring/grandma_journal_20261205/p02.png", Rect2(bounds.position + Vector2(312, 32), Vector2(155, 176)))
	clipping.name = "JournalMapClipping"
	var map := UI.texture(_leaf, "", Rect2(bounds.position, Vector2(337, bounds.size.y)))
	map.name = "JournalCollage"
	map.texture = PaperMap.map_texture()
	map.modulate = Color(.94, .90, .83)
