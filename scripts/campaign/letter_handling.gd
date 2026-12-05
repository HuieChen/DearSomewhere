extends Control
## Each pair is the thing in the player's hand and the part of the desk it belongs on.
const Mail = preload("res://scripts/campaign/authored_mail.gd")
const Desk = preload("res://scripts/campaign/daily_mail_desk.gd")
const UI = preload("res://scripts/ui/paper_ui.gd")
const WORK := {
    "mayor":[["folded","unfold"],["loupe","receipt"],["receipt","file"]],
    "portfolio":[["zhou_sheet","fold"],["folded","zhou_open"],["flap","zhou_address"],["stamp","zhou_address"]],
    "returned_mayor":[["cici_sheet","cici_open"],["flap","cici_open"],["stamp","cici_closed"]],
    "cat_letter":[["cici_sheet","fold"],["folded","cat_closed"],["flap","cat_closed"]],
    "future_self":[["war_sheet","fold"],["folded","thanks_sheet"],["folded","war_closed"]],
    "old_quarrel":[["cici_sheet","fold"],["folded","cici_open"],["flap","cici_closed"]],
    "maya_private":[["folded","fold"],["folded","thanks_open"],["flap","thanks_open"],["stamp","thanks_closed"]],
    "solmere":[["folded","unfold"],["pin","thanks_sheet"]],
    "dog_gift":[["lid","parcel"],["band","parcel"],["tag","parcel"]],
    "cover_letter":[["zhou_sheet","zhou_open"],["zhou_note","zhou_open"],["flap","zhou_address"],["stamp","zhou_address"]],
    "somewhere":[["collage_sheet","fold"],["folded","collage_empty"],["flap","collage_open"],["pencil","collage_closed"],["collage_closed","outbox"]]
}
const SOURCE := Rect2(96, 58, 312, 202)
const DEST := Rect2(539, 58, 362, 202)
const CENTRE := Rect2(342, 12, 306, 310)
signal handled
var from_piece: Button
var to_piece: Button
var hint: Label
var base_position: Vector2
var down_at: Vector2
var tracking := false
var moving := false
var held := false
var caption: String
var localized: Callable
var host_sound: Node
var crease := false
var unfolding := false
var moving_art: Control
var returning:Tween

func configure(event_id: String, index: int, words: String, tr_text: Callable, sound: Node) -> void:
    localized = tr_text
    host_sound = sound
    caption = words
    var pair: Array = WORK[event_id][index]
    var source: String = pair[0]
    var destination: String = pair[1]
    crease = destination in ["fold","unfold"] or source == "flap"
    unfolding = destination == "unfold"
    var source_rect := SOURCE
    var target_rect := DEST
    if crease:
        var paper_rect := CENTRE
        if source in ["folded","flap"]:
            paper_rect = Rect2(300,55,390,217)
        _render(self, source if source != "flap" else destination, paper_rect)
        source_rect = Rect2(paper_rect.position, Vector2(paper_rect.size.x, paper_rect.size.y * .47))
        target_rect = Rect2(paper_rect.position + Vector2(0,paper_rect.size.y * .53), Vector2(paper_rect.size.x, paper_rect.size.y * .47))
        if unfolding:
            var first_edge := source_rect
            source_rect = target_rect
            target_rect = first_edge
    else:
        _render(self, destination, target_rect)
    to_piece = _handle("SequenceTarget", target_rect, caption)
    from_piece = _handle("SequenceAction", source_rect, caption)
    if not crease:
        moving_art = _render(from_piece, source, Rect2(Vector2.ZERO, source_rect.size))
    else:
        var line := Line2D.new()
        line.width = 2.5
        line.default_color = Color("986c46b5")
        line.points = PackedVector2Array([Vector2(412,163),Vector2(580,163)])
        add_child(line)
    hint = UI.label(self, "", Rect2(0, 340, 998, 66), 23, Desk.INK)
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.mouse_filter = MOUSE_FILTER_IGNORE
    hint.add_theme_color_override("font_outline_color", Color("4e3527"))
    hint.add_theme_constant_override("outline_size", 4)
    base_position = from_piece.position
    from_piece.gui_input.connect(_press_source)
    from_piece.pressed.connect(func(): _pick())
    to_piece.pressed.connect(func():
        if held: _place()
        else: _hint())
    _hint()

func _handle(id: String, rect: Rect2, words: String) -> Button:
    var button := Button.new()
    button.name = id
    button.flat = true
    button.accessibility_name = words
    button.tooltip_text = words
    button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
    Desk.bare(button)
    UI.place(button, self, rect)
    return button

func _hint() -> void:
    var instruction: String
    if crease:
        instruction = localized.call("把上沿带到下沿", "Bring the top edge down")
        if unfolding:instruction = localized.call("把下沿往上展开", "Lift the lower edge up")
    else:
        instruction = localized.call("拿起左边的物件", "Pick up the item on the left")
        if held: instruction = localized.call("放到右边", "Place it on the right")
    hint.text = caption + "  ·  " + instruction
    from_piece.accessibility_name = caption + " · " + instruction
    to_piece.accessibility_name = caption + " · " + str(localized.call("放在这里","Place here"))

func _pick() -> void:
    if not held: host_sound.play("paper")
    held = true
    if is_instance_valid(moving_art):
        moving_art.position.y = -9
        moving_art.rotation = -.035
    _hint()
    to_piece.grab_focus()

func _place() -> void:
    set_process_input(false)
    handled.emit()

func _press_source(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
        if returning and returning.is_valid():
            returning.kill()
            from_piece.position=base_position
        tracking = true
        moving = false
        down_at = get_global_transform_with_canvas().affine_inverse() * event.global_position

func _input(event: InputEvent) -> void:
    if not tracking:return
    var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position if event is InputEventMouse else Vector2.ZERO
    if event is InputEventMouseMotion:
        if not moving and down_at.distance_to(point) > 7:
            moving = true
            _pick()
        if moving:
            if crease:
                var travel := (down_at.y-point.y) if unfolding else (point.y-down_at.y)
                var amount := clampf(travel/165,0,1)
                get_node("WorkArt").scale.y = lerpf(1.0,1.32 if unfolding else .63,amount)
            else:
                from_piece.position = base_position + point-down_at
            get_viewport().set_input_as_handled()
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
        tracking = false
        if not moving:return
        moving = false
        get_viewport().set_input_as_handled()
        if crease:get_node("WorkArt").scale.y = 1
        if not event.canceled and to_piece.get_rect().has_point(point):
            _place()
        else:
            _return_piece()

func _return_piece()->void:
    held=false
    if returning:returning.kill()
    returning=create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    returning.tween_property(from_piece,"position",base_position,.17)
    if is_instance_valid(moving_art):
        returning.tween_property(moving_art,"position",Vector2.ZERO,.17)
        returning.tween_property(moving_art,"rotation",0.0,.17)
    if crease:get_node("WorkArt").scale.y=1
    _hint()

func _notification(what:int)->void:
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and tracking:
        tracking=false
        moving=false
        _return_piece()

func _render(parent: Control, role: String, frame: Rect2) -> Control:
    var art := Control.new()
    art.name = "WorkArt"
    art.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(art,parent,frame)
    var box := Rect2(Vector2.ZERO,frame.size)
    var mid := box.size*.5
    match role:
        "folded": Mail.place(art,"collage_insert",box)
        "flap": pass
        "receipt":
            Mail.place(art,"cici_sheet",box)
            UI.texture(art,"res://assets/ui/inspection/paw_seal.png",Rect2(mid-Vector2(33,38),Vector2(66,76))).mouse_filter=MOUSE_FILTER_IGNORE
        "loupe": UI.texture(art,"res://assets/ui/inspection/loupe.png",Rect2(mid-Vector2(80,80),Vector2(160,160))).mouse_filter=MOUSE_FILTER_IGNORE
        "file":
            Mail.place(art,"thanks_sheet",box)
            Mail.place(art,"war_sheet",Rect2(8,20,box.size.x-16,box.size.y-20))
            _strip(art,mid+Vector2(-64,-53),Vector2(128,13),Color("a89168"))
        "parcel","lid":
            var parcel := UI.texture(art,"res://assets/ui/inspection/parcel_dent.png",box)
            parcel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
            parcel.mouse_filter = MOUSE_FILTER_IGNORE
            if role == "lid":
                var top := Polygon2D.new()
                top.texture = parcel.texture
                top.uv = PackedVector2Array([Vector2(5,58),Vector2(668,8),Vector2(890,188),Vector2(69,251)])
                top.polygon = PackedVector2Array([Vector2(27,75),Vector2(232,60),Vector2(288,109),Vector2(49,129)])
                parcel.hide()
                art.add_child(top)
        "outbox":
            _strip(art,mid-Vector2(136,46),Vector2(272,92),Color("845a3b"))
            _strip(art,mid-Vector2(114,18),Vector2(228,31),Color("3f3029"))
            _strip(art,mid+Vector2(-130,31),Vector2(260,12),Color("ce985d"))
        "stamp","tag":
            var tag := role == "tag"
            var rect := Rect2(mid-Vector2(55,33),Vector2(110,66)) if tag else Rect2(mid-Vector2(38,30),Vector2(76,60))
            _strip(art,rect.position-Vector2(3,3),rect.size+Vector2(6,6),Color("f4dec0"))
            if tag:
                _strip(art,rect.position+Vector2(14,26),Vector2(63,2),Color("78654f"))
                _strip(art,rect.position+Vector2(14,39),Vector2(49,2),Color("78654f"))
            else:
                var stamp := AtlasTexture.new()
                stamp.atlas = preload("res://assets/authoring/campaign_mail_20261204/zhou_address.jpg")
                stamp.region = Rect2(299,635,65,62)
                stamp.filter_clip = true
                var ink := TextureRect.new()
                ink.texture = stamp
                ink.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
                ink.mouse_filter = MOUSE_FILTER_IGNORE
                UI.place(ink,art,rect)
        "band": _strip(art,mid-Vector2(108,10),Vector2(216,20),Color("ddc59b"))
        "pin":
            _strip(art,mid-Vector2(2,5),Vector2(4,34),Color("b6afa1"))
            _strip(art,mid-Vector2(10,13),Vector2(20,17),Color("9d5448"))
        "pencil":
            var shaft := _strip(art,mid-Vector2(65,6),Vector2(130,12),Color("c19152"))
            shaft.rotation = -.24
            var nib := Polygon2D.new()
            nib.polygon=PackedVector2Array([Vector2(-14,6),Vector2(0,0),Vector2(0,12)])
            nib.color=Color("554636")
            shaft.add_child(nib)
        _: Mail.place(art,role,box)
    return art

func _strip(parent: Control, pos: Vector2, dimensions: Vector2, shade: Color) -> ColorRect:
    var strip := ColorRect.new()
    strip.color = shade
    strip.mouse_filter = MOUSE_FILTER_IGNORE
    UI.place(strip,parent,Rect2(pos,dimensions))
    return strip
