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
	for en in [false, true]:
		var note := Note.new()
		note.on_window = true
		note.english = en
		note.size = Vector2(159, 208)
		note.page_lines = 5
		root.add_child(note)
		for day in range(1, 6):
			var guests := Guests.profiles(session.customers, day, en)
			var ids := PackedStringArray()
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
				guest.preferences_known = true
				note.update_window_note(guest, tip, false, name)
				await process_frame
				check(not note.can_ask_guest and note.body.lines_skipped == 0 and note.body.text.begins_with(request), "spoken request appears first")
				check(note.body.text.contains(tip) and note.body.text.contains(note.oil_warning.text), "advice is still available")
				check(not guest.has("ordered_recipe") or note.body.text.contains(recipe), "requested recipe can be checked")
				if guest.has("ordered_recipe"):
					check(note.body.text.count(recipe) == 1, "a remembered dish is named only once")
				var pages := ceili(float(note.body.get_line_count()) / note.page_lines)
				check(pages >= 2 and pages <= 12, "bounded paper")
				for page in pages:
					check(fits(note.footer) and not note.footer.text.is_empty(), "legible page turn")
					var line := note.body.lines_skipped
					note.update_window_note(guest, tip, false, name)
					check(note.body.lines_skipped == line and line == page * note.page_lines, "reading survives the HUD update")
					note._activate_window_note()
				check(note.body.lines_skipped == 0, "last page comes back to the request")
			check(not ids.is_empty(), "resident list present")
			dates.append({"day": day, "locale": "en" if en else "zh", "profiles": Array(ids)})
		note.queue_free()
		await process_frame
	var receipt := {"dates": dates, "checks": checks, "failures": failures}
	FileAccess.open(out.path_join("tickets.json"), FileAccess.WRITE).store_string(JSON.stringify(receipt, "  "))
	print("TRUCK_TICKETS checks=", checks, " failures=", failures)
	quit(0 if failures.is_empty() else 1)
