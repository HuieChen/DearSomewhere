extends SceneTree
## Isolated, fileless reader test. No campaign is created or loaded.
const Library = preload("res://scripts/sharing/library.gd")
var checks := 0
var failures := 0
var reader: Library
var saved: Dictionary = {}
var host: TestHost
var ended := false
var output := ""
var language := ""

class TestHost extends Control:
	var sound: Node
	var recording: WeakRef
	func focus_story_recording(player: AudioStreamPlayer) -> void:
		recording = weakref(player)
	func play(_kind: String) -> void:
		pass

func _initialize() -> void:
	var path := OS.get_user_data_dir().replace("\\", "/").to_lower()
	if not ("isolated" in path or "-qa" in path or "/qa/" in path) or AudioServer.get_driver_name() != "Dummy":
		push_error("Use isolated QA userdata and Dummy audio.")
		quit(2)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):
			output = arg.trim_prefix("--qa-out=")
		elif arg.begins_with("--lang="):
			language = arg.trim_prefix("--lang=")
	if language not in ["", "zh", "en"]:
		push_error("Use --lang=zh, --lang=en or omit the option for both.")
		quit(2)
		return
	if not output.is_empty() and DirAccess.make_dir_recursive_absolute(output) != OK:
		quit(2)
		return
	run.call_deferred()

func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(why)

func frame(tag: String) -> void:
	if output.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(output.path_join(tag + ".png")) == OK, tag + " capture")

func _save(state: Dictionary) -> void:
	saved = JSON.parse_string(JSON.stringify(state))

func _close() -> void:
	ended = true
	reader.queue_free()

func _open(id: String, english: bool, initial: Dictionary) -> void:
	ended = false
	reader = Library.new()
	host.add_child(reader)
	reader.changed.connect(_save)
	reader.closed.connect(_close)
	reader.setup(host, english, id, initial)
	await process_frame

func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event, true)
		await process_frame

func _mouse(pos: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = pos
	event.global_position = pos
	event.pressed = down
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	root.push_input(event, true)

func _tap(button: Control) -> void:
	var pos := button.get_global_rect().get_center()
	_mouse(pos, true)
	await process_frame
	_mouse(pos, false)
	await process_frame

func _fit(where: String, panel: Control) -> void:
	for item: Label in panel.find_children("*", "Label", true, false):
		if item.is_visible_in_tree() and not item.text.is_empty():
			check(item.get_visible_line_count() >= item.get_line_count(), where + " / " + item.text.left(42))
	for b: Button in panel.find_children("*", "Button", true, false):
		if not b.visible or b.text.is_empty():
			continue
		var w := b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
		check(w <= b.size.x - b.get_theme_stylebox("normal").get_minimum_size().x + 1, where + " / " + b.text)

func _wait_turn() -> void:
	var started := Time.get_ticks_msec()
	while is_instance_valid(reader.lift) and Time.get_ticks_msec() - started < 3000:
		await process_frame
	await process_frame
	check(reader.lift == null, "turn settled")

func _book(id: String, english: bool) -> void:
	var tag := id + ("-en" if english else "-zh")
	saved.clear()
	await _open(id, english, {})
	var last := 5 if id == "fables" else 7
	check(reader.last == last and reader.page == 0 and reader.mark == -1, tag + " / opening")
	_fit(tag, reader.sheet)
	await frame(tag + "-0")
	await _tap(reader.sheet.get_node("Chapter1"))
	await _wait_turn()
	check(reader.page == 1, tag + " / contents")
	await _tap(reader.bar.get_node("Bookmark"))
	check(saved.get("mark", -1) == 1, tag + " / marked")
	# Releasing over the same edge after a deliberate pullback does not turn.
	_mouse(Vector2(1400, 410), true)
	var move := InputEventMouseMotion.new()
	move.position = Vector2(1190, 410)
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(move, true)
	_mouse(Vector2(1270, 410), false)
	await _wait_turn()
	check(reader.page == 1, tag + " / drag reversed")
	for i in range(1, last + 1):
		if i != 1:
			await _key(KEY_RIGHT)
			await _wait_turn()
		check(reader.page == i and saved.get("page", -1) == i, tag + " / spread " + str(i))
		_fit(tag, reader.sheet)
		if id == "fashion":
			check(reader.sheet.has_node("RaeInsert") == (i == 2), "one insert in Rae's copy")
		if id == "food":
			check(reader.sheet.has_node("SaltInMargin") == (i == 4), "salt note attached to its recipe")
		await frame(tag + "-" + str(i))
		await _tap(reader.bar.get_node("LargerPrint"))
		_fit(tag + "/large", reader.sheet)
		check(reader.large, tag + " larger")
		await _tap(reader.bar.get_node("LargerPrint"))
		if i == 1 or (id == "fashion" and i in [2, 6]):
			var plate := reader.sheet.find_child("View*", true, false) as Button
			if is_instance_valid(plate):
				await _tap(plate)
				check(is_instance_valid(reader.proof), tag + " enlarged art")
				if id == "fashion" and is_instance_valid(reader.proof):
					var swap := reader.proof.find_child("SwapSample", true, false) as Button
					var sample := reader.proof.find_child("Sample", true, false) as TextureRect
					check(is_instance_valid(swap) and is_instance_valid(sample), "compare the same look")
					if is_instance_valid(swap) and is_instance_valid(sample):
						var before: String = sample.get_meta("look")
						await _tap(swap)
						check(sample.get_meta("look") != before and reader.page == i, "change one item")
						await frame(tag + "-other-" + str(i))
						await _tap(swap)
						check(sample.get_meta("look") == before and reader.mark == 1, "restore art and keep bookmark")
				await _key(KEY_ESCAPE)
				check(not ended and not is_instance_valid(reader.proof), tag + " return from detail")
			else:
				check(false, "missing image in " + tag)
	await _key(KEY_ESCAPE)
	check(ended and saved.get("mark", -1) == 1, tag + " / close")
	await _open(id, english, saved.duplicate(true))
	check(reader.page == last and reader.mark == 1, tag + " / re-enter")
	await _tap(reader.bar.get_node("Ribbon"))
	await _wait_turn()
	check(reader.page == 1 and reader.sheet.has_node("TuckedMark"), tag + " / marked page")
	await _tap(reader.bar.get_node("SwitchLanguage"))
	check(reader.page == 1 and reader.en != english and reader.mark == 1, tag + " / language retained place")
	await _tap(reader.bar.get_node("Bookmark"))
	check(saved.mark == -1, tag + " / unmarked")
	await _key(KEY_ESCAPE)

func _shop(english: bool) -> void:
	var tag := "register" + ("-en" if english else "-zh")
	await _open("records", english, {"day": 3, "theo_seen": false})
	var book := reader.register
	check(not book.has_node("TheoNote") and not book.has_node("ThisWeek2"), "no future note or status")
	if not is_instance_valid(book.deck):
		check(false, "recordings unavailable")
		await _key(KEY_ESCAPE)
		return
	check(not book.player.playing and not book.history_key.visible, "silence until a choice")
	await frame(tag + "-before")
	await _tap(book.get_node("NextSide"))
	check(not book.player.playing and book.heard.is_empty(), "browsing leaves the log untouched")
	for i in 4:
		await _tap(book.presses_ui[i])
		var start := Time.get_ticks_msec()
		while not book.logged and Time.get_ticks_msec() - start < 2100:
			await process_frame
		check(book.logged and book.player.playing, "needle on a verified side")
		check(book.player.bus == "SolmereMusic" and host.recording != null and host.recording.get_ref() == book.player, "shop music bus and score focus")
		check(book.cover.picture != null and absf(book.player.stream.get_length() - float(book.presses[i].seconds)) < .5, "sleeve and actual length")
		await _tap(book.play)
		check(book.player.stream_paused and not book.playing, "pause")
		book.progress.value = 34.0
		await _tap(book.play)
		await create_timer(.2).timeout
		check(book.player.get_playback_position() >= 33.9, "resume at seek position")
		await _tap(book.stop)
		check(not book.playing and not book.player.playing and is_zero_approx(book.progress.value), "stop and rewind")
	check(book.heard.size() == 4, "four distinct plays")
	await _tap(book.history_key)
	check(book.history and int(book.presses[book.display[0]].id) == book.heard[0], "newest first")
	_fit(tag, book)
	await _tap(book.play)
	await _key(KEY_ESCAPE)
	await create_timer(.35).timeout
	check(ended and not is_instance_valid(book), "fade and release on leave")
	var today := saved.duplicate(true)
	today.merge({"day": 3, "theo_seen": true}, true)
	await _open("records", english, today)
	check(reader.register.heard.size() == 4 and not reader.register.player.playing, "same day returns without autoplay")
	await _key(KEY_ESCAPE)
	today.merge({"day": 4, "remaining": 2}, true)
	await _open("records", english, today)
	book = reader.register
	check(book.heard.is_empty() and book.has_node("TheoNote"), "different day clears plays and retains the real note")
	check(book.get_node("ThisWeek2").text == ("Two sleeves to sort" if english else "还有两张待整理"), "real remaining sleeves")
	_fit(tag + "-after", book)
	await frame(tag + "-after")
	await _key(KEY_ESCAPE)
	today.sorted = true
	await _open("records", english, today)
	check(reader.register.get_node("ThisWeek2").text == ("Sleeves sorted" if english else "封套已整理"), "actual approval")
	await _key(KEY_ESCAPE)

func run() -> void:
	if AudioServer.get_bus_index("SolmereMusic") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "SolmereMusic")
	root.content_scale_size = Vector2i(1600, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	host = TestHost.new()
	host.size = Vector2(1600, 900)
	host.sound = host
	root.add_child(host)
	for english in [false, true]:
		if not language.is_empty() and (language == "en") != english:
			continue
		for book in ["fables", "fashion", "food"]:
			await _book(book, english)
		await _shop(english)
	host.queue_free()
	await process_frame
	print("SHARING_LIBRARY checks=", checks, " failures=", failures)
	quit(1 if failures else 0)
