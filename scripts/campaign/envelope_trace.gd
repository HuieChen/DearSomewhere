extends Control
## Postal marks are drawn in the envelope's own coordinates. The glass only changes ink legibility.
signal prepared
signal paper_moved
const HAND = preload("res://assets/fonts/handwriting/LXGWWenKaiTC-Regular.ttf")
const PAW = preload("res://assets/ui/inspection/paw_seal.png")
const PAW_INK = preload("res://scripts/campaign/paw_imprint.gdshader")
const RED := Color("995a58")
const GRAPHITE := Color("645a52")
const TRACE_CENTRES := {"brush":Vector2(.72,.80), "fur":Vector2(.51,.57), "civic":Vector2(.76,.74), "postmark":Vector2(.63,.64), "raking":Vector2(.53,.69)}
var kind: String
var centre: Vector2
var loose := Vector2(66, -56)
var tilt := 0.0
var ready_to_read := true
var focused := false
var dragging := false
var pointer_origin := Vector2.ZERO
var start_offset := Vector2.ZERO
var start_tilt := 0.0
var handle: Control
var focus_material: ShaderMaterial
var focus_ease: Tween
var ink_clarity := 0.0
var face: Control
var en := false

func configure(type: String, restored: bool, art: Control, english: bool) -> void:
    kind = type
    face = art
    en = english
    name = "EnvelopeTrace"
    centre = size * Vector2(TRACE_CENTRES[kind])
    mouse_filter = MOUSE_FILTER_IGNORE
    ready_to_read = restored or kind not in ["postmark","raking"]
    if kind in ["civic","fur"]:
        var crop := AtlasTexture.new()
        crop.atlas = PAW
        crop.region = Rect2(150,190,500,430)
        var paw := TextureRect.new()
        paw.name = "PrintedPaw"
        paw.texture = crop
        paw.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        paw.mouse_filter = MOUSE_FILTER_IGNORE
        var ink := ShaderMaterial.new()
        ink.shader = PAW_INK
        if kind == "fur": ink.set_shader_parameter("ink",Color("643438"))
        paw.material = ink
        add_child(paw)
        paw.size = Vector2(28,24) if kind=="civic" else Vector2(17,15)
        paw.position = centre - paw.size * .5
        if kind == "fur": paw.position -= Vector2(6,8)
        paw.rotation = -.10
    if kind in ["postmark","raking"]:
        if restored:
            loose = Vector2.ZERO
            tilt = .85
        handle = Control.new()
        handle.name = "PostalFragment" if kind=="postmark" else "PaperEdge"
        handle.size = Vector2(78,83) if kind=="postmark" else Vector2(85,64)
        handle.focus_mode = FOCUS_ALL
        handle.accessibility_name = ("Match the torn stamp" if en else "拼合邮戳") if kind=="postmark" else ("Tilt the paper" if en else "侧起信角")
        handle.accessibility_description = "Arrow keys to adjust, Enter to settle." if en else "方向键调整，回车放下。"
        handle.mouse_default_cursor_shape = CURSOR_DRAG
        add_child(handle)
        handle.gui_input.connect(_handle_input)
        handle.focus_entered.connect(queue_redraw)
        handle.focus_exited.connect(queue_redraw)
        _pose()
    queue_redraw()

func sight(nearby: bool) -> void:
    if nearby != focused:
        focused = nearby
        if focus_material:
            if focus_ease: focus_ease.kill()
            focus_ease = create_tween()
            focus_ease.tween_method(_focus_ink,ink_clarity,1.0 if nearby else 0.0,.10)
        queue_redraw()

func _focus_ink(amount: float) -> void:
    ink_clarity = amount
    focus_material.set_shader_parameter("clarity",amount)

func _pose() -> void:
    if kind == "postmark":
        handle.position = centre + loose + Vector2(-8,-39)
    else:
        handle.position = size - handle.size - Vector2(15,17)
        face.pivot_offset = face.size*.5
        face.rotation = -.022 * tilt
        pivot_offset = size * .5
        rotation = face.rotation
    handle.mouse_filter = MOUSE_FILTER_IGNORE if ready_to_read else MOUSE_FILTER_STOP
    if ready_to_read:
        handle.focus_mode = FOCUS_NONE
    queue_redraw()

func _handle_input(event: InputEvent) -> void:
    if ready_to_read: return
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed:
            dragging = true
            pointer_origin = (handle.position + event.position)
            start_offset = loose
            start_tilt = tilt
            handle.grab_focus()
            paper_moved.emit()
        elif dragging:
            dragging = false
            _check_fit()
        handle.accept_event()
    elif event is InputEventMouseMotion and dragging:
        var travel: Vector2 = handle.position + event.position - pointer_origin
        if kind == "postmark":
            loose = (start_offset + travel).clamp(Vector2(-85,-94),Vector2(105,76))
        else:
            tilt = clampf(start_tilt - travel.y / 80.0,0,1)
        _pose()
        handle.accept_event()
    elif event is InputEventKey and event.pressed:
        var nudge := Vector2.ZERO
        match event.keycode:
            KEY_LEFT: nudge.x = -8
            KEY_RIGHT: nudge.x = 8
            KEY_UP: nudge.y = -8
            KEY_DOWN: nudge.y = 8
            KEY_ENTER, KEY_SPACE:
                _check_fit()
                handle.accept_event()
                return
            _: return
        if kind=="postmark":
            loose = (loose+nudge).clamp(Vector2(-85,-94),Vector2(105,76))
        else:
            tilt = clampf(tilt - nudge.y / 80.0,0,1)
        _pose()
        handle.accept_event()

func _check_fit() -> void:
    if (kind=="postmark" and loose.length()<=15) or (kind=="raking" and tilt>=.66):
        ready_to_read = true
        if kind=="postmark": loose = Vector2.ZERO
        prepared.emit()
    _pose()

func _draw() -> void:
    if kind.is_empty(): return
    # A dry pencil has a pale fringe until the loupe resolves its edge.
    var ink := GRAPHITE if focused else Color("8b7b6c")
    draw_set_transform(centre)
    match kind:
        "brush":
            var stem := PackedVector2Array([Vector2(-19,9),Vector2(24,-16),Vector2(26,-13),Vector2(-16,12)])
            draw_colored_polygon(stem,ink)
            draw_polyline(PackedVector2Array([Vector2(-13,6),Vector2(-20,5),Vector2(-25,11),Vector2(-31,16),Vector2(-23,15),Vector2(-18,15),Vector2(-13,9)]),ink,1.7,true)
            draw_line(Vector2(-5,2),Vector2(-3,5),Color("ab785d"),2,true)
            draw_line(Vector2(9,13),Vector2(30,10),Color(ink,.67),1.4,true)
            draw_string(HAND,Vector2(-30,34),"Study 03" if en else "习作 03",HORIZONTAL_ALIGNMENT_LEFT,85,14,ink)
        "civic":
            draw_arc(Vector2.ZERO,25,.3,5.8,38,Color(RED,.67),1.1,true)
            draw_string(HAND,Vector2(-39,39),"CIVIC POST" if en else "社区值班",HORIZONTAL_ALIGNMENT_CENTER,78,13,ink)
        "fur":
            for strand in [[Vector2(10,2),Vector2(16,-1),Vector2(27,-2)],[Vector2(13,6),Vector2(23,4),Vector2(30,6)],[Vector2(9,-1),Vector2(17,-6),Vector2(28,-8)]]:
                draw_polyline(PackedVector2Array(strand),Color("8d7563"),2.1,true)
                draw_polyline(PackedVector2Array(strand),Color("f5e5bd"),1.25,true)
        "postmark":
            _stamp_half(false)
            draw_set_transform(centre+loose)
            _stamp_half(true)
        "raking":
            var strength := smoothstep(.08,.75,tilt)
            var message := "12:10"
            var shadow := Color(.32,.25,.26,lerpf(.15,.91,strength))
            var light := Color(.99,.93,.79,lerpf(.13,.95,strength))
            draw_string(HAND,Vector2(-54,10),message,HORIZONTAL_ALIGNMENT_LEFT,64,22,light)
            draw_string(HAND,Vector2(-55,9),message,HORIZONTAL_ALIGNMENT_LEFT,64,22,shadow)
            draw_arc(Vector2(29,2),13,PI,TAU,20,shadow,2,true)
            for side in [-1,1]:
                draw_rect(Rect2(26+side*12,1,6,12),shadow)
            draw_set_transform(Vector2.ZERO)
            var corner := size-Vector2(22,22)
            var fold := PackedVector2Array([corner-Vector2(37,1),corner-Vector2(1,28+tilt*11),corner-Vector2(4,3)])
            draw_colored_polygon(fold,Color("e1c9ab"))
            draw_line(fold[0],fold[1],Color("927c65"),1.3,true)
    if is_instance_valid(handle) and handle.has_focus() and not dragging and not ready_to_read:
        draw_set_transform(Vector2.ZERO)
        draw_line(handle.position+Vector2(9,handle.size.y-3),handle.position+handle.size-Vector2(9,3),Color(RED,.65),1.2,true)

func _stamp_half(right: bool) -> void:
    var seam := PackedVector2Array([Vector2(0,-36),Vector2(4,-23),Vector2(-2,-10),Vector2(3,2),Vector2(-3,14),Vector2(2,27),Vector2(0,36)])
    var outline := seam.duplicate()
    var end := 50.0 if right else -50.0
    outline.append(Vector2(end,34))
    outline.append(Vector2(end,-33))
    draw_colored_polygon(outline,Color("eee0c5") if right else Color("e7d4b6"))
    if right and not ready_to_read:
        draw_polyline(seam,Color("987b66"),1.35,true)
    var start := -PI*.5 if right else PI*.5
    for radius in [20.0,25.0]:
        draw_arc(Vector2.ZERO,radius,start,start+PI,30,RED,1.7,true)
    draw_string(HAND,Vector2(2 if right else -24,6),"7" if right else "0",HORIZONTAL_ALIGNMENT_CENTER,22,19,RED)

