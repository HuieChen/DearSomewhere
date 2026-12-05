extends "res://tests/five_day_playthrough.gd"
const Notebook = preload("res://scripts/campaign/grandma_notebook.gd")

func key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame
	await settle(.35)

func run() -> void:
	if not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(evidence)
	root.unfocusable = true
	root.content_scale_size = Vector2i(1600, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	host = Host.new()
	host.allow_display_changes = false
	root.add_child(host)
	host.size = Vector2(1600, 900)
	host.core.new_game()
	host.campaign.journey.new_journey()
	host.campaign.journey.state.intro_seen = true
	host._post_office_room()
	Notebook.show_book(host)
	verify(not is_instance_valid(host.modal), "notebook cannot be opened before it is obtained")
	var notebook_text := ""
	var related_text := ""
	for event: Dictionary in host.campaign.journey.catalog.events:
		for step: Dictionary in event.steps:
			notebook_text = str(step.get("gives", {}).get("notebook", notebook_text))
			related_text = str(step.get("gives", {}).get("arthur_thursday", related_text))
	verify(not notebook_text.is_empty() and not related_text.is_empty(), "fixtures use the existing authored records")
	host.campaign.journey.state.evidence.notebook = notebook_text
	for locale: String in ["zh", "en"]:
		host.preferences.values.language = locale
		for width: int in [1280, 1920, 2560]:
			root.size = Vector2i(width, width * 9 / 16)
			host._bag("campaign:notebook", false, true)
			await settle(.4)
			verify(node("GrandmaNotebookCover") != null, "supplied closed cover is visible in bag")
			var target := ""
			for index: int in host._bag_entries.size():
				if host._bag_entries[index].id == "campaign:notebook":
					target = host._bag_slots[index].name
			verify(not target.is_empty(), "carried notebook has its own hit area")
			await click(target)
			verify(is_instance_valid(host.modal) and host.modal.name == "GrandmaNotebook", "bag click opens the actual notebook")
			var art := node("GrandmaNotebookArtwork") as TextureRect
			verify(art != null and is_equal_approx(art.size.x / art.size.y, float(Notebook.OPEN.get_width()) / Notebook.OPEN.get_height()), "open artwork retains source proportions")
			var entry := node("GrandmaNotebookEntry") as RichTextLabel
			verify(entry != null and Notebook.LEFT_PAGE.encloses(Rect2(entry.position, entry.size)), "writing stays on the left paper")
			verify(node("GrandmaNotebookRelated") == null, "undiscovered related clue is hidden")
			verify(entry.text.contains("Thursday") if locale == "en" else entry.text == notebook_text, "existing record uses the selected language")
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(evidence.path_join("notebook_%s_%d.png" % [locale, width]))
			var state_before := JSON.stringify(host.campaign.journey.state)
			await key(KEY_ESCAPE)
			verify(not is_instance_valid(host.modal), "Escape returns to the playable scene")
			verify(JSON.stringify(host.campaign.journey.state) == state_before, "reading and closing never change progress")
	# Previously obtained evidence is shown without unlocking any new record.
	host.campaign.journey.state.evidence.arthur_thursday = related_text
	Notebook.show_book(host)
	await settle(.35)
	verify(node("GrandmaNotebookRelated") != null, "obtained related record is shown on the other leaf")
	await click("CloseGrandmaNotebook")
	await settle(.35)
	verify(not is_instance_valid(host.modal), "visible cross closes the notebook")
	Notebook.show_book(host)
	await settle(.35)
	await key(KEY_ENTER)
	verify(not is_instance_valid(host.modal), "keyboard can activate the focused close control")
	host.campaign.journal()
	verify(host.modal.name == "CampaignJournal", "general town journal remains separate and available")
	host._close()
	host.sound.shutdown()
	await settle(.6)
	host.queue_free()
	await process_frame
	await process_frame
	FileAccess.open(evidence.path_join("receipt.json"), FileAccess.WRITE).store_string(JSON.stringify({"checks": checks, "failures": errors}, "  "))
	print("GRANDMA_NOTEBOOK ", checks, " checks / ", errors.size(), " failures")
	quit(0 if errors.is_empty() else 1)
