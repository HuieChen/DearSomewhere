extends Control
## The notice is a public schedule. The records under the needle are a separate
## selection from Xanni's existing shop archive, never evidence for a puzzle.
signal closed
signal cue(kind: String)
signal changed(data: Dictionary)
const UI = preload("res://scripts/ui/paper_ui.gd")
const Bind = preload("res://scripts/bookshop/binding_art.gd")
const Print = preload("res://scripts/sharing/library_print.gd")
const Deck = preload("res://scripts/town_sound/record_shop/ShopDeck.gd")
const Sleeve = preload("res://scripts/town_sound/record_shop/AlbumCover.gd")
const Art = preload("res://scripts/sharing/art.gd")
const JACKETS := ["sleeve_wave", "sleeve_orange", "sleeve_night", "sleeve_lamp"]
const ROOT := "res://assets/record_library/"
const PLUM := Color("623e58")
const CANVAS := Rect2(0, 0, 1600, 900)
const BANKS := ["jazz", "blues", "sonic"]
var en := false
var day := 1
var presses: Array[Dictionary] = []
var heard: Array[int] = []
var selected := 0
var history := false
var playing := false
var logged := false
var started := 0.0
var dragging := false
var arm_drag := false
var before_drag := 0.0
var was_playing := false
var closing := false
var mix: Node
var player: AudioStreamPlayer
var deck: Deck
var cover: Sleeve
var progress: HSlider
var presses_ui: Array[Button] = []
var status: Label
var title: Label
var times: Label
var play: Button
var stop: Button
var history_key: Button
var display: Array[int] = []
var fade: Tween

func setup(host: Control, english: bool, selection: Array, state: Dictionary) -> void:
	name = "SharingShopBook"
	en = english
	day = clampi(int(state.get("day", 1)), 1, 5)
	if is_instance_valid(host):
		mix = host.get("sound") as Node
	var pages := Bind.new()
	pages.register_book("guide")
	pages.case_color = PLUM
	pages.accent = PLUM
	pages.top = 44
	pages.edge = 159
	UI.place(pages, self, CANVAS)
	pages.apply_stock(pages, 0, false)
	var cross := UI.tool_close(self, Vector2(1481, 52), request_close)
	cross.name = "LeaveShelf"
	cross.accessibility_name = _t("合上记录夹", "Close register")
	_notice(state)
	_catalogue(selection)
	if presses.is_empty() or not is_instance_valid(mix) or not mix.has_method("focus_story_recording") or AudioServer.get_bus_index("SolmereMusic") < 0:
		Print.ink(self, _t("暂时不能试听。", "Listening is unavailable."), Rect2(884, 328, 472, 166), 29, PLUM, true)
		set_process(false)
		return
	if int(state.get("played_day", 0)) == day and state.get("played_ids", []) is Array:
		for raw in state.get("played_ids", []):
			if raw is float or raw is int:
				var id := int(raw)
				if _index(id) >= 0 and id not in heard:
					heard.append(id)
	var last := _index(int(state.get("record_id", 0)))
	if last >= 0:
		selected = last
	player = AudioStreamPlayer.new()
	player.name = "ArchiveSide"
	player.bus = "SolmereMusic"
	player.set_meta("solo_record", true)
	player.volume_db = -55
	add_child(player)
	player.finished.connect(_finished)
	_shelf()
	_mount(selected)
	cue.emit("journal_cover")

func _t(zh: String, english: String) -> String:
	return english if en else zh

func _notice(state: Dictionary) -> void:
	var pen := Print.hand("Xanni", en)
	Print.ink(self, _t("本周", "This week"), Rect2(252, 71, 456, 83), 35, PLUM, true, pen)
	Print.ink(self, _t("试听架", "Listening shelf"), Rect2(870, 71, 500, 83), 35, PLUM, true, pen)
	Print.ink(self, _t("随便放，听完把封套放回去。", "Play whatever you like. Put the sleeve back when you’re done."), Rect2(227, 175, 506, 88), 27, Print.INK, true, pen)
	# Borrow the task slip's existing trimmed texture, without changing its
	# ink, alpha mask or import mode. The source is shipped as raw PNG.
	var slip: Texture2D = load("res://scripts/campaign/task_slip.gd").texture("clipped")
	var image := Print.art(self, slip, Rect2(288, 271, 384, 438))
	image.name = "ClippedProgramme"
	var lines := []
	if day >= 3:
		lines.append(_t("R&B 试听", "R&B listening"))
		lines.append(_t("活动室的四张唱片", "Four records for the activity room"))
	if day >= 4:
		var count := clampi(int(state.get("remaining", 3)), 0, 3)
		if bool(state.get("sorted", false)):
			lines.append(_t("封套已整理", "Sleeves sorted"))
		elif count > 0:
			lines.append([["", ""], ["还有一张待整理", "One sleeve to sort"], ["还有两张待整理", "Two sleeves to sort"], ["还有三张待整理", "Three sleeves to sort"]][count][int(en)])
		else:
			lines.append(_t("封套等着核对", "Sleeves ready to check"))
	if lines.is_empty():
		lines.append(_t("店主推荐", "Staff picks"))
	for i in lines.size():
		var text := Print.ink(self, lines[i], Rect2(352, 421 + i * 87, 238, 50), 23, Print.INK, true, pen, 16, 0)
		text.name = "ThisWeek%d" % i
	if bool(state.get("theo_seen", false)) and day >= 3:
		var note := UI.paper_leaf(self, Rect2(213, 692, 542, 99), Color("ffe2d0"))
		note.name = "TheoNote"
		note.rotation_degrees = -2
		Print.ink(note, _t("Theo：上次那张还没记住名字。", "Theo: Still haven’t remembered the name of that record."), Rect2(30, 11, 482, 76), 25, PLUM, true, Print.hand("Theo", en), 19, 1)
	Print.ink(self, _t("听完可以直接走。", "No need to stay for the whole record."), Rect2(213, 714, 534, 55) if not has_node("TheoNote") else Rect2(200, 838, 560, 48), 25, PLUM if not has_node("TheoNote") else Color("ffe6c0"), true, pen)

func _catalogue(selection: Array) -> void:
	var list = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "records.json"))
	if not list is Array:
		return
	for id in selection:
		for i in list.size():
			var row: Dictionary = list[i]
			if int(row.id) == int(id) and str(row.genre) in BANKS and float(row.seconds) > 0.0:
				row.serial = i + 1
				presses.append(row)
				break

func _index(id: int) -> int:
	for i in presses.size():
		if int(presses[i].id) == id:
			return i
	return -1

func snapshot() -> Dictionary:
	return {
		"page": 0, "mark": -1, "played_day": day, "played_ids": heard.duplicate(),
		"record_id": int(presses[selected].id) if not presses.is_empty() else 0
	}

func _shelf() -> void:
	var recommended := Print.key(self, "StaffPicks", _t("店主推荐", "Staff picks"), Rect2(856, 185, 219, 47), _show.bind(false))
	recommended.add_theme_font_override("font", Print.hand("Xanni", en))
	history_key = Print.key(self, "PlayedToday", _t("今天店里放过", "Played in the shop"), Rect2(1087, 185, 294, 47), _show.bind(true))
	history_key.add_theme_font_override("font", Print.hand("Xanni", en))
	for i in 4:
		var b := Print.key(self, "Choice%d" % i, "", Rect2(863, 237 + i * 43, 513, 43), _pick.bind(i), true)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_override("font", Print.Editions.FACE)
		presses_ui.append(b)
	deck = Deck.new()
	deck.name = "Turntable"
	UI.place(deck, self, Rect2(864, 437, 752, 540))
	deck.scale = Vector2.ONE * .396
	deck.toggle_requested.connect(_toggle)
	deck.cue_requested.connect(_arm_seek)
	deck.needle_lifted.connect(_begin_seek.bind(true))
	var inner := Print.art(self, Art.texture("inner_sleeve"), Rect2(1162, 429, 185, 185), -5.0)
	inner.name = "InnerSleeve"
	cover = Sleeve.new()
	cover.name = "Sleeve"
	cover.mouse_filter = MOUSE_FILTER_IGNORE
	UI.place(cover, self, Rect2(1187, 442, 512, 512))
	cover.scale = Vector2.ONE * .37
	title = Print.ink(self, "", Rect2(850, 662, 540, 39), 21, PLUM, true, Print.hand("Xanni", en))
	title.name = "Byline"
	progress = HSlider.new()
	progress.name = "NeedlePosition"
	progress.accessibility_name = _t("播放位置", "Play position")
	progress.min_value = 0.0
	progress.step = .05
	progress.scrollable = false
	UI.place(progress, self, Rect2(881, 705, 317, 36))
	progress.drag_started.connect(_begin_seek.bind(false))
	progress.drag_ended.connect(_end_seek)
	progress.value_changed.connect(_scrub)
	times = Print.ink(self, "", Rect2(1200, 698, 179, 46), 21, Print.INK, true, UI.ACTION_FONT)
	Print.key(self, "PreviousSide", _t("上一首", "Previous"), Rect2(856, 748, 131, 51), _change.bind(-1))
	play = Print.key(self, "Play", _t("播放", "Play"), Rect2(998, 748, 128, 51), _toggle)
	stop = Print.key(self, "Stop", _t("停止", "Stop"), Rect2(1137, 748, 105, 51), _stop)
	Print.key(self, "NextSide", _t("下一首", "Next"), Rect2(1252, 748, 126, 51), _change.bind(1))
	status = Print.ink(self, "", Rect2(806, 840, 692, 48), 22, Color("fff2dc"), true)
	get_window().focus_exited.connect(_abort_seek)

func _show(recent: bool) -> void:
	if closing:
		return
	history = recent and not heard.is_empty()
	history_key.visible = not heard.is_empty()
	history_key.disabled = history
	var recommended := get_node("StaffPicks") as Button
	recommended.position.x = 856 if history_key.visible else 1010
	recommended.disabled = not history
	display.clear()
	if history:
		for id in heard:
			display.append(_index(id))
	else:
		for i in presses.size():
			display.append(i)
	for i in presses_ui.size():
		var b := presses_ui[i]
		b.visible = i < display.size()
		if b.visible:
			var row: Dictionary = presses[display[i]]
			b.text = str(row.title) + "   ·   " + _time(float(row.seconds))
			b.add_theme_color_override("font_color", Color("a44732") if display[i] == selected else Print.INK)
			b.tooltip_text = "%s — %s  ·  %s" % [row.title, row.artist, row.label]
			b.accessibility_name = b.tooltip_text
			UI.fit_action(b, 22, 18)

func _pick(i: int) -> void:
	if i < display.size() and not closing:
		if display[i] != selected:
			_mount(display[i])
		_toggle()

func _change(step: int) -> void:
	if closing:
		return
	var resume := playing
	_mount(wrapi(selected + step, 0, presses.size()))
	if resume:
		_toggle()

func _mount(index: int) -> void:
	_stop()
	selected = index
	player.stream = null
	logged = false
	var row: Dictionary = presses[index]
	var portrait := _picture(row)
	cover.picture = Art.texture(JACKETS[index])
	cover.stock = [Color("fbf2df"), Color("e0e8ed"), Color("ffdfcf"), Color("f6e8c2")][index % 4]
	cover.album_title = row.title
	cover.artist = row.artist
	cover.imprint = str(row.date).left(4) + " · " + row.label
	cover.queue_redraw()
	deck.serial = int(row.serial)
	deck.mount_label(portrait, Rect2())
	deck.light.select(deck.serial - 1, row)
	deck.rotation_phase = 0
	deck.queue_redraw()
	progress.max_value = float(row.seconds)
	title.text = str(row.artist) + "   ·   " + row.label + "   ·   " + str(row.date).left(4)
	status.text = ""
	_show(history)
	_controls()

func _bytes(bank: String, entry: Dictionary) -> PackedByteArray:
	if entry.is_empty() or bank not in BANKS + ["labels"]:
		return PackedByteArray()
	var handle := FileAccess.open(ROOT + bank + ".bank", FileAccess.READ)
	if not handle:
		return PackedByteArray()
	handle.seek(int(entry.offset))
	var bytes := handle.get_buffer(int(entry.length))
	handle.close()
	if bytes.size() != int(entry.length):
		return PackedByteArray()
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(bytes)
	if digest.finish().hex_encode() != str(entry.sha256):
		return PackedByteArray()
	return bytes

func _picture(row: Dictionary) -> Texture2D:
	var scan: Dictionary = row.get("scan", {})
	var bytes := _bytes("labels", scan)
	if bytes.is_empty():
		return null
	var image := Image.new()
	if image.load_jpg_from_buffer(bytes) != OK:
		return null
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func _toggle() -> void:
	if closing or dragging:
		return
	if playing:
		player.stream_paused = true
		playing = false
		cue.emit("needle_lift")
	else:
		if not player.stream:
			var row: Dictionary = presses[selected]
			var bytes := _bytes(str(row.genre), row)
			if not bytes.is_empty():
				player.stream = AudioStreamOggVorbis.load_from_buffer(bytes)
			if not player.stream:
				status.text = _t("这张唱片读不出来，请换一张。", "This record won’t play. Try another sleeve.")
				return
			progress.max_value = player.stream.get_length()
		mix.call("focus_story_recording", player)
		if fade:
			fade.kill()
		player.volume_db = -54
		player.stream_paused = false
		started = minf(progress.value, maxf(0, progress.max_value - .5))
		player.play(started)
		playing = player.playing
		if playing:
			status.text = ""
			cue.emit("needle_land")
			fade = create_tween()
			fade.tween_property(player, "volume_db", -4.0, .26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_controls()

func _stop() -> void:
	if closing:
		return
	if playing:
		cue.emit("needle_lift")
	if fade:
		fade.kill()
	player.stop()
	player.stream_paused = false
	playing = false
	dragging = false
	progress.set_value_no_signal(0)
	deck.fraction = 0
	_controls()

func _finished() -> void:
	if not closing:
		_stop()

func _begin_seek(arm: bool) -> void:
	if closing:
		return
	dragging = true
	arm_drag = arm
	before_drag = progress.value
	was_playing = playing
	if playing:
		player.stream_paused = true

func _arm_seek(fraction: float) -> void:
	if not dragging or not arm_drag:
		return
	progress.set_value_no_signal(fraction * progress.max_value)
	_end_seek(true)

func _abort_seek() -> void:
	if dragging:
		_end_seek(false)

func _end_seek(commit: bool) -> void:
	if closing or not dragging:
		return
	dragging = false
	arm_drag = false
	if not commit:
		progress.set_value_no_signal(before_drag)
	if was_playing:
		if commit:
			_seek(progress.value)
		player.stream_paused = false
	_controls()

func _seek(seconds: float) -> void:
	started = minf(seconds, maxf(0.0, progress.max_value - .5))
	player.seek(started)

func _scrub(seconds: float) -> void:
	if closing:
		return
	if playing and not dragging:
		_seek(seconds)
	_controls()

func _time(seconds: float) -> String:
	var length := floori(seconds)
	return "%d:%02d" % [floori(length / 60.0), length % 60]

func _controls() -> void:
	play.text = _t("暂停", "Pause") if playing else _t("播放", "Play")
	play.accessibility_name = play.text
	stop.disabled = not playing and progress.value <= 0
	deck.spinning = playing
	deck.accessibility_name = play.text
	times.text = _time(progress.value) + " / " + _time(progress.max_value)

func _process(delta: float) -> void:
	if not is_instance_valid(deck) or closing:
		return
	if dragging and arm_drag and not deck.arm_held:
		_abort_seek()
	if playing and not dragging:
		var seconds := player.get_playback_position()
		progress.set_value_no_signal(seconds)
		if not logged and seconds - started > .18:
			logged = true
			var id := int(presses[selected].id)
			heard.erase(id)
			heard.push_front(id)
			heard.resize(mini(heard.size(), 4))
			_show(history)
			changed.emit(snapshot())
	deck.fraction = progress.value / progress.max_value
	deck.light.follow(progress.value, playing and not dragging, delta)
	var clock := _time(progress.value) + " / " + _time(progress.max_value)
	if times.text != clock:
		times.text = clock

func request_close() -> void:
	if closing:
		return
	closing = true
	cue.emit("journal_cover")
	if is_instance_valid(player) and player.is_inside_tree() and player.playing and not player.stream_paused:
		if fade:
			fade.kill()
		fade = create_tween()
		fade.tween_property(player, "volume_db", -54.0, .17)
		fade.tween_callback(_done)
	else:
		_done()

func _done() -> void:
	if is_instance_valid(player):
		player.stop()
	closed.emit()
