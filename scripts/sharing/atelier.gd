extends RefCounted
## A print has no route back to the writer's archive. Only one reviewed paper
## surface (never the window, envelope or UI) is passed to the campaign.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Post = preload("res://modules/letter_office/atelier/postage.gd")
const TYPES := ["C06", "C10", "C15"]
const SIZE := Vector2i(400, 562)
const MAX_SIZE := 131072
const INK := Color("643c2d")

static func choices(page: Dictionary) -> Array[String]:
	var kinds: Array[String] = []
	if page.has("legacy_piece") or not page.get("layers", []) is Array:
		return kinds
	var collage := false
	var drawing := false
	for layer in page.get("layers", []):
		if not layer is Dictionary:
			return []
		if layer.has("id"):
			var id := str(layer.id)
			# The runtime folio can also contain other people's keepsake
			# words. Never use that expanded index as a source of permission.
			if not Post.library.has(id) or Post.library[id].get("legacy", false) or layer.has("ink"):
				return []
			collage = true
		elif layer.get("ink", []) is Array and not layer.get("ink", []).is_empty():
			var old_tape: bool = layer.get("color", "") == "e8c26788" and layer.get("width", 0) == 20
			if not old_tape and not layer.get("tape", false):
				drawing = true
		else:
			return []
	if collage:
		kinds.append("C06")
	if drawing:
		kinds.append("C10")
	if not str(page.get("text", "")).strip_edges().is_empty():
		kinds.append("C15")
	return kinds

static func _payload(id: String, packet: String) -> PackedByteArray:
	if id not in TYPES or packet.length() > MAX_SIZE or packet.length() < 110:
		return PackedByteArray()
	var pieces := packet.split("|", true, 3)
	if pieces.size() != 3 or pieces[0] != "print1-" + id:
		return PackedByteArray()
	if (pieces[0] + "|" + pieces[2]).sha256_text() != pieces[1]:
		return PackedByteArray()
	var buffer := Marshalls.base64_to_raw(pieces[2])
	# Only our single lossy RGB WebP frame. Check its dimensions before
	# decoding. Reject animation, metadata chunks and trailing payloads.
	if buffer.size() < 30 or buffer.slice(0, 4).get_string_from_ascii() != "RIFF":
		return PackedByteArray()
	if buffer.slice(8, 16).get_string_from_ascii() != "WEBPVP8 " or buffer.decode_u32(4) != buffer.size() - 8:
		return PackedByteArray()
	var length := buffer.decode_u32(16)
	if length + (length & 1) != buffer.size() - 20 or buffer.slice(23, 26) != PackedByteArray([157, 1, 42]):
		return PackedByteArray()
	if buffer.decode_u16(26) != SIZE.x or buffer.decode_u16(28) != SIZE.y:
		return PackedByteArray()
	return buffer

static func valid(id: String, packet: String) -> bool:
	return not _payload(id, packet).is_empty()

static func texture(id: String, packet: String) -> Texture2D:
	var bytes := _payload(id, packet)
	if bytes.is_empty():
		return null
	var proof := Image.new()
	if proof.load_webp_from_buffer(bytes) != OK or proof.get_size() != SIZE:
		return null
	return ImageTexture.create_from_image(proof)

static func stamp(id: String, front: Image) -> String:
	if id not in TYPES or front == null or front.get_size() != SIZE:
		return ""
	var paper := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	paper.fill(Color("fff7e7"))
	front.convert(Image.FORMAT_RGBA8)
	paper.blend_rect(front, Rect2i(Vector2i.ZERO, SIZE), Vector2i.ZERO)
	paper.convert(Image.FORMAT_RGB8)
	var tag := "print1-" + id
	for quality: float in [.90, .72, .51]:
		var data := Marshalls.raw_to_base64(paper.save_webp_to_buffer(true, quality))
		var packet := tag + "|" + (tag + "|" + data).sha256_text() + "|" + data
		if valid(id, packet):
			return packet
	return ""

static func _available(desk) -> bool:
	if not is_instance_valid(desk) or not desk.is_inside_tree() or not desk.sharing_print:
		return false
	if not desk.choosing() or desk.active_letter() != "own" or desk.off_duty or desk.busy_save:
		return false
	if not is_instance_valid(desk.session) or not desk.session.sharing_copy.is_valid():
		return false
	var work: Dictionary = desk.work()
	if not is_same(work, desk.state.get("sharing_print")) or not str(work.get("recipient", "")).is_empty():
		return false
	for reserved in ["attachment", "reply_to", "sea_source", "shared_word", "legacy_piece", "bookmark"]:
		if work.has(reserved):
			return false
	return true

static func destinations(desk) -> void:
	var title: Label = desk.label(desk.controls, desk.t("这页想做成什么？", "What shall we make?"),
		Rect2(712, 97, 583, 66), 33, Color("fff2cc"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var details := [
		[desk.t("拼贴页", "Collage"), desk.t("从素材夹贴一张画", "Use a clipping from the folio")],
		[desk.t("手绘卡", "Hand-drawn card"), desk.t("用画笔画在纸上", "Draw with the pen")],
		[desk.t("寄语纸卷", "Rolled note"), desk.t("在纸上写几句话", "Type a note on the page")]
	]
	var available := choices(desk.leaf())
	for i in TYPES.size():
		var id: String = TYPES[i]
		var r := Rect2(735, 193 + i * 130, 537, 77)
		var title_line: String = details[i][0]
		var button: Button = desk.action("Print" + id, title_line, r, _proof.bind(desk, id, title_line))
		button.disabled = id not in available
		if button.disabled:
			var hint: Label = desk.label(desk.controls, details[i][1], Rect2(r.position.x, r.end.y, r.size.x, 45), 20, Color("fff2dc"))
			hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			button.tooltip_text = hint.text
	var footer: Label = desk.label(desk.controls, desk.t(
		"只印左边这一页。原稿留在工作台。", "Just the page on the left. Your original stays here."),
		Rect2(706, 612, 588, 95), 21, Color("fff2dc"))
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desk.action("Edit", desk.t("继续做", "Keep making"), Rect2(27, 732, 192, 56), desk.back_to_edit)

static func _proof(desk, id: String, title: String) -> void:
	if not _available(desk) or is_instance_valid(desk.modal) or id not in choices(desk.leaf()):
		return
	var index: int = desk.page_index()
	var source: Dictionary = desk.leaf().duplicate(true)
	var sheet: SubViewport = desk.sheet
	desk.tray_panel(desk.t("副本  ·  ", "Copy  ·  ") + title, Rect2(195, 39, 1050, 730))
	var preview: Control = desk.modal
	preview.name = "SharingProof"
	var cancel: Button = desk.button(preview, desk.t("先不印", "Cancel"), Rect2(720, 560, 182, 63), desk.close_modal)
	cancel.name = "CancelCopy"
	cancel.grab_focus()
	var warn: Label = desk.label(preview, desk.t(
		"请确认这一页没有私信、姓名或地址。\n\n只把画面中的副本放进邮袋。现在不会寄出，也不会上传。",
		"Check that this page has no private messages, names or addresses.\n\nOnly this copy goes in the bag. Nothing is sent or uploaded."),
		Rect2(720, 148, 431, 310), 25, INK)
	warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var hint: Label = desk.label(preview, desk.t("正在印…", "Printing…"), Rect2(720, 456, 435, 98), 21, INK)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# A page change and the review button can land on the same frame. Do
	# not sample the stale texture of the page that was just put away.
	await RenderingServer.frame_post_draw
	if not is_instance_valid(preview) or not _available(desk) or desk.modal != preview:
		return
	if index != desk.page_index() or source != desk.leaf() or desk.sheet != sheet:
		desk.close_modal()
		return
	var packet := stamp(id, sheet.get_texture().get_image())
	var picture := texture(id, packet)
	if not picture:
		hint.text = desk.t("没有印好，请返回再试。", "No copy was made. Go back and try again.")
		return
	hint.text = ""
	var printout := TextureRect.new()
	printout.name = "ProofOnly"
	printout.texture = picture
	printout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(printout, preview, Rect2(269, 140, SIZE.x, SIZE.y))
	var accept: Button = desk.button(preview, desk.t("放进邮袋", "Put in bag"), Rect2(926, 560, 217, 63), func():
		if not _available(desk) or desk.modal != preview or index != desk.page_index() or source != desk.leaf():
			return
		if not desk.session.sharing_copy.call(id, packet):
			hint.text = desk.t("没能放进邮袋。请检查是否已有副本，或再试一次。", "Could not add it. Check for an existing copy or try again.")
			return
		desk.close_modal()
		desk.back_to_edit()
		desk.audio.play("PAPER_SLIDE")
		desk.message(desk.t("副本已放进邮袋。原稿留在这里。", "Copy in bag. Original kept here.")))
	accept.name = "KeepCopy"
