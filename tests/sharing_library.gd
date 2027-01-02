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
var fashion_only := false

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
		elif arg == "--qa-fashion-only":
			fashion_only = true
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
	# Plates are rotated around their own centres. Use the real hit point,
	# including the host canvas transform, rather than faking button signals.
	var pos := button.get_global_transform_with_canvas() * (button.size * .5)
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

func _corners(tag: String) -> void:
	var canvas := reader.get_global_transform_with_canvas()
	_mouse(canvas * Vector2(1411, 729), true)
	await process_frame
	var motion := InputEventMouseMotion.new()
	motion.position = canvas * Vector2(1211, 634)
	motion.global_position = motion.position
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion, true)
	await process_frame
	check(is_instance_valid(reader.lift) and reader.page == 1 and saved.page == 1, tag + " / holding a corner does not save the next page")
	_mouse(motion.position, false)
	await _wait_turn()
	check(reader.page == 2 and saved.page == 2 and reader.mark == 1, tag + " / turn from the lower right corner")
	_mouse(canvas * Vector2(181, 729), true)
	await process_frame
	_mouse(canvas * Vector2(181, 729), false)
	await _wait_turn()
	check(reader.page == 1 and saved.page == 1 and reader.sheet.has_node("TuckedMark"), tag + " / tap left corner to go back")

func _caption(panel: Control, words: String) -> bool:
	for label: Label in panel.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and label.text == words and label.accessibility_name == words:
			return label.get_visible_line_count() >= label.get_line_count()
	return false

func _recipe_print(tag: String, number: int) -> void:
	if number >= reader.last:
		return
	var entry: Dictionary = reader._recipe(reader.data.entries[number - 1])
	var language_index := int(reader.en)
	var line := str(entry.ingredients[language_index])
	check(_caption(reader.sheet, line) and not line.contains("{ml}"), tag + " / quantities")
	if number == 4:
		check(line.contains("250") and _caption(reader.sheet, entry.title[language_index]), tag + " / kitchen serving")
	var bottom := 139.0
	for i in 3:
		var label := reader.sheet.get_node("RecipeStep%d" % (i + 1)) as Label
		check(label.text == str(entry.method[language_index]).get_slice("\n", i) and label.position.y >= bottom, tag + " / steps in order")
		bottom = label.get_rect().end.y
	check(bottom <= (537.0 if number == 4 else 735.0), tag + " / clear of note and folio")

func _insert(tag: String, number: int) -> void:
	var notes := reader.sheet.find_children("RaeInsert", "Control", true, false)
	var corners := reader.sheet.find_children("FoldCorner", "", true, false)
	check(notes.size() == int(number == 2) and corners.size() == int(number == 2), tag + " / only one marked spread")
	if number == 2 and notes.size() == 1 and corners.size() == 1:
		var corner := corners[0] as Polygon2D
		check(is_instance_valid(corner) and corner.is_visible_in_tree() and notes[0].is_ancestor_of(corner), tag + " / fold belongs to the insert")
		if is_instance_valid(corner):
			var slip := notes[0] as Control
			check(corner.polygon.size() >= 3 and Geometry2D.triangulate_polygon(corner.polygon).size() >= 3, tag + " / nonempty corner")
			for point: Vector2 in corner.polygon:
				check(Rect2(Vector2.ZERO, slip.size).has_point(corner.transform * point), tag + " / fold stays on the note")
		check(_caption(notes[0], reader.data.entries[1].note[int(reader.en)]), tag + " / ribbon note in the current language")

func _region(pic: Texture2D, id: String) -> bool:
	var spec: Array = Library.Art.ATLAS.data.get(id, [])
	if spec.size() != 5 or not pic is AtlasTexture:
		return false
	var image := pic as AtlasTexture
	return image.atlas != null and image.atlas.resource_path.get_file() == spec[0] + ".png" and image.filter_clip and image.region == Rect2(spec[1], spec[2], spec[3], spec[4])

func _place(tag: String, number: int, snapshot: Dictionary) -> void:
	check(not ended and not is_instance_valid(reader.proof) and reader.page == number and reader.mark == 1 and saved == snapshot, tag + " / back to the same spread without changing the bookmark")
	check(reader.sheet.is_visible_in_tree() and reader.sheet.can_process() and reader.bar.can_process(), tag + " / controls usable again")
	_insert(tag, number)

func _other_page(tag: String, number: int, plate: Button, caption: String) -> void:
	var before := saved.duplicate(true)
	await _tap(plate)
	check(is_instance_valid(reader.proof), tag + " / enlarge second look")
	if not is_instance_valid(reader.proof):
		return
	check(_caption(reader.proof, caption) and reader.proof.find_child("SwapSample", true, false) == null, tag + " / ordinary picture retains its caption")
	var back := reader.proof.find_child("BackToPage", true, false) as Button
	check(is_instance_valid(back), tag + " / physical return target")
	if is_instance_valid(back):
		await _tap(back)
	else:
		await _key(KEY_ESCAPE)
	_place(tag, number, before)

func _compare(tag: String, number: int, right: bool, plate: Button, first: String, other: String) -> void:
	var pin := first.begins_with("rosette_")
	var labels := ["换袖色", "Swap sleeves"] if number == 1 else ["换双鞋", "Try the other pair"]
	if pin:
		labels = ["看背扣", "See the pin"]
	var before := saved.duplicate(true)
	await _tap(plate)
	check(is_instance_valid(reader.proof), tag + " / open " + first)
	if not is_instance_valid(reader.proof):
		return
	var swap := reader.proof.find_child("SwapSample", true, false) as Button
	var sample := reader.proof.find_child("Sample", true, false) as TextureRect
	var back := reader.proof.find_child("BackToPage", true, false) as Button
	if not is_instance_valid(swap) or not is_instance_valid(sample) or not is_instance_valid(back):
		check(false, tag + " / missing detail controls")
		await _key(KEY_ESCAPE)
		return
	var face: String = labels[int(reader.en)]
	check(swap.text == face and swap.accessibility_name == face, tag + " / side-specific button " + face)
	check(sample.get_meta("look") == first and _region(sample.texture, first), tag + " / initial atlas region " + first)
	var fixed := {}
	if not pin:
		for image: TextureRect in sample.get_parent().find_children("*", "TextureRect", false, false):
			for accessory: String in (["shorts", "hair_stars"] if number == 1 else ["skirt", "sling_bag"]):
				if _region(image.texture, accessory):
					fixed[accessory] = image
		check(fixed.size() == 2, tag + " / two matching accessories")
	await _tap(swap)
	var reverse: String = ("See the front" if reader.en else "看正面") if pin else face
	check(sample.get_meta("look") == other and _region(sample.texture, other) and reader.page == number, tag + " / other atlas region " + other)
	check(swap.text == reverse and swap.accessibility_name == reverse, tag + " / reverse label " + reverse)
	for id: String in fixed:
		check(is_instance_valid(fixed[id]) and fixed[id].is_visible_in_tree() and _region(fixed[id].texture, id), tag + " / unchanged " + id)
	_fit(tag + " / detail", reader.proof)
	await frame(tag + ("-other-right-" if right else "-other-") + str(number))
	if right:
		# Leave the second outfit visible. Returning to the page must not
		# require a second swap or commit that preview as a new illustration.
		check(back.accessibility_name == ("Back to the page" if reader.en else "回到书页"), tag + " / back label")
		await _tap(back)
		_place(tag, number, before)
		if is_instance_valid(reader.proof):
			await _key(KEY_ESCAPE)
			return
		await _tap(plate)
		check(is_instance_valid(reader.proof), tag + " / same plate reopens")
		if not is_instance_valid(reader.proof):
			return
		var reset := reader.proof.find_child("Sample", true, false) as TextureRect
		check(is_instance_valid(reset) and reset.get_meta("look") == first and _region(reset.texture, first), tag + " / published look on reopening")
	else:
		await _tap(swap)
		check(swap.text == face and sample.get_meta("look") == first and _region(sample.texture, first), tag + " / restore original")
	await _key(KEY_ESCAPE)
	_place(tag, number, before)

func _fashion(tag: String, number: int) -> void:
	_insert(tag, number)
	if number == reader.last:
		return
	var entry: Dictionary = reader.data.entries[number - 1]
	check(_caption(reader.sheet, entry.caption[int(reader.en)]), tag + " / style detail")
	check(_caption(reader.sheet, entry.note[int(reader.en)]), tag + " / facing caption")
	var buttons := reader.sheet.find_children("View*", "Button", false, false)
	check(buttons.size() == entry.looks[0].size() + entry.looks[1].size(), tag + " / every plate has a hit target")
	var index := 0
	for side in 2:
		var caption: String = (entry.left if side == 0 else entry.right)[int(reader.en)]
		check(_caption(reader.sheet, caption), tag + " / " + caption)
		for i in entry.looks[side].size():
			if index >= buttons.size():
				return
			var item: String = entry.looks[side][i]
			var plate := buttons[index] as Button
			index += 1
			var picture := reader.sheet.get_child(plate.get_index() - 1) as TextureRect
			check(is_instance_valid(picture) and _region(picture.texture, item), tag + " / printed " + item)
			check(plate.accessibility_name == ("Enlarge · " if reader.en else "放大 · ") + caption, tag + " / " + item + " caption")
			if i == 0 and number in [1, 6]:
				await _compare(tag, number, side == 1, plate, item, entry.looks[1 - side][0])
			elif item in ["rosette_rae", "rosette_nao"]:
				await _compare(tag, number, side == 1, plate, item, item + "_back")
			elif side == 1 and i == 0:
				await _other_page(tag, number, plate, caption)
	if number == 2:
		for target: bool in [not reader.en, reader.en]:
			await _tap(reader.bar.get_node("SwitchLanguage"))
			check(reader.en == target and reader.page == 2 and reader.mark == 1, tag + " / read Rae's note in place")
			_insert(tag, number)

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
	for direction: int in [1, -1]:
		var transform := reader.get_global_transform_with_canvas()
		_mouse(transform * Vector2(1410, 400), true)
		move = InputEventMouseMotion.new()
		move.position = transform * Vector2(1360, 400)
		move.global_position = move.position
		move.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(move, true)
		_mouse(move.position, false)
		check(reader.settling and reader.page == 1, tag + " / short pull returns to current spread")
		await _key(KEY_RIGHT if direction > 0 else KEY_LEFT)
		await _wait_turn()
		check(reader.page == 1 + direction and saved.page == reader.page, tag + " / input during cancelled turn")
		await _key(KEY_LEFT if direction > 0 else KEY_RIGHT)
		await _wait_turn()
		check(reader.page == 1 and reader.mark == 1, tag + " / back to the bookmark")
	if id == "fashion":
		await _corners(tag)
	for i in range(1, last + 1):
		if i != 1:
			await _key(KEY_RIGHT)
			await _wait_turn()
		check(reader.page == i and saved.get("page", -1) == i, tag + " / spread " + str(i))
		_fit(tag, reader.sheet)
		if id == "fashion":
			await _fashion(tag, i)
		if id == "food":
			_recipe_print(tag, i)
			check(reader.sheet.has_node("SaltInMargin") == (i == 4), "salt note attached to its recipe")
			if i == 4 and reader.sheet.has_node("SaltInMargin"):
				check(_caption(reader.sheet.get_node("SaltInMargin"), reader.data.entries[3].note[int(english)]), tag + " / salt note in the current language")
		await frame(tag + "-" + str(i))
		await _tap(reader.bar.get_node("LargerPrint"))
		_fit(tag + "/large", reader.sheet)
		check(reader.large, tag + " larger")
		if id == "fashion":
			_insert(tag + "/large", i)
		if id == "food":
			_recipe_print(tag + "/large", i)
		await _tap(reader.bar.get_node("LargerPrint"))
		if i == 1 and id != "fashion":
			var plate := reader.sheet.find_child("View*", true, false) as Button
			if is_instance_valid(plate):
				await _tap(plate)
				check(is_instance_valid(reader.proof), tag + " enlarged art")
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
		if fashion_only:
			await _book("fashion", english)
			continue
		for book in ["fables", "fashion", "food"]:
			await _book(book, english)
		await _shop(english)
	host.queue_free()
	await process_frame
	print("SHARING_LIBRARY checks=", checks, " failures=", failures)
	quit(1 if failures else 0)
