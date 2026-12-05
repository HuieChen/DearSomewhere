extends "res://tests/five_day_playthrough.gd"
const Notebook = preload("res://scripts/campaign/grandma_notebook.gd")
const OPEN_AT := [2, 4, 6, 8, 12]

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
	var left := node("GrandmaNotebookEntry") as RichTextLabel
	var right := node("GrandmaNotebookContinuation") as RichTextLabel
	var tail := node("GrandmaNotebookTail") as RichTextLabel
	var blocks: Array[RichTextLabel] = [left, right]
	if tail != null:
		blocks.append(tail)
	var copy := PackedStringArray()
	var art := node("JournalCollage") as TextureRect
	var accent := node("JournalAccent") as TextureRect
	var paper := node("JournalPaper") as TextureRect
	verify(art != null and art.texture != null, "collage renders: " + id)
	verify(accent != null and accent.texture != null, "the small decoration is present: " + id)
	verify(paper != null and paper.texture != null, "torn paper and ink layers render: " + id)
	for block: RichTextLabel in blocks:
		copy.append(block.get_parsed_text())
		verify(block.get_content_height() <= block.size.y,
			"%s %s %s fits: %d/%.0f" % [id, locale, block.name, block.get_content_height(), block.size.y])
		verify(not block.get_rect().intersects(art.get_rect()) and not block.get_rect().intersects(accent.get_rect()),
			"paper and body occupy separate areas: %s %s" % [id, block.name])
	verify("\n\n".join(copy) == "\n\n".join(PackedStringArray(data[locale])), "the whole body stays in manuscript order in " + locale)
	if page == 2:
		verify(node("JournalMapClipping") != null and node("JournalLeafContent").get_child_count() == 7, "map shows paper art without number pins or a legend")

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
	verify(not is_instance_valid(host.modal), "Escape returns to the playable scene")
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
	verify(not is_instance_valid(host.modal), "the visible cross closes the notebook")
	Notebook.show_book(host)
	await settle(.35)
	await key(KEY_ENTER)
	await settle(.35)
	verify(not is_instance_valid(host.modal), "keyboard activates the close control")
	host.campaign.journal()
	verify(host.modal.name == "CampaignJournal", "the general town journal remains separate")
	host._close()
	host.sound.shutdown()
	await settle(.35)
	host.queue_free()
	await process_frame
	await process_frame
	FileAccess.open(evidence.path_join("receipt.json"), FileAccess.WRITE).store_string(JSON.stringify({"checks": checks, "failures": errors}, "  "))
	print("GRANDMA_NOTEBOOK ", checks, " checks / ", errors.size(), " failures")
	quit(0 if errors.is_empty() else 1)
