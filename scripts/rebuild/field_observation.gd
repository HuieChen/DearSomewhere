extends Control
## Local source inspection. A posted notice is read when actually presented;
## covered writing still requires revealing its physical face. Configure grants nothing.
## 1600 x 900 design canvas. No scenery, author-answer list, or timer costs.
signal closed
signal cue(name:String)

const Art = preload("res://scripts/rebuild/physical_art.gd")
const Stationery = preload("res://scripts/campaign/task_slip.gd")
const DESIGN := Vector2(1600, 900)
const PAPER := Rect2(315, 164, 970, 568)
const PHOTO := Rect2(390,175,820,560)
const CLOSE := Rect2(1302, 105, 126, 54)
const OPEN := Rect2(1232, 679, 57, 57)
const OLD_PLATE := Rect2(483, 316, 236, 154)
const NEW_PLATE := Rect2(457, 285, 344, 212)
const INK := Color("4f3847")
const SOFT := Color("73736b")
const TEAL := Color("49745b")
const CREAM := Color("eee7d3")
const PUBLIC_IDS := ["street_renaming", "ceramic_17", "moran_entry", "mira_absent",
	"telescope_checkout", "telescope_returned", "shuttle_timetable", "trusted_handoff_rule",
	"current_3c_resident", "june_current_mailpoint", "old_music_photo", "sea_watch_roster",
	"case04_manual_hold", "ledger_hv_repeat", "helena_rota", "procedure_codes", "ledger_returns"]

var clue_id := ""
var effective_clue_id := ""
var _core: Node
var _spec: Dictionary = {}
var _page := 0
var _photo_zoom := 1.0
var interaction_sensitivity:=1.0
var _read_rows: Array[int] = []
var _recorded := false
var _leaving := false
var _dragging := false
var _drag_origin := Vector2.ZERO
var _plate_offset := 0.0
var _plate_start := 0.0
var _focus_index := 0
var _hover := ""
var _status := ""
var _factor := 1.0
var _origin := Vector2.ZERO
var _font: Font
var _knock_wait := 0.0
var _locale := "zh"
var _notice: VBoxContainer
var _presentation := 0
var _notice_queued := false


func configure(core: Node, requested_clue: String, locale: String = "zh", sensitivity: float = 1.0) -> String:
	_locale = locale
	interaction_sensitivity=clampf(sensitivity,0.5,2.0)
	_presentation += 1
	_notice_queued = false
	if is_instance_valid(_notice):
		_notice.hide()
		_notice.queue_free()
	_notice = null
	_core = core
	clue_id = requested_clue
	effective_clue_id = requested_clue
	_spec = {}
	_page = 0
	_photo_zoom = 1.0
	_read_rows.clear()
	_recorded = false
	_leaving = false
	_dragging = false
	_plate_offset = 0.0
	_focus_index = 0
	_knock_wait = 0.0
	_status = ""
	var error := _source_error(requested_clue)
	if not error.is_empty():
		_status = error
		queue_redraw()
		return error
	if requested_clue == "telescope_checkout" and _minute() >= 905:
		effective_clue_id = "telescope_returned"
	_spec = _make_spec(effective_clue_id)
	if is_node_ready(): _build_notice()
	_recorded = bool(_core.call("has_evidence", effective_clue_id))
	if _recorded: _status = _t("这处记录已经在册中，可以再看。", "This entry is already in your book.")
	queue_redraw()
	return ""


func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_font = load("res://assets/fonts/DearRounded.tres") as Font
	resized.connect(_layout)
	_layout()
	_build_notice()
	grab_focus()
	set_process(true)


func _layout() -> void:
	_factor = minf(size.x / DESIGN.x, size.y / DESIGN.y)
	if _factor <= 0: _factor = 1.0
	_origin = (size - DESIGN * _factor) * 0.5
	if is_instance_valid(_notice):
		_notice.position = _origin + Vector2(390, 215) * _factor
		_notice.scale = Vector2.ONE * _factor
	queue_redraw()


func _t(zh: String, en: String) -> String:
	return en if _locale == "en" else zh


func preference_changed(key: String, value: Variant) -> void:
	if key != "language" or _locale == str(value) or _leaving: return
	_locale = str(value)
	if _spec.is_empty(): return
	_spec = _make_spec(effective_clue_id)
	if is_instance_valid(_notice):
		remove_child(_notice)
		_notice.queue_free()
		_notice = null
	_build_notice()
	queue_redraw()


func _source_error(id: String) -> String:
	if not is_instance_valid(_core) or not _core.has_method("observe"): return _t("资料尚未准备好。", "The records aren't ready yet.")
	if id not in PUBLIC_IDS: return _t("这项资料需要在对应人物或实物处查看。", "Look for the person or object that holds this record.")
	var data: Dictionary = _core.call("clue_data", id)
	var state: Dictionary = _core.get("state")
	if data.is_empty() or state.is_empty(): return _t("没有找到这份公开资料。", "The public record is missing.")
	if not state.get("failure", {}).is_empty() or not state.get("ending", {}).is_empty(): return _t("当前不能继续观察。", "You can't examine this now.")
	if not state.get("active_operation", {}).is_empty(): return _t("先放下正在使用的工具。", "Put the tool down first.")
	if data.get("location", "") != state.get("location", ""): return _t("需走到资料所在地点。", "Go to the place where this record is kept.")
	if _minute() < int(data.get("validity_time", {}).get("available_after_minute", 0)): return _t("这份记录还没有填写。", "The entry hasn't been filled in yet.")
	if id in ["case04_manual_hold", "helena_rota", "procedure_codes", "ledger_returns"]:
		if not bool(state.cases.case04.available): return _t("旧账簿还没有进入这次工作。", "The old ledger isn't on the desk yet.")
	if id == "ledger_hv_repeat":
		if str(state.cases.case04.disposition).is_empty(): return _t("先处理手中的旧档邮件。", "Finish with the archived letter first.")
		if not bool(_core.call("has_evidence", "case04_archive_mark")) and not bool(_core.call("has_evidence", "case04_manual_hold")):
			return _t("先查看与这封旧件相关的标记。", "Check the mark on the archived letter first.")
	return ""


func _minute() -> int:
	var state: Dictionary = _core.get("state") if is_instance_valid(_core) else {}
	return int(state.get("minute", 540))


func _make_spec(id: String) -> Dictionary:
	# The visible content is the source itself, never clue_data.text/supports.
	match id:
		"ceramic_17": return {"kind": "plate", "title": _t("墙上的两层门牌", "Two house numbers"), "subtitle": _t("住宅入口", "Front entrance")}
		"mira_absent": return {"kind": "door", "title": _t("门边的名牌", "Nameplate by the door"), "subtitle": _t("住宅入口", "Front entrance")}
		"street_renaming": return {"kind":"notice", "subtitle":"Solmere · 地址登记" if _locale != "en" else "Solmere · Address register", "title":"街名更动公告" if _locale != "en" else "Street renaming notice", "heading":"海堤重建后的地址登记" if _locale != "en" else "Address register following the seawall works", "columns":["原街名\nOld Quay Lane", "现街名\nBay Steps"] if _locale != "en" else ["Former street\nOld Quay Lane", "Current street\nBay Steps"], "body":_t("沿海堤一带原登记为 Old Quay Lane 的住址，现使用街名 Bay Steps。\n\n旧门牌与现行门牌并不一一对应。\n投递请以现行门牌及住户登记为准。", "Addresses along the seawall formerly registered as Old Quay Lane now use the street name Bay Steps.\n\nOld and current house numbers do not correspond. For post and correspondence, use the current door plate and resident register."), "footer":"Solmere · 社区登记处" if _locale != "en" else "Solmere · Community register"}
		"moran_entry": return {"kind":"notice", "subtitle":"Bay Steps · 入口公示" if _locale != "en" else "Bay Steps · Entrance register", "title":"住户通信登记" if _locale != "en" else "Resident correspondence register", "heading":"Bay Steps", "columns":["登记姓名\nE. Moran", "通信地址\n9 Bay Steps"] if _locale != "en" else ["Registered name\nE. Moran", "Postal address\n9 Bay Steps"], "body":_t("通信请写明收件人姓名及现行门牌。\n\n住户如需更正通信地址，请将更改交至社区登记处。", "Please include the recipient's name and current house number on correspondence.\n\nResidents wishing to correct their postal address may leave an amendment at the community register."), "footer":"Bay Steps · 住户通信页" if _locale != "en" else "Bay Steps · Resident correspondence"}
		"telescope_checkout", "telescope_returned":
			var returned := id == "telescope_returned"
			return _paper(_t("设备借还单", "Equipment loan slip"), _t("社区中心 · 折叠望远镜", "Community centre · folding telescope"), _t("借用人 / 用途地点 / 归还登记", "Borrower / place of use / return"), [_t("Mira Vale · 折叠望远镜", "Mira Vale  ·  folding telescope"), _t("活动地点：观景台", "Place of use: Lookout"), _t("归还：15:05", "Returned: 15:05") if returned else _t("归还：________", "Returned: ________")], [0, 1, 2])
		"shuttle_timetable":
			# Explicit supplemental design approved for this slice, not an old route.
			return _paper(_t("上山电车时刻表", "Uphill tram timetable"), _t("本站 → 观景台  /  仅上行", "This stop → Lookout · uphill only"), _t("每日发车时间", "Daily departures"), [_t("09:00—17:00  每半小时一班", "09:00–17:00, every half hour"), _t("整点、半点发车  ·  单程 15 分钟", "On the hour and half hour · 15 minutes one way"), _t("末班 17:00 发车 / 17:15 抵达", "Last tram leaves at 17:00 and arrives at 17:15")], [0, 1, 2])
		"trusted_handoff_rule": return _paper(_t("本地递送业务手册", "Local delivery handbook"), _t("受托转交条款", "Entrusted deliveries"), _t("适用条件", "When someone else may take a letter"), [_t("可交由可信的本地转交人携带。", "A trusted local resident may carry the letter."), _t("须确认对方路线适合此次递送。", "Check that the stop is on their route."), _t("收件服务不得要求收件人本人签名。", "This is only allowed when the recipient's own signature is optional.")], [0, 1, 2])
		"current_3c_resident": return _paper(_t("现行住户页", "Current resident register"), "Rose Court", _t("房号                            当前登记", "Flat                 Current registration"), [_t("3C                          新住户已登记", "3C                 New resident registered")], [0])
		"june_current_mailpoint": return _paper(_t("志愿者通信登记", "Volunteer mail register"), _t("社区中心 · 现行登记", "Community centre · current register"), _t("姓名 / 值勤 / 批准收信地点", "Name / duties / authorised mail point"), [_t("June Arlen · 天文台志愿者", "June Arlen · Observatory volunteer"), _t("指定收信格：社区中心", "Approved mailbox: Community Center")], [0, 1])
		"old_music_photo": return {"kind":"photo","title":_t("夏日音乐夜的合影", "Summer music night"),"subtitle":_t("社区公告窗 · 留存照片", "Community noticeboard · photograph"),"rows":[_t("夏日音乐夜", "Summer music night"),"Mira Vale  /  June Arlen",_t("另有其他活动参与者", "Other guests are pictured too")],"required":[0,1]}
		"sea_watch_roster": return _paper(_t("周末观海活动", "Sea Watch Weekend"), _t("本期志愿者名册", "Volunteer roster"), _t("参与者", "Participants"), ["Mira Vale", "June Arlen"], [0, 1])
		"case04_manual_hold": return _paper(_t("未结件旧账簿", "Outstanding mail ledger"), _t("乙号工位 · 原始记录", "Desk B · original entry"), _t("收件人 / 原地址 / 处置记号", "Recipient / former address / notation"), ["June Arlen  ·  Rose Court 3C", _t("2020年7月20日 · 暂存 — HV", "20 July 2020 · Hold — HV")], [0, 1])
		"ledger_hv_repeat": return _paper(_t("未结件旧账簿", "Outstanding mail ledger"), _t("乙号工位 · 相邻登记页", "Desk B · adjoining page"), _t("登记条目                         手写记号", "Entry                              Handwritten mark"), [_t("June Arlen / Rose Court 3C · HV / 暂存", "June Arlen / Rose Court 3C · HV / Hold"), _t("另一未结条目 · HV / 暂存", "Another open entry · HV / Hold"), _t("后续未结条目 · HV / 暂存", "Later open entry · HV / Hold")], [0, 1])
		"helena_rota": return _paper(_t("旧值勤分配表", "Old duty roster"), _t("职员登记", "Staff register"), _t("姓名                            工位", "Name                        Workstation"), [_t("Helena Voss · 乙号工位", "Helena Voss · Desk B")])
		"procedure_codes": return _paper(_t("正式处置分类", "Official mail codes"), _t("邮务业务手册", "Postal handbook"), _t("记录类别", "Categories"), [_t("退回", "Return"), _t("收件信息待核", "Recipient unconfirmed"), _t("邮件受损", "Damaged")], [0, 1, 2])
		"ledger_returns": return _paper(_t("退回工位登记页", "Returns desk register"), _t("旧账簿 · 去向栏", "Old ledger · forwarding column"), _t("旧件条目                         去向 / 原因", "Archived item                     Destination / reason"), [_t("June Arlen / Rose Court 3C · 乙号工位复核", "June Arlen / Rose Court 3C · Desk B / review"), _t("另一未结条目 · 乙号工位复核", "Another open entry · Desk B / review")], [0, 1])
	return {}


func _paper(title: String, subtitle: String, heading: String, rows: Array, required: Array = [0]) -> Dictionary:
	# A complete source stays one sheet. Reading already visible writing must
	# not be a concealed sequence of row-button presses.
	return {"kind":"notice", "title":title, "subtitle":subtitle, "heading":subtitle, "columns":[], "rows":rows, "required":required, "body":heading+"\n\n"+"\n\n".join(rows), "footer":"1"}


func _build_notice() -> void:
	if _spec.get("kind", "") != "notice" or is_instance_valid(_notice): return
	_notice = VBoxContainer.new()
	_notice.name = "PostedNotice"
	_notice.size = Vector2(800, 455)
	_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice.add_theme_constant_override("separation", 18)
	add_child(_notice)
	_notice_label(str(_spec.title), 32, INK, _notice)
	_notice_label(str(_spec.heading), 21, SOFT, _notice)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 40)
	columns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice.add_child(columns)
	for text: String in _spec.columns:
		var label := _notice_label(text, 26, INK, columns)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_notice_label(str(_spec.body), 23, INK, _notice)
	var footer := _notice_label(str(_spec.footer), 19, SOFT, _notice)
	footer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	footer.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_layout()


func _notice_label(value: String, font_size: int, color: Color, parent: Node) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", _font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _record_presented_notice(generation: int) -> void:
	# Deferred from an actual canvas draw, never configure or opening a hidden
	# fixture. Recheck custody/location/end state at commit, including rapid close.
	if generation != _presentation or _leaving: return
	if not is_visible_in_tree():
		_notice_queued = false
		return
	var kind: String = _spec.get("kind", "")
	if kind == "notice" and not is_instance_valid(_notice): return
	if kind == "photo" and _page != 1: return
	if kind not in ["notice", "photo"]: return
	_record()


func interaction_regions() -> Array[Dictionary]:
	var regions: Array[Dictionary] = [{"id": "close", "rect": CLOSE}]
	if _spec.is_empty() or _leaving: return regions
	match str(_spec.kind):
		"plate": regions.append({"id": "plate", "rect": _shift(NEW_PLATE, Vector2(_plate_offset, 0))})
		"door": regions.append({"id": "knock", "rect": Rect2(841,575,175,183)})
		"photo":
			regions.append({"id":"photo_flip","rect":Rect2(1028,663,163,55)})
			if _page==0:regions.append({"id":"photo","rect":_photo_rect()})
		"paper":
			if _page == 0: regions.append({"id": "open", "rect": OPEN})
			else:
				for index: int in range(_spec.rows.size()):
					regions.append({"id": "row_%d" % index, "rect": _row_rect(index)})
	return regions


func _row_rect(index: int) -> Rect2:
	return Rect2(384, 328 + index * 94, 834, 84)


func _photo_rect() -> Rect2:
	var dimensions:=PHOTO.size*_photo_zoom
	return Rect2(PHOTO.get_center()-dimensions*0.5,dimensions)

func _photo_row_rect(index:int) -> Rect2:
	return Rect2(453,280+index*118,690,96)

func get_observation_snapshot() -> Dictionary:
	return {"clue_id":effective_clue_id,"kind":str(_spec.get("kind","")),"photo_back":_page==1,"photo_zoom":_photo_zoom,"read_rows":_read_rows.duplicate(),"recorded":_recorded,"regions":interaction_regions()}
func _cancel_plate()->void:
	if not _dragging:return
	_dragging=false
	_plate_offset=_plate_start
	queue_redraw()

func _notification(what:int)->void:
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancel_plate()

func _gui_input(event: InputEvent) -> void:
	if _leaving: return
	if event is InputEventMouseButton and event.pressed and _spec.get("kind","")=="photo":
		var point:Vector2=(event.position-_origin)/_factor
		if event.button_index==MOUSE_BUTTON_RIGHT and _photo_rect().has_point(point):
			_activate("photo_flip");accept_event();return
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and _page==0 and _photo_rect().has_point(point):
			_photo_zoom=clampf(_photo_zoom+(0.1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -0.1)*interaction_sensitivity,1.0,1.25)
			cue.emit("paper");queue_redraw();accept_event();return
	if event is InputEventMouseMotion:
		var point: Vector2 = (event.position - _origin) / _factor
		if _dragging and not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_cancel_plate()
		if _dragging:
			_plate_offset = clampf(_plate_start + point.x - _drag_origin.x, 0, 490)
		else:
			_hover = _region_at(point)
		queue_redraw()
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = (event.position - _origin) / _factor
		if event.pressed:
			grab_focus()
			var id := _region_at(point)
			if id == "plate":
				_dragging = true
				_drag_origin = point
				_plate_start = _plate_offset
			elif not id.is_empty(): _activate(id)
		elif _dragging:
			if event.canceled:
				_cancel_plate()
				accept_event()
				return
			_plate_offset = clampf(_plate_start + point.x - _drag_origin.x, 0, 490)
			_dragging = false
			if _plate_offset >= OLD_PLATE.end.x - NEW_PLATE.position.x + 12: _record()
		queue_redraw()
		accept_event()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_leave()
		elif event.keycode == KEY_F and _spec.get("kind","")=="photo":
			_activate("photo_flip")
		elif event.keycode in [KEY_PLUS,KEY_EQUAL,KEY_MINUS] and _spec.get("kind","")=="photo" and _page==0:
			_photo_zoom=clampf(_photo_zoom+(0.1 if event.keycode!=KEY_MINUS else -0.1)*interaction_sensitivity,1.0,1.25)
			cue.emit("paper")
		elif event.keycode == KEY_TAB:
			var regions := interaction_regions()
			_focus_index = posmod(_focus_index + (-1 if event.shift_pressed else 1), regions.size())
		elif event.keycode in [KEY_RIGHT, KEY_LEFT] and _spec.get("kind", "") == "plate":
			_plate_offset = clampf(_plate_offset + (95.0 if event.keycode == KEY_RIGHT else -95.0), 0, 490)
			if _plate_offset >= OLD_PLATE.end.x - NEW_PLATE.position.x + 12: _record()
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			var regions := interaction_regions()
			_activate(str(regions[mini(_focus_index, regions.size() - 1)].id))
		else: return
		queue_redraw()
		accept_event()


func _region_at(point: Vector2) -> String:
	for region: Dictionary in interaction_regions():
		if (region.rect as Rect2).has_point(point): return str(region.id)
	return ""


func _activate(id: String) -> void:
	if id == "close":
		_leave()
	elif id == "photo_flip":
		_presentation += 1
		_notice_queued = false
		_page=1-_page;_photo_zoom=1.0;_focus_index=1;cue.emit("paper")
		_status=_t("照片背面的题注可以逐行核对。", "The caption is on the back.") if _page==1 else _t("滚轮拿近看；右键或 F 翻看照片背面。", "Scroll to look closer. Right-click or press F to turn the photo over.")
	elif id=="photo":
		_photo_zoom=1.25 if is_equal_approx(_photo_zoom,1.0) else 1.0
	elif id == "open":
		_page = 1;cue.emit("paper")
		_focus_index = 1
		_status = _t("点读纸上的条目；Tab 切换，Enter 阅读。", "Select an entry, or use Tab and Enter to read.")
	elif id == "knock" and _knock_wait <= 0 and not _recorded:
		_knock_wait = 0.45
		_status = _t("叩了叩门。", "You knock on the door.")
	elif id.begins_with("row_"):
		var index := int(id.trim_prefix("row_"))
		if index not in _read_rows: _read_rows.append(index)
		var all_read := true
		for required: int in _spec.get("required", []):
			if required not in _read_rows: all_read = false
		_status = _t("已看过这一栏。", "You've read this entry.")
		if all_read: _record()
	queue_redraw()


func _process(delta: float) -> void:
	if _knock_wait > 0 and not _leaving:
		_knock_wait -= delta
		if _knock_wait <= 0:
			_record()
			if _recorded: _status = _t("等了一会儿，没有人应门。", "You wait a moment. No answer.")
			queue_redraw()


func _record() -> void:
	if _recorded or _leaving or _spec.is_empty(): return
	if _spec.get("kind","")=="photo" and Art.texture("old_music_photo")==null:
		_status=_t("照片图像尚未装入，暂时不能核对参与者。", "The photo is still loading.");return
	var error := _source_error(effective_clue_id)
	if error.is_empty(): error = str(_core.call("observe", effective_clue_id))
	if not error.is_empty():
		_status = error
		return
	_recorded = true
	_status = _t("已将这处原始记录记入册中。", "You note the entry in your book.")
	queue_redraw()


func _leave() -> void:
	if _leaving: return
	_leaving = true
	_dragging = false
	_knock_wait = 0.0
	release_focus()
	closed.emit()


func _draw() -> void:
	if not _font: return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.14, 0.15, 0.72))
	draw_set_transform(_origin, 0, Vector2.ONE * _factor)
	_text(str(_spec.get("subtitle", _t("现场资料", "Local records"))), Vector2(318, 130), 22, Color("e9e4d6"))
	_text("×", CLOSE.position + Vector2(38, 39), 36, Color("e9e4d6"))
	if not _spec.is_empty():
		match str(_spec.kind):
			"plate": _draw_plate()
			"door": _draw_door()
			"paper": _draw_paper()
			"photo": _draw_photo()
			"notice":
				_draw_stationery(PAPER)
				if not _notice_queued:
					_notice_queued = true
					_record_presented_notice.call_deferred(_presentation)
	var regions := interaction_regions()
	for index: int in range(regions.size()):
		var rect: Rect2 = regions[index].rect
		if str(regions[index].id) == _hover or (has_focus() and index == _focus_index):
			draw_line(rect.position + Vector2(5, rect.size.y - 3), rect.end - Vector2(5, 3), Color("aca799"), 2)
	draw_set_transform(Vector2.ZERO)


func _draw_stationery(rect: Rect2) -> void:
	var paper := Art.texture("service_paper")
	if paper == null: paper = Stationery.texture("plain")
	if paper != null: draw_texture_rect(paper, rect, false)


func _draw_paper() -> void:
	
	_draw_stationery(PAPER)
	
	_text(str(_spec.title), Vector2(388, 242), 35, INK)
	if _page == 0:
		_text(str(_spec.subtitle), Vector2(389, 287), 24, SOFT)
		draw_line(Vector2(391, 323), Vector2(1124, 323), Color("c9baa4"), 1)
		_text(_t("现场留存", "File copy"), Vector2(391, 374), 24, SOFT)
		
		Art.paint(self,"paper_corner",Rect2(1236,683,49,49))
	else:
		_text(str(_spec.heading), Vector2(391, 298), 22, SOFT)
		for index: int in range(_spec.rows.size()):
			var rect := _row_rect(index)
			_text(str(_spec.rows[index]), rect.position + Vector2(12, 42), 27, INK, 795)
			draw_line(rect.position + Vector2(10, rect.size.y), rect.end, Color("d4c9b8"), 1)
			if index in _read_rows:
				draw_line(rect.position + Vector2(-17, 33), rect.position + Vector2(-11, 39), SOFT, 1.5)
				draw_line(rect.position + Vector2(-11, 39), rect.position + Vector2(-2, 23), SOFT, 1.5)
		if effective_clue_id == "shuttle_timetable":
			_text(_t("站钟  ", "Station clock  ") + str(_core.call("time_text")), Vector2(958, 689), 23, SOFT)
		else:
			_text("1", Vector2(1205, 696), 21, SOFT)


func _draw_photo() -> void:
	if _page==0:
		Art.paint(self,"old_music_photo",_photo_rect(),Color.WHITE,true)
	else:
		_draw_stationery(PHOTO)
		_text(_t("照片背面的题注", "On the back of the photograph"),Vector2(454,245),27,SOFT)
		for index:int in range(_spec.rows.size()):
			var rect:=_photo_row_rect(index)
			_text(str(_spec.rows[index]),rect.position+Vector2(8,51),28,INK,670)
			if index in _read_rows:draw_line(rect.position+Vector2(8,71),rect.position+Vector2(620,71),Color("b4b9aa"),1)
		if not _notice_queued:
			_notice_queued = true
			_record_presented_notice.call_deferred(_presentation)
	_text(_t("翻到正面 ↶", "Front ↶") if _page==1 else _t("翻看背面 ↷", "Back ↷"),Vector2(1034,700),21,INK if _page==1 else Color("f7efdb"))
func _draw_plate() -> void:
	Art.paint(self,"wall_closeup",PAPER)
	_text(_t("门牌固定在同一处墙面", "Both plates are fixed to the same wall"),Vector2(381,236),29,INK)
	Art.paint(self,"wall_plate_old",OLD_PLATE)
	_text("17",OLD_PLATE.position+Vector2(61,108),75,TEAL)
	var plate:=_shift(NEW_PLATE,Vector2(_plate_offset,0))
	Art.paint(self,"wall_plate_new",plate)
	_text("9",plate.position+Vector2(144,105),66,INK)
	_text("BAY STEPS",plate.position+Vector2(63,161),28,INK)
	_text(_t("现牌边缘可移动", "The new plate has a loose edge"),Vector2(478,566),22,SOFT)

func _draw_door() -> void:
	# The same generated left door, magnified without repainting its architecture.
	Art.paint(self,"door_closeup",Rect2(514,40,570,1040))
	_text("Mira",Vector2(730,399),25,INK)
	_text("Vale",Vector2(731,430),25,INK)

func _text(value: String, at: Vector2, font_size: int, color: Color, width: float = -1) -> void:
	if width < 0:
		draw_string(_font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
		return
	var current := ""
	var line := 0
	for character: String in value:
		if character == "\n" or _font.get_string_size(current + character, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
			draw_string(_font, at + Vector2(0, line * (font_size + 7)), current, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
			current = ""
			line += 1
		if character != "\n": current += character
	draw_string(_font, at + Vector2(0, line * (font_size + 7)), current, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _shift(rect: Rect2, offset: Vector2) -> Rect2:
	return Rect2(rect.position + offset, rect.size)
