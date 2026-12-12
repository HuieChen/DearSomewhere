extends Control
signal opened
signal ask_guest
const Ink = preload("res://modules/restaurant/ui/paper_ink.gd")
const UI = preload("res://scripts/ui/paper_ui.gd")
var heading: Label
var body: Label
var footer: Label
var mood: Control
var full_text := ""
var reading_sections: Array[Dictionary] = []
var on_window := false
var english := false
var page_lines := 6
var can_ask_guest := false
var first_dish_offer := false
var press_on_note := false
var window_page_limit := 0
var oil_warning: Label
var _order_stroke := 0.0
var _order_cue: Tween

func _ready() -> void:
	if on_window:
		_setup_window_ink()
		return
	_setup_standalone_paper()

func _setup_window_ink() -> void:
	name = "WindowNoteInk"
	clip_contents = true
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	heading = _label(Vector2.ZERO, Vector2(size.x, 30), 23)
	heading.clip_text = true
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	oil_warning = _label(Vector2(0,32),Vector2(size.x,50),18)
	oil_warning.name = "OilFireWarning"
	oil_warning.text = "Keep oil off\nthe flame." if english else "不要往火上浇油。"
	oil_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	oil_warning.add_theme_color_override("font_color",Color("81452f"))
	body = _label(Vector2(0, 85), Vector2(size.x, size.y - 116), 23)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	body.add_theme_constant_override("line_spacing", 4)
	window_page_limit = page_lines
	body.clip_text = true
	footer = _label(Vector2(0, size.y - 26), Vector2(size.x, 26), 19)
	footer.clip_text = true
	footer.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for line: Label in [heading, body, footer]:
		line.add_theme_color_override("font_color", Color("4a3326"))
	accessibility_name = "Note by the window" if english else "窗边的纸条"
	accessibility_description = oil_warning.text
	for change:Signal in [mouse_entered,mouse_exited,focus_entered,focus_exited]:
		change.connect(queue_redraw)
	focus_exited.connect(_cancel_press)
	visibility_changed.connect(_cancel_press)
	get_window().focus_exited.connect(_cancel_press)

func _cancel_press() -> void:
	press_on_note = false
	queue_redraw()

func mark_first_order() -> void:
	if not first_dish_offer or not on_window: return
	if _order_cue: _order_cue.kill()
	_order_cue = create_tween()
	_order_cue.tween_interval(.16)
	_order_cue.tween_method(func(value: float):
		_order_stroke = value
		queue_redraw(), 0.0, 1.0, .36).set_trans(Tween.TRANS_SINE)

func update_window_note(npc: Dictionary, preference: String, offer_first := false, guest_name := "") -> void:
	var title := "Kitchen" if english else "厨房须知"
	var closing := "After use,\nturn heat off.\nStow tools." if english else "用完关火。\n刀具放回原处。"
	var words := "Heat off.\nTools away." if english else closing
	var known := bool(npc.get("preferences_known", false))
	var has_guest := not offer_first and not npc.is_empty()
	var show_order := has_guest and known and npc.has("brief_kind")
	if offer_first:
		title = "First dish" if english else "第一道菜"
		words = "Choose an order.\nNo rush." if english else "挑一份订单。\n慢慢做。"
	elif has_guest:
		title = guest_name if not guest_name.is_empty() else str(npc.get("name", title))
		# Use what the resident actually said. Until Anne asks, leave their request
		# off the paper, including any remembered recipe the kitchen has selected.
		if show_order:
			words = str(npc.get("quote", ""))
		elif not known:
			# Leave the order area blank until the guest answers. The safety
			# line and the question both fit without a preliminary page turn.
			words = ""
	if has_guest and known and npc.has("ordered_recipe"):
		var dish := str(npc.ordered_recipe.get("title", ""))
		if not dish.is_empty() and not preference.contains(dish) and not words.contains(dish):
			words += ("\nOrder: %s" if english else "\n本单：《%s》") % dish
	if has_guest and known and not preference.strip_edges().is_empty() and preference.strip_edges() != words:
		words += "\n" + preference.strip_edges()
	if show_order:
		words += "\n" + oil_warning.text + "\n" + closing
	words = words.strip_edges()
	var can_ask := has_guest and not known
	if full_text == title + "\n\n" + words and can_ask_guest == can_ask and first_dish_offer == offer_first:
		return
	_cancel_press()
	can_ask_guest = can_ask
	first_dish_offer = offer_first
	if not offer_first:
		if _order_cue: _order_cue.kill()
		_order_stroke = 0.0
	oil_warning.visible = not (offer_first or show_order)
	body.position.y = 39 if offer_first or show_order else 85
	body.add_theme_font_size_override("font_size", 20 if show_order else 23)
	body.size.y = footer.position.y - body.position.y - 8.0
	full_text = title + "\n\n" + words
	heading.text = title
	var title_font := heading.get_theme_font("font")
	var title_width := title_font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
	heading.add_theme_font_size_override("font_size", clampi(floori(23.0 * heading.size.x / maxf(1.0, title_width)), 15, 23))
	body.text = words
	body.lines_skipped = 0
	_fit_window_lines()
	if first_dish_offer:
		_update_window_footer()
	else:
		_update_window_footer.call_deferred()

func _fit_window_lines() -> void:
	var available := footer.position.y - body.position.y - 8.0
	var line_height := body.get_line_height()
	var spacing := body.get_theme_constant("line_spacing")
	var capacity := floori((available + spacing) / maxf(1.0, line_height + spacing))
	page_lines = clampi(capacity, 1, window_page_limit)
	body.max_lines_visible = page_lines

func _update_window_footer() -> void:
	var pages := maxi(1, ceili(float(body.get_line_count()) / page_lines))
	var active := first_dish_offer or pages > 1 or can_ask_guest
	focus_mode = Control.FOCUS_ALL if active else Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP if active else Control.MOUSE_FILTER_IGNORE
	footer.text = ""
	accessibility_description = ""
	if first_dish_offer:
		footer.text = "Read orders  ›" if english else "看看订单  ›"
		accessibility_description = footer.text
	elif can_ask_guest and body.lines_skipped + page_lines >= body.get_line_count():
		footer.text = "Ask about tastes" if english else "问问客人的口味"
		accessibility_description = footer.text
	elif pages > 1:
		var page := floori(float(body.lines_skipped) / page_lines) + 1
		if body.lines_skipped + page_lines >= body.get_line_count():
			footer.text = "Back to first page" if english else "翻回第一页"
			accessibility_description = footer.text
		else:
			footer.text = ("%d/%d · next" if english else "%d/%d · 续页") % [page, pages]
			accessibility_description = "Read the next lines" if english else "接着往下读"
	if not footer.text.is_empty():
		var width := footer.get_theme_font("font").get_string_size(footer.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		footer.add_theme_font_size_override("font_size", clampi(floori(19.0 * footer.size.x / maxf(1.0, width)), 15, 19))


func _setup_standalone_paper() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var paper = preload("res://modules/restaurant/ui/paper_surface.gd").new()
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(paper)
	paper.z_index=-1
	heading = _label(Vector2(19,29),Vector2(size.x-87,34),24)
	heading.clip_text = true
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	body = _label(Vector2(19,79),Vector2(size.x-38,size.y-125),23)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.clip_text = true
	body.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_setup_footer()
	mood = preload("res://modules/restaurant/ui/mood_icon.gd").new()
	mood.position = Vector2(size.x-64,26)
	add_child(mood)
	tooltip_text = "拿近一点，读完整的叮嘱"

func _setup_footer() -> void:
	footer = _label(Vector2(19,size.y-32),Vector2(size.x-36,25),14)
	footer.modulate = Color("978565")

func _label(point: Vector2, box: Vector2, font_size: int) -> Label:
	var value := Label.new()
	value.position = point
	value.size = box
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	value.add_theme_font_override("font",Ink.font())
	value.add_theme_font_size_override("font_size",font_size)
	value.add_theme_color_override("font_color",Color("5b4935"))
	add_child(value)
	return value

func update_order(npc: Dictionary, wait: float, preference: String) -> void:
	reading_sections.clear()
	mood.visible = not npc.is_empty()
	if npc.is_empty():
		heading.text = "留给主厨"
		body.text = "今天，慢慢来。\n\n先做一道你喜欢的菜，等街坊们来坐坐。"
		footer.text = "100饭店的小纸条"
		reading_sections.append({"title":"慢慢来", "items":["先做一道你喜欢的菜，等街坊们来坐坐。"]})
	else:
		heading.text = str(npc.get("name","客人"))
		heading.add_theme_font_size_override("font_size",20 if heading.text.length()>6 else 24)
		var words := str(npc.get("quote","今天想吃点什么？"))
		reading_sections.append({"title":"今天想吃", "items":[words]})
		if npc.has("ordered_recipe"):
			var order := "想点《%s》。" % str(npc.ordered_recipe.get("title",""))
			words += "\n\n" + order
			reading_sections.append({"title":"点的菜", "items":[order]})
		if npc.get("preferences_known",false):
			words += "\n\n小叮嘱：" + preference
			reading_sections.append({"title":"口味与习惯", "items":Array(preference.split("\n"))})
		body.text = words
		mood.mood = float(npc.get("mood_before",50))
		footer.text = "还能等 %d:%02d，拿近读" % [int(ceil(wait))/60,int(ceil(wait))%60]
	full_text = heading.text + "\n\n" + body.text

func _draw() -> void:
	if on_window:
		if first_dish_offer and not footer.text.is_empty():
			var font := footer.get_theme_font("font")
			var width := minf(footer.size.x - 3.0, font.get_string_size(footer.text, HORIZONTAL_ALIGNMENT_LEFT, -1, footer.get_theme_font_size("font_size")).x)
			var amount := 1.0 if press_on_note or has_focus() else _order_stroke
			var tip := Vector2(1.5, size.y - 2.0)
			if amount > .01:
				draw_line(tip, tip + Vector2(width, -1.5) * amount, Color("914936"), 3.0 if press_on_note else 1.8, true)
		if focus_mode!=Control.FOCUS_NONE and (has_focus() or Rect2(Vector2.ZERO,size).has_point(get_local_mouse_position())):
			var tint:=Color("91744b25")
			draw_style_box(UI.ink_focus(tint),Rect2(0,0,size.x,33))
		return
	# The original room has an empty clipped sheet. This replacement sheet covers
	# its top edge; two visible clips now connect the note to that board.
	for x in [22.0, size.x - 22.0]:
		draw_line(Vector2(x, -9), Vector2(x, 7), Color("3d3630", 0.55), 6.0, true)
		draw_circle(Vector2(x, 8), 5.0, Color("4b4036"))
		draw_circle(Vector2(x - 1, 7), 2.0, Color("bca88a"))
	draw_colored_polygon(PackedVector2Array([Vector2(83,8),Vector2(154,10),Vector2(152,22),Vector2(84,20)]),Color("bcad7c",0.42))

func _gui_input(event: InputEvent) -> void:
	if not on_window:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			opened.emit()
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			var inside := Rect2(Vector2.ZERO, size).has_point(event.position)
			if event.pressed:
				press_on_note = inside and not event.canceled
				queue_redraw()
			else:
				var activate: bool = press_on_note and inside and not event.canceled
				_cancel_press()
				if activate:
					_activate_window_note()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			accept_event()
			_turn_page(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		return
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		accept_event()
		_turn_page(-1 if event.is_action_pressed("ui_left") else 1)
	elif event.is_action_pressed("ui_accept"):
		accept_event()
		_activate_window_note()

func _turn_page(direction: int) -> void:
	var last := floori(float(maxi(0, body.get_line_count() - 1)) / page_lines) * page_lines
	body.lines_skipped = clampi(body.lines_skipped + direction * page_lines, 0, last)
	_update_window_footer()

func _activate_window_note() -> void:
	if first_dish_offer:
		opened.emit()
		return
	if body.lines_skipped + page_lines < body.get_line_count():
		_turn_page(1)
		return
	body.lines_skipped = 0
	_update_window_footer()
	if can_ask_guest:
		ask_guest.emit()
