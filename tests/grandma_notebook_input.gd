extends "res://tests/five_day_playthrough.gd"
const Notebook = preload("res://scripts/campaign/grandma_notebook.gd")
const OPEN_AT := [2, 4, 6, 8, 12]

var journal_cues: Array[String] = []
var visits := 0

func key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame

func current_id() -> String:
	return str(node("JournalLeafContent").get_meta("entry_id", ""))

func check_page(page: int, locale: String) -> void:
	var id := "p%02d" % page
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign/grandma_journal/" + id + ".json"))
	verify(current_id() == id and int(data.day) <= int(host.campaign.journey.state.day), "only the requested unlocked entry is mounted: " + id)
	verify(node("GrandmaNotebookTitle") == null, "the diary starts with its body, without a page heading: " + id)
	var sheet := node("GrandmaNotebookArtwork") as TextureRect
	verify(sheet.texture == Notebook.DAY_PAPERS[int(data.day) - 1] and sheet.material == null, "uncoated authored paper for " + id)
	var art := node("JournalCollage") as TextureRect
	var accent := node("JournalAccent") as TextureRect
	verify(art != null and art.texture != null, "the feature clipping renders in " + id)
	verify(accent == null, "no unrelated strip on the opposite leaf")
	var rule: Array = Notebook.COMPOSITIONS[page-1]
	var primary_side := int(rule[1])
	verify(Notebook.PRINT_AREA[primary_side].grow(1).encloses(art.get_rect()), "feature is on its leaf")
	if page != 2:
		var aspect := art.size.x / art.size.y
		verify(aspect >= .75 and aspect <= 1.45, "the keepsake retains a substantial portrait or landscape format: " + id)
		verify(art.size.y >= 290, "the main illustration has room before the paragraphs are placed: %s %s %s" % [id, locale, art.size])
	else:
		var stamp := node("JournalMapClipping") as Control
		verify(stamp != null and art.get_rect().intersects(stamp.get_rect()), "postage overlaps the actual map edge")
	var number := node("JournalPageNumber") as Label
	verify(number != null and number.text == "%02d" % page, "printed page number follows the text")
	if number and page in [2, 5]:
		verify(number.get_rect().end.x < 1090, "number clears the checked tape")
	var prior: Array[Rect2] = []
	for i in data[locale].size():
		var block := node("JournalParagraph%02d" % i) as RichTextLabel
		if not verify(block != null, "paragraph exists: %s %s %d" % [id, locale, i]): continue
		var runs: Array[RichTextLabel] = [block]
		var rest := node("JournalParagraph%02dContinued" % i) as RichTextLabel
		if rest: runs.append(rest)
		var copy := PackedStringArray()
		for run in runs:
			var bounds := run.get_rect()
			var side := int(i >= int(Notebook.COMPOSITIONS[page - 1][0]))
			verify(bounds.end.x <= 724 if side == 0 else bounds.position.x >= 870, "binding is clear of the ink")
			verify(Notebook.PRINT_AREA[side].grow(1).encloses(bounds), "inside paper: %s %s %d %s" % [id, locale, i, bounds])
			verify(run.get_content_height() <= run.size.y, "fully printed: %s %s %d" % [id, locale, i])
			if locale == "zh":
				for pos in range(1, run.text.length()):
					if run.text[pos] in "，。！？、：；）】》”’…":
						verify(run.get_character_line(pos) == run.get_character_line(pos - 1), "punctuation with prior word %s %d %s" % [id,i,run.text.substr(maxi(0, pos - 3), 4)])
			copy.append(run.get_parsed_text())
			verify(not bounds.intersects(art.get_rect()) and (accent == null or not bounds.intersects(accent.get_rect())), "ink clear of clippings: %s %s %d" % [id, locale, i])
			for other: Rect2 in prior: verify(not bounds.intersects(other), "paragraphs stay apart")
			prior.append(bounds)
		var separator := " " if locale == "en" else ""
		verify(separator.join(copy) == data[locale][i], "original manuscript after the line break")

	if page == 2: verify(node("JournalMapClipping") != null, "map keeps its coastal postage stamp")
	if page == 12 and art:
		var words := ["bread", "oranges", "soap"] if locale == "en" else ["面包", "橙子", "肥皂"]
		var labels := art.get_children()
		verify(labels.size() == words.size(), "only the three legible items are printed")
		for i in mini(labels.size(), words.size()):
			var item := labels[i] as Label
			verify(item != null and item.text == words[i], "grocery item in manuscript language")
			if item: verify(Rect2(Vector2.ZERO, art.size).encloses(item.get_rect()), "grocery handwriting fits its slip")


func open_from_bag() -> void:
	host._bag("campaign:notebook", false, true)
	await settle(.3)
	verify(node("GrandmaNotebookCover") != null, "supplied closed cover is visible in the actual bag")
	var target := ""
	for index: int in host._bag_entries.size():
		if host._bag_entries[index].id == "campaign:notebook":
			target = host._bag_slots[index].name
	if not verify(not target.is_empty(), "carried notebook has its own hit area"): return
	await click(target)
	verify(is_instance_valid(host.modal) and host.modal.name == "GrandmaNotebook", "bag input opens the actual notebook")
	var clasp := node("JournalClasp")
	var cover := node("JournalCoverEdge")
	var binding := node("JournalBinding")
	visits += 1
	journal_cues.clear()
	if visits == 1:
		verify(clasp.is_visible_in_tree() and not cover.is_visible_in_tree() and not node("JournalLeafContent").is_visible_in_tree(), "a fastened cover comes out of the bag on first use")
		await shot("01-fastened")
		await click_at(Vector2(845, 580))
		await key(KEY_RIGHT)
		verify(binding.state == binding.State.FASTENED and current_id() == "p01", "the front and page keys cannot bypass the fastener")
		var snap := clasp.get_global_rect().get_center()
		await slide_on_desk(snap, snap + Vector2(19, 0))
		verify(binding.release_amount == 0 and journal_cues.is_empty(), "an incomplete pull reseats the snap silently")
		await slide_on_desk(snap, snap + Vector2(96, -7))
		await settle(.47)
		verify(binding.state == binding.State.LOOSE and not node("JournalLeafContent").is_visible_in_tree(), "releasing the snap leaves the cover shut")
		verify(journal_cues == ["journal_clasp"], "one snap cue and no cover sound precedes the second gesture")
		await shot("02-unfastened")
		var edge := cover.get_global_rect().get_center()
		await slide_on_desk(edge, edge + Vector2(-42, 2))
		await settle(.16)
		verify(is_zero_approx(binding.lift), "the partially lifted cover settles flat: %s" % binding.lift)
		verify(journal_cues == ["journal_clasp"], "short lift has no second impact: %s" % str(journal_cues))
		await slide_on_desk(edge, edge + Vector2(-280, -15))
	else:
		verify(cover.is_visible_in_tree() and not clasp.is_visible_in_tree(), "the closed notebook comes out already unfastened")
		await click("JournalCoverEdge")
	await settle(.82)
	verify(binding.state == binding.State.READING and node("JournalLeafContent").is_visible_in_tree(), "lifting the cover opens the spread")
	verify(journal_cues == (["journal_clasp", "journal_cover"] if visits == 1 else ["journal_cover"]), "one distinct material cue for each completed gesture")
	if visits == 1: await shot("03-open")
	var art := node("GrandmaNotebookArtwork") as TextureRect
	verify(art != null and art.texture == Notebook.OPEN and is_equal_approx(art.size.x / art.size.y, float(Notebook.OPEN.get_width()) / Notebook.OPEN.get_height()), "supplied interior is shown at original proportions")

func run() -> void:
	if not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(evidence)
	root.unfocusable = true
	root.content_scale_size = Vector2i(1600, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size = Vector2i(1280, 720)
	if "--small" in OS.get_cmdline_user_args():
		root.mode = Window.MODE_WINDOWED
		root.size = Vector2i(960, 540)
	host = Host.new()
	host.allow_display_changes = false
	root.add_child(host)
	host.size = Vector2(1600, 900)
	host.core.new_game()
	verify(host.campaign.journey.new_journey(), "the campaign has an isolated save")
	host.campaign.journey.state.intro_seen = true
	host._post_office_room()
	Notebook.show_book(host)
	verify(not is_instance_valid(host.modal), "the book is unavailable before it is obtained")
	for event: Dictionary in host.campaign.journey.catalog.events:
		for step: Dictionary in event.steps:
			if step.get("gives", {}).has("notebook"):
				host.campaign.journey.state.evidence.notebook = step.gives.notebook
	host.sound.cue_played.connect(func(kind: String, _sample: String):
		if kind.begins_with("journal_"): journal_cues.append(kind))
	await open_from_bag()
	if node("JournalLeafContent") == null:
		quit(2)
		return
	await settle(.3)
	var original: String = current_id()
	for index in OPEN_AT.size():
		host.campaign.journey.state.day = index + 1
		await settle(.32)
		verify(current_id() == original, "newly opened day leaves the reader on the current page")
		for day in OPEN_AT.size():
			verify(node("JournalDay%d" % (day + 1)).disabled == (day > index), "day %d exposes only the eligible tabs" % (index + 1))
		await shot("milestone_day_%d" % (index + 1))
		if index < OPEN_AT.size() - 1:
			await click("JournalDay%d" % (index + 2))
			verify(current_id() == original, "disabled tab cannot jump forward")
		var max_page: int = OPEN_AT[index]
		for turn in max_page + 1: await key(KEY_RIGHT)
		original = "p%02d" % max_page
		verify(current_id() == original, "repeated key presses stop at the day cap")
		await click("JournalNext")
		verify(current_id() == original, "pressing the last page corner preserves the unlocked limit")
		await slide_on_desk(Vector2(1320, 744), Vector2(284, 737))
		verify(current_id() == original, "dragging from a page corner cannot skip the limit")
		await shot("day_%d_last_page" % (index + 1))
	var journey = host.campaign.journey
	verify(journey.save(), "day five saved")
	var state_before := JSON.stringify(journey.state)
	await key(KEY_ESCAPE)
	await settle(.35)
	verify(is_instance_valid(host.modal) and host.modal.name=="CampaignSatchel", "Escape returns to the bag the journal came from")
	verify(JSON.stringify(journey.state) == state_before, "reading and closing do not change the campaign")
	journey.state.clear()
	verify(journey.load_journey() and int(journey.state.day) == 5, "saved unlock day survives reloading from disk")
	await open_from_bag()
	for page in range(1, 13):
		for locale: String in ["zh", "en"]:
			host.preferences.set_value("language", locale)
			await process_frame
			check_page(page, locale)
			await settle(.24)
			await shot("page_%02d_%s" % [page, locale])
		if page < 12: await key(KEY_RIGHT)
	for width: int in [1920, 2560]:
		root.size = Vector2i(width, width * 9 / 16)
		await settle(.26)
		for locale: String in ["zh", "en"]:
			host.preferences.set_value("language", locale)
			await process_frame
			check_page(12, locale)
			await shot("page_12_%s_%d" % [locale, width])
	await click("JournalDay1")
	verify(current_id() == "p01", "the first day's pages remain available after save reload")
	await click("CloseGrandmaNotebook")
	await settle(.35)
	verify(is_instance_valid(host.modal) and host.modal.name == "CampaignSatchel", "the notebook cross returns to the bag")
	await key(KEY_ESCAPE)
	await settle(.35)
	Notebook.show_book(host)
	await settle(.35)
	await key(KEY_ENTER)
	await key(KEY_ENTER)
	await settle(.82)
	verify(node("JournalBinding").state == Notebook.Binding.State.READING, "after first use, one keyboard activation opens the notebook")
	await key(KEY_ESCAPE)
	await settle(.35)
	verify(not is_instance_valid(host.modal), "Escape puts away the unfastened notebook")
	await key(KEY_J)
	verify(host.modal.name == "GrandmaNotebook", "J opens the carried original directly")
	host._close()
	var icon := node("OpenBook")
	verify(icon.texture_normal == Notebook.CLOSED, "the toolbar shows the actual owned cover")
	await click("OpenBook")
	verify(host.modal.name == "GrandmaNotebook", "the live HUD book icon opens the carried original")
	host._close()
	host.sound.shutdown()
	await settle(.35)
	host.queue_free()
	await process_frame
	await process_frame
	FileAccess.open(evidence.path_join("receipt.json"), FileAccess.WRITE).store_string(JSON.stringify({"checks": checks, "failures": errors}, "  "))
	print("GRANDMA_NOTEBOOK ", checks, " checks / ", errors.size(), " failures")
	quit(0 if errors.is_empty() else 1)
