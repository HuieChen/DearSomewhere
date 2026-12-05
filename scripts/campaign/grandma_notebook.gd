extends Control
## Read-only pages inside the carried, authored notebook.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Letter = preload("res://scripts/campaign/first_letter_sheet.gd")
const PaperMap = preload("res://scripts/rebuild/final_paper_map.gd")
const Binding = preload("res://scripts/campaign/journal_binding.gd")
const CLOSED = Binding.CLOSED
const OPEN = preload("res://assets/authoring/grandma_notebook_20261205/open.png")
const DAY_PAPERS := [OPEN,
	preload("res://assets/authoring/grandma_notebook_20261205/open_02.png"),
	preload("res://assets/authoring/grandma_notebook_20261205/open_03.png"),
	preload("res://assets/authoring/grandma_notebook_20261205/open_04.png"),
	preload("res://assets/authoring/grandma_notebook_20261205/open_05.png")]
const COUNTS := [2, 4, 6, 8, 12]
const SPLITS := [3, 3, 2, 3, 3, 2, 3, 3, 4, 4, 4, 4]
# Geometry follows the manuscript. Each tuple is a left and right writing area,
# the main clipping, and its smaller companion. Insets break only at paragraphs.
const SPREADS := [
	# Counter, town map, people, lunch on the square.
	[Rect2(264,122,476,611), Rect2(878,330,468,221), Rect2(875,109,470,211), Rect2(910,560,437,166)],
	[Rect2(264,122,476,499), Rect2(872,378,475,350), Rect2(870,109,477,254), Rect2(275,628,440,100)],
	[Rect2(264,122,476,333), Rect2(875,220,472,513), Rect2(263,464,476,263), Rect2(889,114,410,96)],
	[Rect2(264,122,476,515), Rect2(876,486,471,241), Rect2(877,113,465,360), Rect2(305,648,400,82)],
	# Chess, old music, train journey, the returned letter.
	[Rect2(264,122,476,522), Rect2(894,438,450,286), Rect2(875,120,465,279), Rect2(307,650,389,80)],
	[Rect2(264,385,476,348), Rect2(873,136,474,406), Rect2(263,111,477,262), Rect2(887,550,447,172)],
	[Rect2(264,122,476,373), Rect2(872,130,475,200), Rect2(878,344,466,174), Rect2(285,507,445,211)],
	[Rect2(264,129,476,469), Rect2(872,155,475,339), Rect2(885,510,453,202), Rect2(298,611,389,99)],
	# Tea, Thursday evening, a list of places, tomorrow's errands.
	[Rect2(264,122,476,611), Rect2(872,324,475,253), Rect2(905,109,442,201), Rect2(916,587,419,141)],
	[Rect2(264,122,476,453), Rect2(872,130,475,197), Rect2(876,336,470,224), Rect2(302,576,402,141)],
	[Rect2(264,122,476,492), Rect2(872,398,475,335), Rect2(875,119,472,245), Rect2(297,623,435,105)],
	[Rect2(264,122,476,495), Rect2(872,130,475,288), Rect2(879,428,463,160), Rect2(290,626,428,102)],
]
const TEXT_AROUND_ART := {6: 1, 9: 2, 11: 3}
const PAPER_AREA := Rect2(251, 102, 1104, 671)
const INK := Color("463937")
const NAV_INK := Color("795953")
const LAST_SEEN_COUNT := &"grandma_notebook_last_seen_count"
var _host: Control
var _leaf: Control
var _binding: Binding
var _art: TextureRect
var _shadow: Panel
var _window: Control
var _inside: Control
var _turning_left: Control
var _reading := false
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
	var root: Control = host._overlay(true, .39)
	root.name = "GrandmaNotebook"
	host.campaign.hide_journey_note_for_closeup()
	var reader = (load("res://scripts/campaign/grandma_notebook.gd") as GDScript).new()
	reader.name = "GrandmaNotebookReader"
	UI.place(reader, root, Rect2(0, 0, 1600, 900))
	reader._configure(host)
	host.sound.play("paper", -6.0)

func _configure(host: Control) -> void:
	_host = host
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art_size := Vector2(1200.0, 1200.0 * OPEN.get_height() / OPEN.get_width())
	var stock := StyleBoxFlat.new()
	stock.bg_color = Color.TRANSPARENT
	stock.set_corner_radius_all(17)
	stock.shadow_color = Color(.13, .075, .08, .27)
	stock.shadow_size = 14
	stock.shadow_offset = Vector2(3, 9)
	_shadow = Panel.new()
	_shadow.add_theme_stylebox_override("panel", stock)
	_shadow.mouse_filter = MOUSE_FILTER_IGNORE
	UI.place(_shadow, self, Rect2(491, 69, 602, 764))
	_window = Control.new()
	_window.clip_contents = true
	_window.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_window)
	_window.hide()
	_inside = Control.new()
	_inside.mouse_filter = MOUSE_FILTER_IGNORE
	_window.add_child(_inside)
	_art = UI.texture(_inside, "", Rect2((Vector2(1600, 900) - art_size) * .5, art_size))
	_art.texture = OPEN
	_art.name = "GrandmaNotebookArtwork"
	_leaf = Control.new()
	_leaf.name = "JournalLeafContent"
	_leaf.mouse_filter = MOUSE_FILTER_IGNORE
	_inside.add_child(_leaf)
	_binding = Binding.new()
	_binding.name = "JournalBinding"
	UI.place(_binding, self, Rect2(0, 0, 1600, 900))
	_binding.setup()
	_binding.lift_changed.connect(_show_lift)
	_binding.reading_ready.connect(_finish_opening)
	_binding.material_sound.connect(func(cue: String): _host.sound.play(cue))
	_close_button = _button("CloseGrandmaNotebook", "×", Rect2(1028, 70, 54, 54), _host._dismiss_modal.bind(true))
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
	_set_navigation_visible(false)

func _set_navigation_visible(value: bool) -> void:
	_previous.visible = value
	_next.visible = value
	for tab in _tabs: tab.visible = value

func _make_turning_left() -> void:
	if is_instance_valid(_turning_left):
		remove_child(_turning_left)
		_turning_left.queue_free()
	_turning_left = Control.new()
	_turning_left.mouse_filter = MOUSE_FILTER_IGNORE
	_turning_left.clip_contents = true
	_turning_left.size = Vector2(600, 900)
	_turning_left.pivot_offset = Vector2(600, 450)
	add_child(_turning_left)
	move_child(_turning_left, _binding.get_index())
	# Reuse the typeset first leaf for the reverse face of the swinging board.
	var face := _inside.duplicate(0) as Control
	_turning_left.add_child(face)
	face.position = Vector2(-200, 0)

func _show_lift(amount: float) -> void:
	_window.visible = amount > 0.0
	var spine := Binding.spine_at(amount)
	var left := lerpf(491.0, 205.0, smoothstep(.35, 1.0, amount))
	var right := lerpf(1093.0, 1394.0, smoothstep(0.0, 1.0, amount))
	_shadow.position.x = left
	_shadow.size.x = right - left
	_window.position = Vector2(spine, 0)
	_window.size = Vector2(601, 900)
	_inside.position = Vector2(-800, 0)
	_window.modulate.a = smoothstep(0.0, .10, amount)
	if amount <= .5:
		if is_instance_valid(_turning_left): _turning_left.hide()
		return
	if not is_instance_valid(_turning_left): _make_turning_left()
	var angle := PI * amount
	var side := -cos(angle)
	_turning_left.show()
	_turning_left.position = Vector2(spine - 600, 0)
	_turning_left.scale = Vector2(side, 1.0 + .017 * sin(angle))
	var light := 1.0 - .19 * sin(angle)
	_turning_left.modulate = Color(light, light, light)

func _finish_opening() -> void:
	_reading = true
	if is_instance_valid(_turning_left):
		remove_child(_turning_left)
		_turning_left.queue_free()
	_window.position = Vector2.ZERO
	_window.size = Vector2(1600, 900)
	_inside.position = Vector2.ZERO
	_window.modulate = Color.WHITE
	_window.show()
	_close_button.position = Vector2(1333, 77)
	_set_navigation_visible(true)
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
	if not _reading: return
	if _open_page(_page + delta): return
	if is_instance_valid(_turn_motion) and _turn_motion.is_running(): return
	_leaf.position.x = 0
	_turn_motion = create_tween()
	_turn_motion.tween_property(_leaf, "position:x", -3.5 * delta, .08)
	_turn_motion.tween_property(_leaf, "position:x", 0.0, .16)
	_host.sound.play("flip")

func _open_page(index: int) -> bool:
	if not _reading or not _valid_page(index): return false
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
	if not _reading or not is_instance_valid(_host) or _host.modal != get_parent() or _host._modal_dismissing_id != 0: return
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
	_binding.set_names(_host._tr("解开搭扣", "Release the clasp"), _host._tr("翻开封面", "Open the cover"))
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
	_art.texture = DAY_PAPERS[int(entry.day) - 1]
	_leaf.set_meta("entry_id", entry.id)
	var locale: String = _host.preferences.values.language
	var english := locale == "en"
	var hand: Font = Letter.EN_HAND if english else Letter.ZH_HAND
	var layout: Array = SPREADS[_page]
	var left: Rect2 = layout[0]
	var right: Rect2 = layout[1]
	var artwork: Rect2 = layout[2]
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

	var accent_path := "res://assets/authoring/grandma_journal_20261205/accent_p%02d.png" % (_page + 1)
	var accent_bounds: Rect2 = layout[3]
	UI.texture(_leaf, accent_path, accent_bounds).name = "JournalAccent"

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
	if is_instance_valid(_turning_left):
		_make_turning_left()
		_show_lift(_binding.lift)

func _write(node_name: String, paragraphs: Array, bounds: Rect2, hand: Font, english: bool) -> void:
	var writing := UI.body(_leaf, "\n\n".join(PackedStringArray(paragraphs)), bounds, 28 if english else 26)
	writing.name = node_name
	var reverse_ink := _page == 6 and node_name == "GrandmaNotebookTail"
	var appointment := _page == 9 and node_name == "GrandmaNotebookEntry"
	if reverse_ink or appointment:
		var display := PackedStringArray()
		for paragraph in paragraphs:
			display.append(str(paragraph).replace("[", "[lb]"))
		var emphasis_size := 38 if english else 32
		var emphasis_ink := "#fff2d4"
		if appointment:
			emphasis_size = 42 if english else 34
			emphasis_ink = "#67415e"
		display[0] = "[font_size=%d][color=%s]%s[/color][/font_size]" % [emphasis_size, emphasis_ink, display[0]]
		writing.bbcode_enabled = true
		writing.text = "\n\n".join(display)
	writing.add_theme_font_override("normal_font", hand)
	writing.add_theme_color_override("default_color", Color("fff3dd") if reverse_ink else INK)
	writing.add_theme_constant_override("line_separation", -6 if english else 1)
	writing.selection_enabled = false
	writing.scroll_active = false
	writing.clip_contents = true
	writing.mouse_filter = MOUSE_FILTER_IGNORE

func _render_map(bounds: Rect2) -> void:
	var map := UI.texture(_leaf, "", Rect2(bounds.position, Vector2(bounds.size.x - 52, bounds.size.y)))
	map.name = "JournalCollage"
	map.texture = PaperMap.map_texture()
	map.modulate = Color(.98, .97, .91)
	var stamp := Rect2(bounds.end.x - 83, bounds.end.y - 101, 81, 99)
	UI.texture(_leaf, "res://assets/authoring/grandma_journal_20261205/p02.png", stamp).name = "JournalMapClipping"
