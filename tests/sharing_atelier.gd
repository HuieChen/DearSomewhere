extends SceneTree
## Graphical QA only. Refuse to write over an existing desk, even in QA.
const Room = preload("res://modules/letter_office/workshop_host.gd")
const Desk = preload("res://modules/letter_office/postal_desk.gd")
const Copy = preload("res://scripts/sharing/atelier.gd")
const Week = preload("res://scripts/sharing/week.gd")
var room: Room
var week: Dictionary
var reject := true
var checks := 0
var errors := 0
var output := ""
var language := ""

func _initialize() -> void:
	var home := OS.get_user_data_dir().replace("\\", "/").to_lower()
	if not ("isolated" in home or "-qa" in home or "/qa/" in home) or AudioServer.get_driver_name() != "Dummy" or DisplayServer.get_name() == "headless":
		push_error("Requires graphical QA in fresh isolated userdata and Dummy audio.")
		quit(2)
		return
	if FileAccess.file_exists(Desk.SAVE) or FileAccess.file_exists(Desk.SAVE + ".tmp"):
		push_error("An existing desk would be overwritten.")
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

func verify(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		push_error(label)
		errors += 1
	return ok

func _accept(id: String, packet: String) -> bool:
	verify(Copy.valid(id, packet), "valid single-page print")
	verify(not Copy.valid("C07", packet) and not Copy.valid(id, packet + "zz"), "reject forged copy")
	if reject:
		return false
	return Week.pick(week, id, "atelier", 3, packet)

func _enter(locale: String, enabled := true) -> void:
	room = Room.new()
	if enabled:
		room.sharing_copy = _accept
	root.add_child(room)
	room.open("seated", locale, 3)
	await create_timer(.48).timeout

func _leave() -> void:
	verify(room.checkpoint_for_quit(), "save the original")
	room.queue_free()
	await process_frame
	await process_frame

func _press(id: String) -> void:
	var b := room.desk.find_child(id, true, false) as Button
	if verify(is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled, id + " is available"):
		b.pressed.emit()
	await process_frame
	await RenderingServer.frame_post_draw
	await process_frame

func _copy(locale: String, id: String) -> void:
	var desk = room.desk
	await _press("ProofSharing")
	await _press("Print" + id)
	if not verify(is_instance_valid(desk.modal) and desk.modal.has_node("ProofOnly"), "review visible copy"):
		return
	var picture: Texture2D = desk.modal.get_node("ProofOnly").texture
	verify(Vector2i(picture.get_size()) == Copy.SIZE, "paper dimensions only")
	if not output.is_empty():
		verify(root.get_texture().get_image().save_png(output.path_join("proof-" + locale + "-" + id + ".png")) == OK, "capture")
	await _press("CancelCopy")
	verify(not week.bag.has(id) and desk.review, "cancel keeps paper")
	await _press("Print" + id)
	reject = true
	await _press("KeepCopy")
	verify(not week.bag.has(id) and is_instance_valid(desk.modal), "rejected write still has preview")
	reject = false
	await _press("KeepCopy")
	if not verify(Week.allowed(week, id), "confirmed bag entry"):
		return
	var stored := str(week.copies[id])
	verify(Copy.texture(id, stored).get_image().get_data() == picture.get_image().get_data(), "copy matches its paper")
	verify(not _accept(id, stored) and not Week.pick(week, "C09", "atelier", 3, stored), "no duplicate or other item")
	verify(week.packed.is_empty() and week.ledger.is_empty(), "no automatic send")
	var decoded: Dictionary = JSON.parse_string(JSON.stringify(week))
	verify(Week.allowed(decoded, id), "valid after JSON")
	decoded.copies[id] = stored.left(-1) + "!"
	verify(not Week.allowed(decoded, id), "invalid on reload after corruption")
	verify(not desk.reading and not desk.review and desk.sharing_print, "back to the separate original")

func _check(locale: String) -> void:
	week = Week.fresh()
	await _enter(locale)
	var desk = room.desk
	desk.leaf().text = "PRIVATE PAGE"
	desk.draft().recipient = "PRIVATE ADDRESS"
	desk.bind_page()
	var private_doc: Dictionary = desk.state.draft.duplicate(true)
	await _press("SharingPaper")
	if not verify(desk.sharing_print and not desk.address.visible and not desk.sea_button.visible, "no addressee or sea mail"):
		return
	verify(not desk.controls.has_node("Mail") and not desk.controls.has_node("DeskSeal"), "no private routes")
	verify(desk.editor.text != "PRIVATE PAGE", "no private text on public paper")
	var private_clip: String = desk.folio.received_word("Private clipping for QA")
	desk.insert(private_clip, Vector2(151, 201))
	verify(not desk.folio.eligible(private_clip) and desk.leaf().layers.is_empty(), "no private scraps via delayed insertion")
	await _press("StationeryDrawer")
	verify(desk.modal.has_node("Supply_ivory_sheet") and not desk.modal.has_node("Supply_kraft"), "only paper on a print")
	desk.close_modal()
	desk.leaf().text = "Have a good week!"
	desk.bind_page()
	desk.record()
	desk.leaf().text = "Undo me"
	desk.undo()
	verify(desk.leaf().text == "Have a good week!" and desk.state.draft == private_doc, "undo affects only public paper")
	verify(Copy.choices(desk.leaf()) == ["C15"], "typed text makes a note")
	await _copy(locale, "C15")
	desk.page_change(1, true)
	desk.leaf().layers.append({"ink": [[-25, -5], [0, 30], [45, -29]], "dims": [100, 88], "at": [206, 182], "zoom": 1, "angle": 0, "color": "364556", "width": 6})
	desk.bind_page()
	verify(Copy.choices(desk.leaf()) == ["C10"], "a drawing makes a card")
	await _copy(locale, "C10")
	desk.page_change(1, true)
	desk.insert("aic_16568", Vector2(200, 200))
	verify(Copy.choices(desk.leaf()) == ["C06"], "a print makes a collage")
	await _copy(locale, "C06")
	verify(desk.state.draft == private_doc, "nothing changed in personal letter")
	var stored := JSON.stringify(week.copies)
	desk.page_change(-1)
	desk.leaf().layers.clear()
	desk.bind_page()
	verify(stored == JSON.stringify(week.copies), "subsequent edits do not change copies")
	await _press("PrivatePaper")
	verify(desk.folio.eligible(private_clip), "switching back restores the original folio")
	verify(not desk.sharing_print and desk.editor.text == "PRIVATE PAGE" and desk.address.text == "PRIVATE ADDRESS", "return to original")
	await _leave()
	var disk := Desk.read_saved_desk()
	verify(disk.draft.pages[0].text == "PRIVATE PAGE" and disk.sharing_print.pages[0].text == "Have a good week!", "both originals in their own slots")
	await _enter(locale)
	verify(not room.desk.sharing_print and room.desk.editor.text == "PRIVATE PAGE", "desk reopens personally")
	await _press("SharingPaper")
	verify(room.desk.draft().pages.size() >= 3 and room.desk.draft().pages[0].text == "Have a good week!", "reopened public original")
	await _leave()
	await _enter(locale, false)
	verify(not room.desk.sharing_print and not room.desk.controls.has_node("SharingPaper"), "closed period hides new printing")
	await _leave()

func run() -> void:
	root.content_scale_size = Vector2i(1600, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	for id in ["kept_private", "grandmother", "user://picture.png", "story-letter"]:
		verify(Copy.choices({"text": "text", "layers": [{"id": id}]}).is_empty(), "reject private layer")
	verify(Copy.choices({"text": "letter", "layers": [], "legacy_piece": "leaf"}).is_empty(), "reject inherited paper")
	verify(Copy.choices({"text": "", "layers": [{"ink": [[0, 0], [5, 5]], "tape": true}]}).is_empty(), "tape alone is not a drawing")
	for locale in ["zh", "en"]:
		if not language.is_empty() and language != locale:
			continue
		await _check(locale)
	print("SHARING_ATELIER checks=", checks, " failures=", errors)
	quit(1 if errors else 0)
