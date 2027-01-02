extends Control
## A saved signature appears on a small postal slip over the current scene.
signal acknowledged

const UI = preload("res://scripts/ui/paper_ui.gd")
const Mail = preload("res://scripts/campaign/authored_mail.gd")
const Sheet = preload("res://scripts/campaign/first_letter_sheet.gd")
const CHECK = preload("res://assets/authoring/nanxing_bone_20261204/complete.png")
const CHECK_INK = preload("res://scripts/campaign/delivery_check.gdshader")
const PAW = preload("res://assets/ui/inspection/paw_seal.png")
const PAW_INK = preload("res://scripts/campaign/paw_imprint.gdshader")
const INK := Color("4e3c35")
const PENCIL := Color("705b50")
const RED := Color("795147")
const CARD := Rect2(436, 269, 728, 362)

var host: Control
var paper: Control
var mark: TextureRect
var paw: TextureRect
var reviewing := false
var accepted := false
var stamped := false
var arrival: Tween
var recipient: Label

func configure(value: Control, record: Dictionary, review_day := 0) -> void:
    reviewing = review_day > 0
    host = value
    name = "KeptReceipt" if reviewing else "DeliveryReceipt"
    set_meta("delivery_token", record.token)
    var shade := ColorRect.new()
    shade.color = Color(.115, .082, .07, .29)
    shade.material = preload("res://scripts/ui/paper_presentation.gd").shade_material()
    UI.place(shade, self, Rect2(0, 0, 1600, 900))

    paper = Control.new()
    paper.name = "DeliveryReceiptPaper"
    UI.place(paper, self, CARD)
    UI.reading_scale(paper, 1.18)
    _receipt_stock(paper, CARD.size)
    var rules := Control.new()
    rules.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(rules, paper, Rect2(Vector2.ZERO, CARD.size))
    rules.draw.connect(func():
        rules.draw_line(Vector2(42, 85), Vector2(686, 85), Color("98533c75"), 1.7, true)
        rules.draw_line(Vector2(42, 90), Vector2(686, 90), Color("98533c45"), 1.0, true)
        rules.draw_dashed_line(Vector2(290, 104), Vector2(290, 273), Color("905a434c"), 1.6, 6.0)
        rules.draw_line(Vector2(311, 191), Vector2(680, 191), Color("905a433d"), 1.3, true))
    if reviewing:
        var date := _ink(_tr("第 %d 天", "Day %d") % review_day, Rect2(432, 24, 178, 50), 27, RED)
        date.name = "ReceiptDay"
        date.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    var title := UI.paper_heading(paper,_tr("已签收", "Delivered"), Rect2(115, 20, 493, 56), 34)
    title.name = "DeliveryHeading"

    var event := str(record.token).get_slice(":", 0)
    var item := _local(record, "item")
    if event=="radio":
        _radio_print()
        var caption := _ink(item, Rect2(43, 244, 231, 31), 24, PENCIL)
        caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    elif event=="dog_gift":
        var kind := _ink(_tr("包裹", "Parcel"), Rect2(45, 139, 227, 34), 24, PENCIL)
        kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        var parcel_name := _ink(item, Rect2(45, 182, 227, 52), 32, INK)
        parcel_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    else:
        var envelope := Mail.place(paper, Mail.sealed_for(event), Rect2(51, 109, 215, 132), false, host.preferences.values.language=="en")
        if event=="mayor":Mail.add_civic_address(envelope,host.preferences.values.language=="en")
        envelope.name = "DeliveredEnvelope"
        envelope.pivot_offset = envelope.size * .5
        envelope.rotation = -.028
        envelope.accessibility_description = item
        var caption := _ink(item, Rect2(43, 244, 231, 31), 24, PENCIL)
        caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _ink(_tr("签收人", "Received by"), Rect2(311, 108, 250, 31), 23, PENCIL)
    recipient = _ink(_local(record, "recipient"), Rect2(311, 141, 277 if event=="mayor" else 362, 47), 34, INK)
    recipient.name = "DeliveryRecipient"
    var writing=preload("res://scripts/rebuild/character_handwriting.gd")
    var signer:String=writing.identity(str(record.get("signer",record.recipient)))
    if signer in writing.PROFILES:
        var pen:Font=writing.font_for(signer,host.preferences.values.language=="en")
        recipient.add_theme_font_override("font",pen)
        recipient.add_theme_color_override("font_color",Color(str(writing.profile(signer)[2])))
        UI.contain_caption(recipient)
    # The handwritten faces have different ascenders. Reserve a clear line
    # below even the tallest signature before laying out the receipt text.
    var points := recipient.get_theme_font_size("font_size")
    const PROOF_TOP := 197
    var available := PROOF_TOP - recipient.position.y - 6.0
    while points > 24 and maxf(recipient.get_line_height(), recipient.get_minimum_size().y) > available:
        points -= 1
        recipient.add_theme_font_size_override("font_size", points)
    recipient.size.y = 47
    var proof := UI.body(paper, _local(record, "proof"), Rect2(311, PROOF_TOP, 383, 84), 22)
    proof.name = "DeliveryNextStep"
    proof.scroll_active = false
    proof.selection_enabled = false
    proof.mouse_filter = MOUSE_FILTER_IGNORE
    proof.add_theme_font_override("normal_font", _font())
    proof.add_theme_color_override("default_color", INK)
    proof.add_theme_constant_override("line_separation", 2)
    if event=="radio" and host.preferences.values.language!="en":
        # Do not break a mixed-script line immediately after Arthur.
        proof.autowrap_mode=TextServer.AUTOWRAP_ARBITRARY
    _allow_proof_scroll.call_deferred(proof)

    if event == "mayor":
        paw = paw_art(paper, Rect2(608, 117, 58, 50))
        paw.name = "NanxingPawPrint"
        paw.modulate.a = 0
    var next := _local(record, "next")
    if not reviewing and not next.is_empty():
        var next_line := _ink(next, Rect2(47, 296, 399, 51), 21, PENCIL, 2)
        next_line.name = "DeliveryFilingHint"
    mark = _cutout(paper, CHECK, Rect2(812, 411, 246, 198), Rect2(45, 23, 55, 44))
    mark.name = "DeliveryCheck"
    mark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    var pigment := ShaderMaterial.new()
    pigment.shader = CHECK_INK
    mark.material = pigment
    mark.modulate.a = 0
    var close := _action("×", Rect2(634, 22, 54, 53))
    close.name = "CloseDeliveryReceipt"
    close.accessibility_name = _tr("关闭回执", "Close receipt")
    if reviewing:
        # Reading the kept paper is passive. No new stamp, delivery or filing.
        mark.modulate.a = 1.0
        if paw: paw.modulate.a = 1.0
        return
    var put_away := _action(_tr("收好回执", "Keep receipt"), Rect2(468, 289, 213, 54), true)
    put_away.name = "DeliveryContinue"
    put_away.grab_focus()

    paper.position.y += 14
    arrival = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    arrival.tween_property(paper, "position:y", CARD.position.y, .19)
    if event!="mayor":
        # Reveal the signature before the existing stamp lands. The paw has
        # its own impression and must remain a single distinct sound.
        recipient.visible_ratio=0.0
        arrival.parallel().tween_property(recipient,"visible_ratio",1.0,.17).set_trans(Tween.TRANS_LINEAR)
    arrival.tween_callback(_stamp)

func _radio_print() -> void:
    # Show the same cabinet Arthur received. A cold review from an old save
    # may need the counter sheet decoded. Never delay the next page for it.
    const Props = preload("res://scripts/campaign/desk_props.gd")
    while not Props.prepare_one(4,0):
        await get_tree().process_frame
        if not is_inside_tree():return
    var radio := UI.texture(paper,"",Rect2(53,105,210,134))
    radio.texture = Props.radio()
    radio.name = "DeliveredRadio"
    radio.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    radio.pivot_offset = radio.size*.5
    radio.rotation = -.028

func _stamp() -> void:
    if stamped:
        return
    stamped = true
    host.sound.play("stamp")
    for impression: TextureRect in [mark, paw]:
        if impression == null:
            continue
        var ink_at:=impression.position
        impression.position.y-=3.0
        # The ink follows this impression even when the receipt is put away immediately.
        var settle := impression.create_tween().set_parallel(true)
        settle.tween_property(impression, "modulate:a", 1.0, .09)
        settle.tween_property(impression, "position", ink_at, .15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

static func inventory_art(parent: Control, box: Rect2) -> Control:
    var art := Control.new()
    art.mouse_filter = MOUSE_FILTER_IGNORE
    var factor := minf(box.size.x / CARD.size.x, box.size.y / CARD.size.y)
    var dimensions := CARD.size * factor
    UI.place(art, parent, Rect2(box.get_center() - dimensions * .5, CARD.size))
    art.scale = Vector2.ONE*factor
    _receipt_stock(art, CARD.size)
    paw_art(art, Rect2(CARD.size * Vector2(.56, .31), Vector2(147, 126)))
    return art

static func _receipt_stock(parent: Control, dimensions: Vector2) -> void:
    # Keep the small cut corners in proportion to a receipt instead of a label.
    var edge_scale := .56
    if parent.name == "DeliveryReceiptPaper":
        UI.paper_shadow(parent, dimensions, edge_scale)
    var stock := UI.stationery(parent,Rect2(Vector2.ZERO,dimensions/edge_scale))
    stock.name = "ReceiptStock"
    stock.scale = Vector2.ONE*edge_scale
    stock.mouse_filter = MOUSE_FILTER_IGNORE

static func paw_art(parent: Control, box: Rect2) -> TextureRect:
    var print_art := _cutout(parent, PAW, Rect2(150, 190, 500, 430), box)
    print_art.rotation = -.11
    var ink := ShaderMaterial.new()
    ink.shader = PAW_INK
    print_art.material = ink
    return print_art

static func _cutout(parent: Control, image: Texture2D, region: Rect2, box: Rect2) -> TextureRect:
    var crop := AtlasTexture.new()
    crop.atlas = image
    crop.region = region
    crop.filter_clip = true
    var art := UI.texture(parent, "", box)
    art.texture = crop
    art.stretch_mode = TextureRect.STRETCH_SCALE
    return art

func _allow_proof_scroll(proof:RichTextLabel)->void:
    if not is_instance_valid(proof):return
    for pt in [21,20,19]:
        if proof.get_content_height()<=proof.size.y:return
        proof.add_theme_font_size_override("normal_font_size",pt)
    if proof.get_content_height()<=proof.size.y:return
    proof.scroll_active = true
    proof.mouse_filter = MOUSE_FILTER_STOP
    proof.focus_mode = FOCUS_ALL

func _ink(words: String, box: Rect2, point_size: int, color: Color, lines:int=1) -> Label:
    var label := Label.new()
    var hand := _font()
    while lines==1 and point_size > 18 and hand.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, point_size).x > box.size.x-10.0:
        point_size -= 1
    label.add_theme_font_override("font", hand)
    label.add_theme_color_override("font_color", color)
    label.add_theme_font_size_override("font_size", point_size)
    label.mouse_filter = MOUSE_FILTER_IGNORE
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    UI.contain_caption(label,lines)
    label.text = words
    UI.place(label, paper, box)
    return label

func _action(words: String, box: Rect2, primary := false) -> Button:
    if primary:
        return UI.paper_action(paper,words,box,_acknowledge,true)
    return UI.ink_action(paper,words,box,_acknowledge)

func _font() -> Font:
    return Sheet.EN_HAND if host.preferences.values.language == "en" else Sheet.ZH_HAND

func _local(record: Dictionary, field: String) -> String:
    return str(record.get(field + ("_en" if host.preferences.values.language == "en" else ""), ""))

func _tr(zh: String, en: String) -> String:
    return host._tr(zh, en)

func _unhandled_key_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel", false, true):
        get_viewport().set_input_as_handled()
        _acknowledge()

func _acknowledge() -> void:
    if accepted:
        return
    accepted = true
    if not reviewing:
        if arrival: arrival.kill()
        recipient.visible_ratio = 1.0
        _stamp()
        preload("res://scripts/campaign/mail_handoff.gd").new().file(host, paper)
    acknowledged.emit()

