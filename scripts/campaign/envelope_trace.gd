extends Control
## Postal marks are drawn in the envelope's own coordinates. The glass only changes ink legibility.
signal prepared
signal paper_moved
const HAND = preload("res://modules/restaurant/assets/fonts/lxgw_wenkai_lite.ttf")
const PAW = preload("res://assets/ui/inspection/paw_seal.png")
const PAW_INK = preload("res://scripts/campaign/paw_imprint.gdshader")
const RED := Color("995a58")
const GRAPHITE := Color("645a52")
const TRACE_CENTRES := {"fur":Vector2(.51,.57), "civic":Vector2(.76,.74), "returned":Vector2(.76,.74), "raking":Vector2(.53,.69)}
var kind: String
var centre: Vector2
var tilt := 0.0
var ready_to_read := true
var focused := false
var dragging := false
var pointer_origin := Vector2.ZERO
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
    ready_to_read = restored or kind != "raking"
    if kind in ["civic","fur","returned"]:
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
        paw.size = Vector2(28,24) if kind!="fur" else Vector2(17,15)
        paw.position = centre - paw.size * .5
        if kind == "fur": paw.position -= Vector2(6,8)
        paw.rotation = -.10
    if kind == "raking":
        if restored:
            tilt = .85
        handle = Control.new()
        handle.name = "PaperEdge"
        handle.size = Vector2(85,64)
        handle.focus_mode = FOCUS_ALL
        handle.accessibility_name = "Tilt the paper" if en else "侧起信角"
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
            start_tilt = tilt
            handle.grab_focus()
            paper_moved.emit()
        elif dragging:
            dragging = false
            _check_fit()
        handle.accept_event()
    elif event is InputEventMouseMotion and dragging:
        var travel: Vector2 = handle.position + event.position - pointer_origin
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
        tilt = clampf(tilt - nudge.y / 80.0,0,1)
        _pose()
        handle.accept_event()

func _check_fit() -> void:
    if tilt >= .66:
        ready_to_read = true
        prepared.emit()
    _pose()

const CORNER_SIDE:=176.0
var bent_corner:=false

static func print_corner(surface:CanvasItem,foot:Vector2,moving:bool,english:bool)->void:
    var origin:=foot+Vector2(19,-84)
    var tint:=Color("99484f")
    var width:=201.0
    var top:=CORNER_SIDE-84-19
    var bottom:=top+44
    var x:=0.0 if moving else width
    surface.draw_polyline(PackedVector2Array([origin+Vector2(top,0),origin+Vector2(x,0),
        origin+Vector2(x,44),origin+Vector2(bottom,44)]),Color(tint,.8),2.4,true)
    var word:=("DUTY" if english else "社区") if moving else ("DESK" if english else "值班")
    surface.draw_string(HAND,origin+Vector2(3 if moving else 119,32),word,HORIZONTAL_ALIGNMENT_CENTER,78,25,tint)

func _draw() -> void:
    if kind.is_empty(): return
    # A dry pencil has a pale fringe until the loupe resolves its edge.
    var ink := GRAPHITE if focused else Color("8b7b6c")
    if kind=="returned" and not bent_corner and size.x>300:
        draw_set_transform(Vector2(0,size.y))
        for half in [true,false]:print_corner(self,Vector2.ZERO,half,en)
    draw_set_transform(centre)
    match kind:
        "civic":
            draw_arc(Vector2.ZERO,25,.3,5.8,38,Color(RED,.67),1.1,true)
            draw_string(HAND,Vector2(-42,36),"Duty desk" if en else "社区值班",HORIZONTAL_ALIGNMENT_CENTER,84,12 if en else 13,Color("653e37") if focused else Color("754b43"))
        "fur":
            for strand in [[Vector2(10,2),Vector2(16,-1),Vector2(27,-2)],[Vector2(13,6),Vector2(23,4),Vector2(30,6)],[Vector2(9,-1),Vector2(17,-6),Vector2(28,-8)]]:
                draw_polyline(PackedVector2Array(strand),Color("8d7563"),2.1,true)
                draw_polyline(PackedVector2Array(strand),Color("f5e5bd"),1.25,true)
        "returned":
            draw_string(HAND,Vector2(-13,31),"07",HORIZONTAL_ALIGNMENT_CENTER,26,13,ink)
            for y in [0,4,7]:
                draw_line(Vector2(-85,y),Vector2(-34,y-3),GRAPHITE,2,true)
        "raking":
            var strength := smoothstep(.08,.75,tilt)
            var message := "Same place" if en else "老地方"
            var shadow := Color(.32,.25,.26,lerpf(.15,.91,strength))
            var light := Color(.99,.93,.79,lerpf(.13,.95,strength))
            draw_string(HAND,Vector2(-42,6),message,HORIZONTAL_ALIGNMENT_CENTER,84,12 if en else 13,light)
            draw_string(HAND,Vector2(-43,5),message,HORIZONTAL_ALIGNMENT_CENTER,84,12 if en else 13,shadow)
            draw_arc(Vector2(4,-26),39,.25,2.8,38,Color("a78762",.74),2.3,true)
            draw_set_transform(Vector2.ZERO)
            var corner := size-Vector2(22,22)
            var fold := PackedVector2Array([corner-Vector2(37,1),corner-Vector2(1,28+tilt*11),corner-Vector2(4,3)])
            draw_colored_polygon(fold,Color("e1c9ab"))
            draw_line(fold[0],fold[1],Color("927c65"),1.3,true)
    if is_instance_valid(handle) and handle.has_focus() and not dragging and not ready_to_read:
        draw_set_transform(Vector2.ZERO)
        var wash:=StyleBoxFlat.new()
        wash.bg_color=Color(RED,.18)
        wash.set_corner_radius_all(8)
        draw_style_box(wash,handle.get_rect().grow(-4.0))
