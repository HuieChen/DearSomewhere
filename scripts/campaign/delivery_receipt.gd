extends Control
## The signed delivery slip stays on the counter until the player puts it away.
signal acknowledged

const UI = preload("res://scripts/ui/paper_ui.gd")
const Mail = preload("res://scripts/campaign/authored_mail.gd")
const Sheet = preload("res://scripts/campaign/first_letter_sheet.gd")
const Art = preload("res://scripts/campaign/campaign_art.gd")
const CHECK = preload("res://assets/authoring/nanxing_bone_20261204/complete.png")
const CHECK_INK = preload("res://scripts/campaign/delivery_check.gdshader")
const PAW = preload("res://assets/ui/inspection/paw_seal.png")
const PAW_INK = preload("res://scripts/campaign/paw_imprint.gdshader")
const INK := Color("4e3c35")
const PENCIL := Color("705b50")
const RED := Color("915649")
const CARD := Rect2(363, 211, 874, 478)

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
    host.campaign.hide_journey_note_for_closeup()
    var shade := ColorRect.new()
    shade.color = Color(.115, .082, .07, .28)
    UI.place(shade, self, Rect2(0, 0, 1600, 900))

    paper = Control.new()
    paper.name = "DeliveryReceiptPaper"
    UI.place(paper, self, CARD)
    _receipt_stock(paper, CARD.size)
    var title := _ink(_tr("送达成功", "Delivered"), Rect2(65, 37, 580, 64), 48, INK)
    title.name = "DeliveryHeading"
    _rule(Vector2(68, 114), Vector2(805, 114))
    _rule(Vector2(68, 378), Vector2(805, 378))

    var event := str(record.token).get_slice(":", 0)
    var parcel := event in ["radio", "dog_gift"]
    var item := _local(record, "item")
    if parcel:
        _ink(_tr("包裹", "Parcel"), Rect2(75, 176, 300, 34), 21, PENCIL)
        _ink(item, Rect2(75, 216, 310, 85), 37, INK)
    else:
        var envelope := Mail.place(paper, Mail.sealed_for(event), Rect2(77, 140, 295, 175))
        envelope.name = "DeliveredEnvelope"
        envelope.pivot_offset = envelope.size * .5
        envelope.rotation = -.048
        envelope.accessibility_description = item
        var caption := _ink(item, Rect2(61, 322, 326, 38), 24, PENCIL)
        caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _rule(Vector2(397, 146), Vector2(397, 344))
    _ink(_tr("签收人", "Received by"), Rect2(438, 145, 275, 37), 22, PENCIL)
    var recipient := _ink(_local(record, "recipient"), Rect2(438, 181, 349, 55), 36, INK)
    recipient.name = "DeliveryRecipient"
    _rule(Vector2(439, 244), Vector2(782, 244))
    var proof := UI.body(paper, _local(record, "proof"), Rect2(439, 263, 345, 96), 24)
    proof.name = "DeliveryNextStep"
    proof.scroll_active = false
    proof.selection_enabled = false
    proof.mouse_filter = MOUSE_FILTER_IGNORE
    proof.add_theme_font_override("normal_font", _font())
    proof.add_theme_color_override("default_color", INK)
    proof.add_theme_constant_override("line_separation", 2)

    if event == "mayor":
        paw = paw_art(paper, Rect2(696, 160, 74, 64))
        paw.name = "NanxingPawPrint"
        paw.modulate.a = 0
    var next := _local(record, "next")
    if not next.is_empty():
        _ink(next, Rect2(68, 393, 483, 48), 22, PENCIL)
    mark = _cutout(paper, CHECK, Rect2(820, 420, 230, 180), Rect2(673, 48, 62, 49))
    mark.name = "DeliveryCheck"
    var pigment := ShaderMaterial.new()
    pigment.shader = CHECK_INK
    mark.material = pigment
    mark.modulate.a = 0
    var close := _action("×", Rect2(765, 39, 54, 54))
    close.name = "CloseDeliveryReceipt"
    close.accessibility_name = _tr("关闭回执", "Close receipt")
    var put_away := _action(_tr("收好回执", "Keep receipt"), Rect2(614, 389, 181, 56))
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
    UI.place(art, parent, Rect2(box.get_center() - dimensions * .5, dimensions))
    _receipt_stock(art, dimensions)
    paw_art(art, Rect2(dimensions * Vector2(.56, .31), Vector2(147, 126) * factor))
    return art

static func _receipt_stock(parent: Control, dimensions: Vector2) -> void:
    # Turn the original sheet across the grain, retaining all four uneven edges.
    var stock := _cutout(parent, Art.texture("grandmother_sheet"), Rect2(315, 90, 884, 1136),
            Rect2(dimensions.x, 0, dimensions.y, dimensions.x))
    stock.rotation = PI * .5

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
    rule.default_color = Color(.42, .31, .24, .36)
    rule.width = 1.3
    rule.antialiased = true
    paper.add_child(rule)

func _ink(words: String, box: Rect2, point_size: int, color: Color) -> Label:
    var label := Label.new()
    var hand := _font()
    while point_size > 18 and hand.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, point_size).x > box.size.x:
        point_size -= 1
    label.add_theme_font_override("font", hand)
    label.add_theme_color_override("font_color", color)
    label.add_theme_font_size_override("font_size", point_size)
    label.mouse_filter = MOUSE_FILTER_IGNORE
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.text = words
    UI.place(label, paper, box)
    return label

func _action(words: String, box: Rect2) -> Button:
    var button := UI.button(paper, words, box, _acknowledge)
    var blank := StyleBoxEmpty.new()
    for state in ["normal", "pressed", "hover", "hover_pressed"]:
        button.add_theme_stylebox_override(state, blank)
    var focus := StyleBoxFlat.new()
    focus.bg_color = Color.TRANSPARENT
    focus.border_color = RED
    focus.border_width_bottom = 1
    button.add_theme_stylebox_override("focus", focus)
    button.add_theme_font_override("font", _font())
    button.add_theme_font_size_override("font_size", 29)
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

