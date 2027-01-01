extends Control
## Read-only pages inside the carried, authored notebook.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Letter = preload("res://scripts/campaign/first_letter_sheet.gd")
const PaperMap = preload("res://scripts/rebuild/final_paper_map.gd")
const Binding = preload("res://scripts/campaign/journal_binding.gd")
const Sheet = preload("res://scripts/campaign/journal_sheet.gd")
const CLOSED = Binding.CLOSED
const OPEN = preload("res://assets/authoring/grandma_notebook_20261205/open.png")
const DAY_PAPERS := [OPEN,
	preload("res://assets/authoring/grandma_notebook_20261205/open_02.png"),
	preload("res://assets/authoring/grandma_notebook_20261205/open_03.png"),
	preload("res://assets/authoring/grandma_notebook_20261205/open_04.png"),
	preload("res://assets/authoring/grandma_notebook_20261205/open_05.png")]
const COUNTS := [2, 4, 6, 8, 12]
# Each leaf has a sequence of manuscript paragraphs and a break for a physical clipping.
# Each row gives the split, side of the feature image, and insertion point in each leaf.
const COMPOSITIONS := [
	[3, 1, 1, 1], [3, 1, 1, 2], [2, 0, 2, 2], [1, 0, 1, 2],
	[2, 0, 2, 1], [4, 1, 2, 0], [2, 0, 2, 1], [2, 0, 1, 2],
	[3, 0, 2, 2], [3, 0, 2, 2], [2, 0, 2, 2], [3, 0, 2, 2]
]
# Target height and horizontal registration of each keepsake on the printed leaf.
const MOUNTS := [
	Vector2(352, .65), Vector2(340, .52), Vector2(342, .30), Vector2(380, .72),
	Vector2(362, .30), Vector2(387, .40), Vector2(362, .67), Vector2(335, .32),
	Vector2(340, .68), Vector2(404, .37), Vector2(350, .53), Vector2(358, .73)
]
const PRINT_AREA := [Rect2(267, 122, 456, 605), Rect2(868, 122, 473, 605)]
# Where the voice changes direction, carry the next sentence to an indented line.
# Punctuation and spacing are retained from each language's own manuscript.
const PAUSES := {
	0: [0, "今天早上", "I mentioned"],
	1: [0, "画得不算", "It is not particularly"],
	3: [0, "有一只", "One of them"],
	7: [5, "我还是", "I couldn't"],
}
const PAPER_AREA := Rect2(251, 102, 1104, 671)
const INK := Color("463937")
const NAV_INK := Color("795953")
const LAST_SEEN_COUNT := &"grandma_notebook_last_seen_count"
# Store a bookmark only for the lifetime of the currently loaded day.
const PLACE := &"grandma_reading_place"
const PULL_SLOP := 10.0
const PULL_COMMIT := 76.0
var _host: Control
var _leaf: Control
var _binding: Binding
var _art: TextureRect
var _shadow: Panel
var _window: Control
var _inside: Control
var _turning_left: Control
var _reading := false
var _pending_read := -1
var _spread_exposed := false
var _close_button: Button
var _previous: Button
var _next: Button
var _tabs: Array[Button] = []
var _page := 0
var _count := 0
var _turn_motion: Tween
var _turn_layer: Control
var _corner := 0 # -1 for the left edge, +1 for the right, zero between gestures.
var _start := Vector2.ZERO
var _travel := 0.0
var _pulled := 0.0
var _sheet: Sheet
var _returning := false
var _letter_token := ""
var _excerpt: Dictionary = {}

# A bit identifies a whole, exposed entry. Pages turn in pairs; a hidden
# preview during a cancelled corner pull must never mark the next entry.
static func next_unread(state:Dictionary)->int:
	var day:=clampi(int(state.get("day",1)),1,COUNTS.size())
	var first:=0 if day==1 else int(COUNTS[day-2])
	var seen:=int(state.get("flags",{}).get("notebook_seen",0))
	for index in range(first,int(COUNTS[day-1])):
		if not (seen & (1<<index)):return index
	return -1

var _farewell:=false

func _seen_page()->void:
	if not _reading or not is_inside_tree() or _host.modal!=get_parent():return
	var journey=_host.campaign.journey
	var flags:Dictionary=journey.state.flags
	var prior:=int(flags.get("notebook_seen",0))
	var unlocked:bool=flags.get("journal_clasp_released",false)
	# Remember the coda separately. Reading ahead in the morning must not
	# remove the reunion with this very song after opening the suitcase.
	var coda:bool=_page==COUNTS.back()-1 and journey.needs_last_page() and not journey.needs_case()
	if unlocked and prior & (1<<_page) and not coda:return
	if coda:flags.farewell_page=true
	flags.journal_clasp_released=true
	flags.notebook_seen=prior | (1<<_page)
	if not journey.save():
		if coda:flags.erase("farewell_page")
		if not unlocked:flags.erase("journal_clasp_released")
		if prior==0:flags.erase("notebook_seen")
		else:flags.notebook_seen=prior
		_host._show_save_problem(_host.campaign.localized_error(journey.last_error))
	elif coda:
		_host.campaign._refresh_task_caption()

static func entry_at(index:int)->Dictionary:
	var file := "res://data/campaign/grandma_journal/p%02d.json" % (index + 1)
	return JSON.parse_string(FileAccess.get_file_as_string(file))


static func show_book(host: Control, on_dismiss := Callable(), compare := false, farewell := false) -> void:
	var journey = host.campaign.journey
	if not journey.active() or not journey.state.evidence.has("notebook"):
		return
	var root: Control = host._overlay(true, .39)
	root.name = "GrandmaNotebook"
	if on_dismiss.is_valid():root.set_meta("on_dismiss",on_dismiss)
	var reader = (load("res://scripts/campaign/grandma_notebook.gd") as GDScript).new()
	reader.name = "GrandmaNotebookReader"
	UI.place(reader, root, Rect2(0, 0, 1600, 900))
	UI.reading_scale(reader,1.10,.93)
	reader._farewell=farewell
	reader._configure(host,compare)
	host.sound.play("paper",-6.0)

func _configure(host: Control, compare:bool) -> void:
	_host = host
	var journey = host.campaign.journey
	if journey.state.flags.get("notebook_handover",false):
		_page=maxi(0,next_unread(journey.state))
	var place: Dictionary = journey.get_meta(PLACE, {})
	if not place.is_empty() and is_same(place.get("flags"), journey.state.flags) and place.day == journey.state.day:
		_page = int(place.page)
	if host.campaign.can_excerpt():
		_letter_token = host.campaign.journey.token()
		_excerpt = host.campaign.current_excerpt()
		# A specific marked passage takes priority over casual reading.
		_page = int(_excerpt.get("page", _page))
	if _farewell:_page=COUNTS.back()-1
	if not _valid_page(_page): _page = 0
	get_window().focus_exited.connect(_cancel_pull)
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
	_binding.setup(_farewell or _host.campaign.journey.state.flags.get("journal_clasp_released", false))
	_binding.lift_changed.connect(_show_lift)
	_binding.reading_ready.connect(_finish_opening)
	_binding.material_sound.connect(func(cue: String): _host.sound.play("book_open" if cue == "journal_cover" else cue))
	_close_button = UI.tool_close(self,Vector2(1050,66),_host._dismiss_modal.bind(true))
	_close_button.name = "CloseGrandmaNotebook"
	_previous = _button("JournalPrevious", "◀", Rect2(219, 728, 96, 52), _turn.bind(-1))
	_next = _button("JournalNext", "▶", Rect2(1258, 728, 96, 52), _turn.bind(1))
	for index in COUNTS.size():
		var tab := _button("JournalDay%d" % (index + 1), str(index + 1), Rect2(1380, 204 + index * 69, 62, 50), _jump_day.bind(index))
		tab.add_theme_font_size_override("font_size", 23)
		_tabs.append(tab)
	_count = _unlocked_count()
	_refresh_navigation(int(host.get_meta(LAST_SEEN_COUNT, COUNTS[0])))
	host.set_meta(LAST_SEEN_COUNT, _count)
	_render_page()
	_host.preferences.changed.connect(_preference_changed)
	_set_navigation_visible(false)
	if (_farewell or (compare and not _excerpt.is_empty())) and _binding.state == Binding.State.LOOSE:
		_binding._commit()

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
	_close_button.position = Vector2(1356, 62)
	_set_navigation_visible(true)
	_remember_page()
	if not _next.disabled:
		_next.grab_focus()
	else:
		_close_button.grab_focus()

func _unlocked_count() -> int:
	return COUNTS[clampi(int(_host.campaign.journey.state.get("day", 1)), 1, COUNTS.size()) - 1]

func _process(_delta: float) -> void:
	# A language change or another pull can replace the tween. Only credit
	# the committed spread after it has remained uncovered across a frame.
	if _pending_read >= 0:
		var settled := _pending_read == _page and _sheet == null and _corner == 0
		if not settled or not _window.is_visible_in_tree() or _host._modal_dismissing_id != 0:
			_spread_exposed = false
		elif _spread_exposed:
			_pending_read = -1
			_seen_page()
		else:
			_spread_exposed = true
	var count := _unlocked_count()
	if count == _count: return
	_cancel_pull()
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
	_cancel_pull()
	_refresh_navigation(_unlocked_count())
	_render_page()

func _jump_day(index: int) -> void:
	var first: int = 0 if index == 0 else COUNTS[index - 1]
	_open_page(first)

func _turn(delta: int) -> void:
	_open_page(_page + delta)

func _clear_turn() -> void:
	_returning = false
	_sheet = null
	if is_instance_valid(_turn_motion):
		_turn_motion.kill()
		_turn_motion = null
	if is_instance_valid(_turn_layer):
		remove_child(_turn_layer)
		_turn_layer.queue_free()
		_turn_layer = null

# Clip only the paper and its pasted contents. The covers, tabs and book
# shadow stay on the table while the two faces rotate about the same spine.
func _stationary_page(spread: Control, right: bool) -> Control:
	var half := PAPER_AREA.size * Vector2(.5, 1)
	var origin := PAPER_AREA.position + (Vector2(half.x, 0) if right else Vector2.ZERO)
	var face := Control.new()
	face.mouse_filter = MOUSE_FILTER_IGNORE
	face.clip_contents = true
	UI.place(face, _turn_layer, Rect2(origin, half))
	# Printed copies never steal a click or focus from the live spread.
	for target in spread.find_children("*", "BaseButton", true, false):
		target.mouse_filter = MOUSE_FILTER_IGNORE
		target.focus_mode = FOCUS_NONE
	face.add_child(spread)
	spread.position = -origin
	return face

func _remember_page() -> void:
	_pending_read = _page
	_spread_exposed = false
	var journey = _host.campaign.journey
	journey.set_meta(PLACE, {"flags": journey.state.flags, "day": journey.state.day, "page": _page})

func _open_page(index: int) -> bool:
	if not _reading or _corner != 0 or not _valid_page(index): return false
	if index == _page: return true
	_prepare_turn(index)
	_commit_turn(index, 0.0)
	return true

# Only the drawing looks ahead. The page, index tab, excerpt and bookmark
# stay put until release. Both keys and pointer use the same two faces.
func _prepare_turn(index: int) -> void:
	var previous := _page
	var forward := index > previous
	# A key or day tab can interrupt the return of a short pull. The live
	# spread is still a preview then. Keep the last committed ink on top.
	var source := _sheet.flat.get_child(0) if _returning else _inside
	var old_spread := source.duplicate(0) as Control
	_page = index
	_render_page()
	_page = previous
	_turn_layer = Control.new()
	_turn_layer.name = "JournalTurningPaper"
	_turn_layer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_turn_layer)
	move_child(_turn_layer, _window.get_index() + 1)
	var rest := _stationary_page(old_spread.duplicate(0) as Control, not forward)
	_sheet = Sheet.new()
	_turn_layer.add_child(_sheet)
	_sheet.setup(old_spread, _inside.duplicate(0) as Control, 1 if forward else -1, rest)

func _commit_turn(index: int, start: float) -> void:
	_page = index
	_remember_page()
	_refresh_navigation(_count)
	_turn_motion = create_tween().set_trans(Tween.TRANS_SINE)
	_turn_motion.set_ease(Tween.EASE_IN_OUT if start < .08 else Tween.EASE_OUT)
	_turn_motion.tween_method(_sheet.bend, start, 1.0, .08 + .32 * (1.0 - start))
	_turn_motion.finished.connect(_clear_turn)
	_host.sound.play("book_flip")

func _cancel_pull() -> void:
	if _corner == 0: return
	_corner = 0
	if is_instance_valid(_sheet): _render_page()

func _pull_to(at: Vector2) -> void:
	var offset := at - _start
	_travel = maxf(_travel, offset.length())
	var inward := -offset.x * _corner
	if not is_instance_valid(_sheet):
		if inward < PULL_SLOP or inward <= absf(offset.y): return
		_prepare_turn(_page + _corner)
	# The outside edge follows the pointer around the spine.
	_pulled = _sheet.follow(_start, offset)
	_sheet.bend(_pulled)

func _release_corner(at: Vector2) -> void:
	_pull_to(at)
	var step := _corner
	_corner = 0
	if is_instance_valid(_sheet):
		if -step * (at.x - _start.x) >= PULL_COMMIT:
			_commit_turn(_page + step, _pulled)
		else:
			_returning = true
			_turn_motion = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
			_turn_motion.tween_method(_sheet.bend, _pulled, 0.0, .12 + .2 * _pulled)
			_turn_motion.finished.connect(_render_page)
	elif _travel < PULL_SLOP:
		_turn(step)

func _paper_input(event: InputEventMouse) -> bool:
	var at := get_global_transform_with_canvas().affine_inverse() * event.position
	if _corner != 0:
		if event is InputEventMouseMotion:
			if event.button_mask & MOUSE_BUTTON_MASK_LEFT: _pull_to(at)
			else: _cancel_pull()
		elif event is InputEventMouseButton:
			if event.canceled or event.button_index == MOUSE_BUTTON_RIGHT: _cancel_pull()
			elif not event.pressed and event.button_index == MOUSE_BUTTON_LEFT: _release_corner(at)
		return true
	if not event is InputEventMouseButton or not event.pressed or event.canceled: return false
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if not PAPER_AREA.has_point(at) or event.ctrl_pressed or event.meta_pressed: return false
		if not is_instance_valid(_sheet): _turn(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		return true
	if event.button_index != MOUSE_BUTTON_LEFT: return false
	for step in [-1, 1]:
		var button := _previous if step < 0 else _next
		if button.disabled or not button.get_rect().has_point(at): continue
		if is_instance_valid(_sheet): _render_page()
		_corner = step
		_start = at
		_travel = 0.0
		_pulled = 0.0
		return true
	return false

func _input(event: InputEvent) -> void:
	if not is_instance_valid(_host) or _host.modal != get_parent() or _host._modal_dismissing_id != 0: return
	if event is InputEventKey and event.pressed:
		if event.ctrl_pressed or event.alt_pressed or event.meta_pressed: return
		if event.keycode == KEY_J:
			get_viewport().set_input_as_handled()
			if not event.echo:
				_cancel_pull()
				_host._dismiss_modal(true)
			return
		if not _reading: return
		if _corner != 0 and event.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_TAB]:
			if event.keycode == KEY_ESCAPE and not event.echo: _cancel_pull()
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_LEFT, KEY_PAGEUP, KEY_RIGHT, KEY_PAGEDOWN]:
			if not event.echo: _turn(-1 if event.keycode in [KEY_LEFT, KEY_PAGEUP] else 1)
			get_viewport().set_input_as_handled()
	elif _reading and event is InputEventMouse and _paper_input(event):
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
	UI.NavigationMark.caption(button,caption,23)
	return button

func _refresh_navigation(before: int) -> void:
	_binding.set_names(_host._tr("解开搭扣", "Release the clasp"), _host._tr("翻开封面", "Open the cover"))
	_close_button.accessibility_name = _host._tr("合上外婆的本子", "Close Grandma’s notebook")
	_previous.accessibility_name = _host._tr("上一页", "Previous page")
	_next.accessibility_name = _host._tr("下一页", "Next page")
	_previous.disabled = not _valid_page(_page - 1)
	_next.disabled = not _valid_page(_page + 1)
	_previous.modulate.a = .38 if _previous.disabled else 1.0
	_next.modulate.a = .38 if _next.disabled else 1.0
	for index in _tabs.size():
		var tab := _tabs[index]
		var first: int = 0 if index == 0 else COUNTS[index - 1]
		tab.accessibility_name = _host._tr("第 %d 日", "Day %d") % (index + 1)
		tab.disabled = not _valid_page(first)
		var selected: bool = _page >= first and _page < COUNTS[index]
		var ribbon:=Color("d8a48d") if selected else Color("ead5a9")
		UI.Fittings.surface(tab,"ribbon",ribbon,Vector2(1,1))
		tab.add_theme_stylebox_override("disabled",UI.Fittings.stock("ribbon",Color("c29b91"),Vector2(1,1)))
		tab.add_theme_color_override("font_disabled_color", Color("785c54"))
		tab.position.x = 1386.0 if selected else (1365.0 if tab.disabled else 1376.0)
		tab.modulate.a = .57 if tab.disabled else 1.0
		if before > 0 and first >= before and not tab.disabled:
			var target_x := tab.position.x
			tab.position.x -= 20
			create_tween().set_trans(Tween.TRANS_SINE).tween_property(tab, "position:x", target_x, .28)

func _render_page() -> void:
	if not _valid_page(_page): return
	_clear_turn()
	_leaf.position = Vector2.ZERO
	_leaf.modulate.a = 1
	for child in _leaf.get_children():
		_leaf.remove_child(child)
		child.queue_free()
	var entry := entry_at(_page)
	_art.texture = DAY_PAPERS[int(entry.day) - 1]
	_leaf.set_meta("entry_id", entry.id)
	var locale: String = _host.preferences.values.language
	var english := locale == "en"
	var hand: Font = Letter.EN_HAND if english else Letter.ZH_HAND
	var rule: Array = COMPOSITIONS[_page]
	var paragraphs: Array = entry[locale]
	var paper_path := "res://assets/authoring/grandma_journal_20261205/paper_p%02d.png" % (_page + 1)
	UI.texture(_leaf, paper_path, PAPER_AREA).name = "JournalPaper"
	for side in 2:
		var start := 0 if side == 0 else int(rule[0])
		var end := int(rule[0]) if side == 0 else paragraphs.size()
		await _compose_leaf(side, paragraphs, start, end, int(rule[side + 2]), side == int(rule[1]), hand, english)
	var number := UI.label(_leaf, "%02d" % (_page + 1), Rect2(995, 733, 80, 38), 25, NAV_INK)
	number.name = "JournalPageNumber"
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.add_theme_font_override("font", hand)
	number.mouse_filter = MOUSE_FILTER_IGNORE
	if is_instance_valid(_turning_left):
		_make_turning_left()
		_show_lift(_binding.lift)

# Move the right margin by a few pen widths when a closing mark would
# otherwise wrap on its own. Keep the passage byte-for-byte for excerpts.
func _fit_zh_line_ends(block: RichTextLabel, width: float, points: int) -> void:
	for step in 7:
		block.size.x = width - roundf(step * points * .5)
		var clean := true
		for line in range(1, block.get_line_count()):
			var first := block.get_line_range(line).x
			if first > 0 and first < block.text.length() and block.text[first] in "，。！？、：；）】》”’…":
				clean = false
				break
		if clean: return
	block.size.x = width

func _compose_leaf(side: int, paragraphs: Array, start: int, end: int, insert: int, feature: bool, hand: Font, english: bool) -> void:
	var area: Rect2 = PRINT_AREA[side]
	var blocks: Array[RichTextLabel] = []
	var art_index := 0
	for i in range(start, end):
		var passage: String = paragraphs[i]
		var pause: Array = PAUSES.get(_page, [])
		var cut := -1
		if not pause.is_empty() and i == int(pause[0]):
			cut = passage.find(str(pause[2 if english else 1]))
		var runs := [passage] if cut < 1 else [passage.left(cut).strip_edges(), passage.substr(cut)]
		if i - start == insert: art_index = blocks.size()
		for k in runs.size():
			# Register adjacent lines to the same margin. A new thought begins a second group.
			var inset := 8 if feature else 12
			if not feature and i - start >= insert: inset = 32 if english else 44
			if runs.size() > 1 and k == 1: inset += 26
			if _page == 9 and i == 0: inset += 14
			var block := UI.body(_leaf, str(runs[k]), Rect2(area.position.x + inset, 0, area.size.x - inset, 1), 28)
			block.name = ("JournalParagraph%02d" % i) + ("" if k == 0 else "Continued")
			block.set_meta("paragraph",i)
			block.set_meta("emphasis", (_page == 9 and i == 0) or (_page == 6 and i == 4) or (runs.size() > 1 and k == 0))
			block.add_theme_font_override("normal_font", hand)
			block.add_theme_color_override("default_color", Color("f3e7cf") if _page == 5 and side == 1 else INK)
			block.add_theme_constant_override("line_separation", -4 if english else 3)
			block.selection_enabled = false
			block.scroll_active = false
			block.mouse_filter = MOUSE_FILTER_IGNORE
			blocks.append(block)
	if insert == end - start: art_index = blocks.size()
	var target: Vector2 = MOUNTS[_page]
	var preferred_height := target.x if feature else 0.0
	# Keep space for the writing beside long clippings, especially the map.
	var minimum_height := minf(target.x, 206.0 if _page == 1 else 302.0) if feature else 0.0
	# The shopping list leaves room for 24pt on the left of the last
	# spread in both languages. Keep the normal fitting pass below.
	var font_size := 29 if english else 31
	if _page == 11 and side == 0: font_size = 24
	var gap := 11.0 if english else 14.0
	var intervals := maxi(1, blocks.size() if feature else blocks.size() - 1)
	var measured := 0.0
	while true:
		measured = 0
		for block in blocks:
			# Only the invisible, non-interactive copy in the end reel
			# can take its time. The real book stays synchronous on input.
			if has_meta("reel_layout"):await get_tree().process_frame
			var emphasis: bool = block.get_meta("emphasis")
			block.add_theme_font_size_override("normal_font_size", font_size + (4 if emphasis else 0))
			if emphasis and not (_page == 5 and side == 1):
				block.add_theme_color_override("default_color", Color("60335b"))
			if not english: _fit_zh_line_ends(block, area.end.x - block.position.x, font_size)
			block.size.y = block.get_content_height() + 4
			measured += block.size.y
		if measured + gap * intervals + minimum_height <= area.size.y or font_size <= 20: break
		font_size -= 1
	var room := area.size.y - measured
	gap = clampf((room - minimum_height) / intervals, 3, gap)
	var picture_height := minf(preferred_height, room - intervals * gap) if feature else 0.0
	var air := maxf(0, room - picture_height - intervals * gap)
	# On the facing page, leave a larger breath at the change of subject.
	var group_gap := minf(air * .34, 50.0) if not feature and art_index > 0 and art_index < blocks.size() else 0.0
	if not feature:
		gap += minf((air - group_gap) * .38 / intervals, 20)
	air = maxf(0, room - picture_height - intervals * gap - group_gap)
	var y := area.position.y + air * (.36 if feature else .39)
	for j in range(blocks.size() + 1):
		if j == art_index:
			if feature:
				_place_clipping(area, y, picture_height, target.y)
				y += picture_height + gap
			else:
				y += group_gap
		if j < blocks.size():
			blocks[j].position.y = y
			if not _letter_token.is_empty(): _place_excerpt_target(blocks[j])
			y += blocks[j].size.y + gap

# Keep the writing intact. The little margin stroke stays on the exact
# paragraph copied into Anne's notes, including a split first paragraph.
func _place_excerpt_target(block:RichTextLabel)->void:
	var target:=Button.new()
	target.name = "Copy" + str(block.name)
	target.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	target.set_meta("owns_interaction_feedback",true)
	target.set_meta("paragraph",block.get_meta("paragraph"))
	target.focus_mode = FOCUS_ALL
	target.flat = true
	for state:String in ["normal","hover","pressed","hover_pressed","focus"]:
		var style:=StyleBoxFlat.new()
		style.bg_color = Color.TRANSPARENT
		if state!="normal":
			style.border_width_left=5
			style.border_color=UI.ACTION_INK
		target.add_theme_stylebox_override(state,style)
	UI.place(target,_leaf,Rect2(block.position-Vector2(10,0),block.size+Vector2(10,0)))
	var mark:=ColorRect.new()
	mark.name="ExcerptMark"
	mark.mouse_filter=MOUSE_FILTER_IGNORE
	mark.color=UI.CORAL
	UI.place(mark,target,Rect2(0,2,5,block.size.y-4))
	target.pressed.connect(_copy_passage.bind(int(block.get_meta("paragraph"))))
	target.set_meta("passage_text",block.text)
	_update_target(target)

func _update_target(target:Button)->void:
	var selected:bool=_excerpt.get("page",-1)==_page and _excerpt.get("paragraph",-1)==target.get_meta("paragraph")
	target.get_node("ExcerptMark").visible=selected
	target.tooltip_text=_host._tr("取下摘录","Remove excerpt") if selected else _host._tr("摘到随信手记","Copy to journal")
	target.accessibility_name=target.tooltip_text+" · "+str(target.get_meta("passage_text"))

func _copy_passage(paragraph:int)->void:
	if not _reading or is_instance_valid(_turn_layer) or _host._modal_dismissing_id!=0:return
	if not _host.campaign.toggle_excerpt(_letter_token,_page,paragraph):return
	_excerpt=_host.campaign.current_excerpt()
	for child in _leaf.get_children():
		if child is Button and child.has_meta("paragraph"):_update_target(child)
	_host.sound.play("paper",-6.0)

func _place_clipping(area: Rect2, y: float, height: float, align: float) -> void:
	if _page == 1:
		_render_map(Rect2(area.position.x, y, area.size.x, height))
		return
	var path := "res://assets/authoring/grandma_journal_20261205/p%02d.png" % (_page + 1)
	var piece := UI.texture(_leaf, path, Rect2())
	var source := piece.texture.get_size()
	var scale_factor := minf(area.size.x / source.x, height / source.y)
	piece.size = source * scale_factor
	piece.position = Vector2(area.position.x + (area.size.x - piece.size.x) * align, y + (height - piece.size.y) * .5)
	piece.name = "JournalCollage"
	if _page == 11: _write_grocery_slip(piece)

func _write_grocery_slip(piece: TextureRect) -> void:
	# Match the printed slip's aspect-preserving fit in either text layout.
	var stock := Vector2(piece.texture.get_size())
	var fit := minf(piece.size.x / stock.x, piece.size.y / stock.y)
	var print_origin := (piece.size - stock * fit) * .5
	var english: bool = _host.preferences.values.language == "en"
	var goods := ["bread", "oranges", "soap"] if english else ["面包", "橙子", "肥皂"]
	var positions := [Vector2(206, 245), Vector2(206, 280), Vector2(206, 315)]
	for i in goods.size():
		var label := Label.new()
		label.text = goods[i]
		label.add_theme_font_override("font", Letter.EN_HAND if english else Letter.ZH_HAND)
		label.add_theme_font_size_override("font_size", maxi(1, roundi((35 if english else 27) * fit)))
		label.add_theme_color_override("font_color", INK)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.place(label, piece, Rect2(print_origin + positions[i] * fit, Vector2(154, 35) * fit))
		label.rotation = deg_to_rad(-1)

func _render_map(bounds: Rect2) -> void:
	var texture := PaperMap.map_texture()
	var dims := texture.get_size()
	var fit := minf((bounds.size.x - 22.0) / dims.x, (bounds.size.y - 8.0) / dims.y)
	var size_on_page := dims * fit
	var origin := bounds.position + (bounds.size - size_on_page) * .5
	var map := UI.texture(_leaf, "", Rect2(origin, size_on_page))
	map.name = "JournalCollage"
	map.texture = texture
	map.modulate = Color(.98, .97, .91)
	var h := minf(76.0, bounds.size.y * .25)
	var stamp := Rect2(map.get_rect().end - Vector2(h * .76, h * .94), Vector2(h * .8, h))
	UI.texture(_leaf, "res://assets/authoring/grandma_journal_20261205/p02.png", stamp).name = "JournalMapClipping"
