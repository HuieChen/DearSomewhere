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
var accepted := false
var stamped := false

func configure(value: Control, record: Dictionary) -> void:
    host = value
    name = "DeliveryReceipt"
    set_meta("delivery_token", record.token)
    var shade := ColorRect.new()
    shade.color = Color(.115, .082, .07, .20)
    UI.place(shade, self, Rect2(0, 0, 1600, 900))

    paper = Control.new()
    paper.name = "DeliveryReceiptPaper"
    UI.place(paper, self, CARD)
    _receipt_stock(paper, CARD.size)
    var title := _ink(_tr("送达成功", "Delivered"), Rect2(115, 20, 493, 56), 39, INK)
    title.name = "DeliveryHeading"
    _rule(Vector2(47, 88), Vector2(681, 88))
    _rule(Vector2(47, 282), Vector2(681, 282))

    var event := str(record.token).get_slice(":", 0)
    var parcel := event in ["radio", "dog_gift"]
    var item := _local(record, "item")
    if parcel:
        var kind := _ink(_tr("包裹", "Parcel"), Rect2(45, 139, 227, 34), 24, PENCIL)
        kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        var parcel_name := _ink(item, Rect2(45, 182, 227, 52), 32, INK)
        parcel_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    else:
        var envelope := Mail.place(paper, Mail.sealed_for(event), Rect2(51, 109, 215, 132))
        envelope.name = "DeliveredEnvelope"
        envelope.pivot_offset = envelope.size * .5
        envelope.rotation = -.028
        envelope.accessibility_description = item
        var caption := _ink(item, Rect2(43, 244, 231, 31), 24, PENCIL)
        caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _ink(_tr("签收人", "Received by"), Rect2(311, 108, 250, 31), 23, PENCIL)
    var recipient := _ink(_local(record, "recipient"), Rect2(311, 141, 277 if event=="mayor" else 362, 47), 34, INK)
    recipient.name = "DeliveryRecipient"
    var writing=preload("res://scripts/rebuild/character_handwriting.gd")
    var signer:String=writing.identity(str(record.get("signer",record.recipient)))
    if signer in writing.PROFILES:
        var pen:Font=writing.font_for(signer,host.preferences.values.language=="en")
        recipient.add_theme_font_override("font",pen)
        recipient.add_theme_color_override("font_color",Color(str(writing.profile(signer)[2])))
        UI.contain_caption(recipient)
    var proof := UI.body(paper, _local(record, "proof"), Rect2(311, 198, 348, 76), 22)
    proof.name = "DeliveryNextStep"
    proof.scroll_active = false
    proof.selection_enabled = false
    proof.mouse_filter = MOUSE_FILTER_IGNORE
    proof.add_theme_font_override("normal_font", _font())
    proof.add_theme_color_override("default_color", INK)
    proof.add_theme_constant_override("line_separation", 2)
    _allow_proof_scroll.call_deferred(proof)

    if event == "mayor":
        paw = paw_art(paper, Rect2(608, 117, 58, 50))
        paw.name = "NanxingPawPrint"
        paw.modulate.a = 0
    var next := _local(record, "next")
    if not next.is_empty():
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
    var put_away := _action(_tr("收好回执", "Keep receipt"), Rect2(468, 289, 213, 54), true)
    put_away.name = "DeliveryContinue"
    put_away.grab_focus()

    paper.position.y += 14
    var arrival := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    arrival.tween_property(paper, "position:y", CARD.position.y, .19)
    arrival.tween_callback(_stamp)

func _stamp() -> void:
    if stamped:
        return
    stamped = true
    host.sound.play("stamp")
    for impression: TextureRect in [mark, paw]:
        if impression == null:
            continue
        impression.pivot_offset = impression.size * .5
        impression.scale = Vector2.ONE * 1.07
        var settle := create_tween().set_parallel(true)
        settle.tween_property(impression, "modulate:a", 1.0, .09)
        settle.tween_property(impression, "scale", Vector2.ONE, .15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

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
    var stock := UI.stationery(parent,Rect2(Vector2.ZERO,dimensions/edge_scale))
    stock.name = "ReceiptStock"
    stock.scale = Vector2.ONE*edge_scale
    stock.mouse_filter = MOUSE_FILTER_IGNORE
    var paper_stock := stock.get_node("PaperStock") as CanvasItem
    paper_stock.self_modulate = Color("fff9ef")
    var grain := stock.get_node("PaperGrain") as CanvasItem
    grain.self_modulate.a = .18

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

func _rule(start: Vector2, end: Vector2) -> void:
    var rule := Line2D.new()
    rule.points = PackedVector2Array([start, end])
    rule.default_color = Color(.53, .40, .30, .27)
    rule.width = 1.3
    rule.antialiased = true
    paper.add_child(rule)

func _allow_proof_scroll(proof:RichTextLabel)->void:
    if not is_instance_valid(proof):return
    if proof.get_content_height() <= proof.size.y:return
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
    var button := UI.button(paper, words, box, _acknowledge)
    var blank := StyleBoxEmpty.new()
    for state in ["normal", "pressed", "hover", "hover_pressed"]:
        button.add_theme_stylebox_override(state, blank)
    if primary:
        button.add_theme_stylebox_override("normal",UI.label_stock(Color("f4e8d5"),UI.ACTION_INSET))
        button.add_theme_stylebox_override("hover",UI.label_stock(Color("f7efdf"),UI.ACTION_INSET))
        button.add_theme_stylebox_override("pressed",UI.label_stock(Color("eaddc5"),UI.ACTION_INSET))
        button.add_theme_stylebox_override("focus",UI.label_stock(Color("ebdbc0"),UI.ACTION_INSET))
    else:
        button.add_theme_stylebox_override("focus", UI.ink_focus())
    button.add_theme_font_override("font", _font())
    button.add_theme_font_size_override("font_size", 26 if primary else 32)
    for state in ["font_color", "font_focus_color", "font_hover_color", "font_hover_pressed_color", "font_pressed_color"]:
        button.add_theme_color_override(state, INK if state == "font_color" else RED)
    return button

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
    _stamp()
    acknowledged.emit()

