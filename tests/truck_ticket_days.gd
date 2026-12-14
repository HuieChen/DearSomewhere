extends SceneTree
## Exercise the real window-sized note with each authored guest and day, independent of the random queue.
const Note = preload("res://modules/restaurant/ui/customer_order_paper.gd")
const Guests = preload("res://modules/restaurant/domain/truck_guests.gd")
const Requests = preload("res://modules/restaurant/domain/guest_requests.gd")
const Words = preload("res://modules/restaurant/ui/local_words.gd")
var checks := 0
var failures: Array[String] = []
var dates: Array[Dictionary] = []
var who := ""
var requests_checked := 0
var front_overflow: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures.append(who + " " + label)

func fits(line: Label) -> bool:
	return line.get_theme_font("font").get_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		line.get_theme_font_size("font_size")).x <= line.size.x

func run() -> void:
	var out := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="): out = arg.trim_prefix("--qa-out=")
	if out.is_empty(): quit(2);return
	var session = preload("res://modules/restaurant/domain/kitchen_session.gd").new()
	session.setup()
	# Separate typography review, independent of the full kitchen input route.
	var samples := Control.new()
	samples.position = Vector2(32,32)
	root.add_child(samples)
	var sample_count := 0
	for en in [false, true]:
		var note := Note.new()
		note.on_window = true
		note.english = en
		note.size = Vector2(159, 208)
		note.page_lines = 5
		root.add_child(note)
		note.update_window_note({}, "")
		await process_frame
		check(note.oil_warning.visible and note.body.text.begins_with("After use," if en else "用完关火。"), "cleanup instructions are not a live stove status")
		check(note.body.get_line_count() <= note.page_lines and note.focus_mode == Control.FOCUS_NONE, "the quiet kitchen notice fits one side")
		for day in range(1, 6):
			var guests := Guests.profiles(session.customers, day, en)
			var ids := PackedStringArray()
			var first := Requests.first_orders(guests, en)
			check(first.size() == 2, "both first orders are available on this day")
			for special: Dictionary in first:
				who = "%s / %d / first %s" % ["en" if en else "zh", day, special.id]
				special.preferences_known = true
				var first_name: String = Words.english(str(special.name)) if en else str(special.name)
				note.update_window_note(special, Requests.conversation(special, 1), false, first_name)
				await process_frame
				requests_checked += 1
				check(note._taste_line == note.page_lines and note.body.text.begins_with(str(special.quote)), "the chosen first dish is complete without a page turn")
				check(note.full_text.contains(note.oil_warning.text), "the separate safety message is retained")
				note._activate_window_note()
				check(note.body.lines_skipped == note._taste_line and fits(note.heading), "read first-dish details without cropping the name")
			for guest: Dictionary in guests:
				who = "%s / %d / %s" % ["en" if en else "zh", day, guest.id]
				ids.append(guest.id)
				var name: String = Words.english(str(guest.name)) if en else str(guest.name)
				var request := str(guest.quote)
				var recipe := "Sunday soup" if en else "星期天的汤"
				guest.preferences_known = false
				if guest.brief_kind == "recipe": guest.ordered_recipe = {"title": recipe}
				var tip := Requests.conversation(guest, 1)
				note.update_window_note(guest, tip, false, name)
				await process_frame
				check(note.can_ask_guest and not note.body.text.contains(request) and not note.body.text.contains(recipe), "no early answer")
				check(note.body.text.is_empty() and note.oil_warning.visible and note.footer.text == ("Ask about tastes" if en else "问问客人的口味"), "the very first click is the question")
				check(note.heading.text == name and fits(note.heading), "guest fits")
				if guest.id == "zhou_xiaoliu":
					check(name == ("Saturday" if en else "周晓六"), "the order uses her application name")
				guest.preferences_known = true
				note.update_window_note(guest, tip, false, name)
				await process_frame
				check(not note.can_ask_guest and note.body.lines_skipped == 0 and note.body.text.begins_with(request), "spoken request appears first")
				check(note.body.text.contains(tip) and note.body.text.contains(note.oil_warning.text), "advice is still available")
				check(not guest.has("ordered_recipe") or note.body.text.contains(recipe), "requested recipe can be checked")
				if guest.has("ordered_recipe"):
					check(note.body.text.count(recipe) == 1, "a remembered dish is named only once")
				if en and ((day == 1 and guest.id in ["maya", "chenyuan", "yuxingqing"]) or (day == 2 and guest.id == "zhou_xiaoliu")):
					var page := ColorRect.new()
					page.color = Color("fff3d1")
					page.size = Vector2(177,230)
					page.position.x = sample_count * 190
					samples.add_child(page)
					var sample := Note.new()
					sample.english = true
					sample.on_window = true
					sample.size = note.size
					sample.position = Vector2(9,11)
					sample.page_lines = 5
					page.add_child(sample)
					sample.update_window_note(guest, tip, false, name)
					sample_count += 1
				var front_lines := note._taste_line if note._taste_line >= 0 else note._care_line
				requests_checked += 1
				if front_lines != note.page_lines:
					front_overflow.append("%s / %s / starts=%d capacity=%d height=%d" % [who, request, front_lines, note.page_lines, note.body.get_line_height()])
				var line_px := note.body.get_line_height()
				var spacing := note.body.get_theme_constant("line_spacing")
				check(line_px + spacing >= 21 and note.page_lines * line_px + (note.page_lines - 1) * spacing <= note.footer.position.y - note.body.position.y - 8, "measured lines fit without overlapping the footer")
				check(front_lines == note.page_lines, "the whole request has a face of its own")
				check(note._care_line >= front_lines and note._care_line % note.page_lines == 0, "care instructions have a separate face")
				check(note.body.get_theme_font_size("font_size") >= 18, "legible order lettering")
				check(not note.full_text.contains("\n\n\n") and note.full_text.contains(request), "screen reader transcript has no pagination padding")
				check(note.footer.text == ("More details  ›" if en else "口味细节  ›"), "the first turn describes only optional detail")
				var pages := ceili(float(note.body.get_line_count()) / note.page_lines)
				check(pages >= 2 and pages <= 12, "bounded paper")
				for page in pages:
					check(fits(note.footer) and not note.footer.text.is_empty(), "legible page turn")
					check(fits(note.heading) and note.heading.position.x + note.heading.size.x <= note.size.x, "the return mark never crops the guest's name")
					check((note.heading.position.x > 0.0) == (page > 0), "return mark only on the back")
					var line := note.body.lines_skipped
					note.update_window_note(guest, tip, false, name)
					check(note.body.lines_skipped == line and line == page * note.page_lines, "reading survives the HUD update")
					note._activate_window_note()
				check(note.body.lines_skipped == 0, "last page comes back to the request")
			check(not ids.is_empty(), "resident list present")
			dates.append({"day": day, "locale": "en" if en else "zh", "profiles": Array(ids)})
		note.queue_free()
		await process_frame
	check(sample_count == 4, "all four long English requests are present for visual review")
	if DisplayServer.get_name() != "headless":
		root.content_scale_size = Vector2i(820, 460)
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("long-requests.png"))
	samples.queue_free()
	var receipt := {"dates": dates, "checks": checks, "failures": failures, "requests": requests_checked, "overflow":front_overflow}
	FileAccess.open(out.path_join("tickets.json"), FileAccess.WRITE).store_string(JSON.stringify(receipt, "  "))
	print("TRUCK_TICKETS checks=", checks, " failures=", failures)
	quit(0 if failures.is_empty() else 1)
