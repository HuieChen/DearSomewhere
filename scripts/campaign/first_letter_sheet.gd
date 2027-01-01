extends Control
## Only the paper above the lip of the envelope can be seen or picked up.
signal finished
signal cue(kind: String)

const Writing=preload("res://scripts/rebuild/character_handwriting.gd")
const HAND_PATH=Writing.GRANDMA_FILE
static var ZH_HAND:FontFile=Writing.grandma_chinese()
const EN_HAND=Writing.LATIN
const Seal = preload("res://scripts/campaign/first_letter_seal.gd")
const ENVELOPE := Rect2(204, 84, 628, 407)
const FOLDED := Rect2(320, 107, 396, 256)
const OPEN := Rect2(204, -106, 628, 812)
const PAPER := preload("res://scripts/campaign/authored_mail.gd").JO_PAPER_REGION
const FRONT := Rect2(PAPER.position, Vector2(PAPER.size.x, PAPER.size.y * .5))
const BACK := Rect2(PAPER.position + Vector2.DOWN * FRONT.size.y, FRONT.size)
var paper: Texture2D = Seal.Art.texture("grandmother_sheet")
enum Phase { INSIDE, FOLDED, READING }

var leaf_count:=1
var open_rect:=OPEN
var phase: Phase
var envelope: Control
var progress := 0.0
var handling_hint:Label
var rest := 0.0
var dragging := false
var completing := false
var origin := Vector2.ZERO
var grip_progress := 0.0
var max_travel := 0.0
# Measured in logical desk pixels, like the other letters.
const REVERSE_TRAVEL := 24.0
var pull_trail := 0.0
var motion: Tween
var ink_view:SubViewport
var ink_ready:=false
var queued_open:=false
var blocked:=false
var edge_motion:Tween
var lift:=0.0:
    set(value):
        lift=value
        queue_redraw()

func _edge(amount:float)->void:
    if completing or phase==Phase.READING:return
    if edge_motion:edge_motion.kill()
    edge_motion=create_tween().set_trans(Tween.TRANS_SINE)
    edge_motion.tween_property(self,"lift",amount,.14)

func _show_edge()->void:
    if dragging or completing or lift>0 or max_travel>0:return
    _edge(1.0)
    edge_motion.tween_property(self,"lift",0.0,.36)

static func new_ink_surface()->SubViewport:
    var target:=SubViewport.new()
    target.name="WrittenFoldSurface"
    target.disable_3d=true
    target.gui_disable_input=true
    target.transparent_bg=true
    target.size=Vector2i(OPEN.size*2)
    target.render_target_update_mode=SubViewport.UPDATE_DISABLED
    return target

func write_page(text:String,english:bool,writer:String="grandmother")->void:
    if phase!=Phase.FOLDED:return
    if RenderingServer.frame_post_draw.is_connected(_ink_rendered):
        RenderingServer.frame_post_draw.disconnect(_ink_rendered)
    ink_ready=false
    if not is_instance_valid(ink_view):
        ink_view=new_ink_surface()
        add_child(ink_view)
    for child in ink_view.get_children():
        ink_view.remove_child(child)
        child.queue_free()
    ink_view.render_target_update_mode=SubViewport.UPDATE_ONCE
    var plane:=Control.new()
    plane.scale=Vector2.ONE*2
    ink_view.add_child(plane)
    var paper_bounds:=Rect2(Vector2.ZERO,OPEN.size)
    var inset:=paper_bounds.grow_individual(-36,-40,-36,-83) if writer in ["maya_truth","future_self"] else paper_bounds.grow_individual(-32,-35,-32,-69)
    var words:=preload("res://scripts/ui/paper_ui.gd").body(plane,text,inset,25 if english else 26)
    words.name="WrittenLetterInk"
    words.visible_characters=-1
    words.scroll_active=false
    words.selection_enabled=false
    words.add_theme_font_override("normal_font",EN_HAND if english else ZH_HAND)
    words.add_theme_color_override("default_color",Color("423a34"))
    words.add_theme_constant_override("line_separation",2)
    preload("res://scripts/campaign/letter_ink.gd").set_writer(words,writer,english)
    if DisplayServer.get_name()=="headless":
        ink_ready=true
    else:
        RenderingServer.frame_post_draw.connect(_ink_rendered,CONNECT_ONE_SHOT)

func _ink_rendered()->void:
    ink_ready=true
    queue_redraw()
    if queued_open:
        queued_open=false
        advance()

func _draw_ink(rect:Rect2,half:int,shade:=Color.WHITE)->void:
    if not ink_ready or not is_instance_valid(ink_view):return
    var source:=Rect2(Vector2(0,OPEN.size.y*half),Vector2(OPEN.size.x*2,OPEN.size.y))
    draw_texture_rect_region(ink_view.get_texture(),rect,source,shade)

func configure(next_phase: Phase, leaves:=1) -> void:
    leaf_count=clampi(leaves,1,5)
    phase = next_phase
    preload("res://scripts/campaign/authored_mail.gd").filter_paper(self)
    if phase == Phase.INSIDE:
        envelope = Seal.new()
        envelope.flap = 1.0
        envelope.mouse_filter = MOUSE_FILTER_IGNORE
        envelope.show_behind_parent = true
        add_child(envelope)
        envelope.size = ENVELOPE.size
    mouse_filter = MOUSE_FILTER_IGNORE if phase == Phase.READING else MOUSE_FILTER_STOP
    mouse_default_cursor_shape = CURSOR_DRAG
    if phase!=Phase.READING and not mouse_entered.is_connected(_edge):
        mouse_entered.connect(_edge.bind(.78))
        mouse_exited.connect(_edge.bind(0.0))
        create_tween().tween_interval(.68).finished.connect(_show_edge)
    _pose(0.0)

func _pose(value: float) -> void:
    progress = value
    # Clear the instruction before the envelope crosses it. A short pull
    # that returns to rest brings the same localized instruction back.
    if is_instance_valid(handling_hint):
        handling_hint.modulate.a = 1.0 - smoothstep(.08, .36, value)
    if envelope:
        envelope.position = ENVELOPE.position + Vector2.DOWN * (195.0 * value)
        envelope.modulate.a = 1.0 - smoothstep(.77, 1.0, value)
    queue_redraw()

func _land(value: float) -> void:
    rest = value
    queue_redraw()

func _insert_rect() -> Rect2:
    var rect := FOLDED
    rect.position.y = lerpf(lerpf(116.0, -24.0, progress), FOLDED.position.y, rest)
    rect.position.y -= lift*6.0*(1.0-smoothstep(.0,.32,progress))
    return rect

func _visible_insert(index := 0) -> Rect2:
    var rect := _insert_rect()
    rect.position += Vector2(9,-5) * index
    var lip := envelope.position.y + (Seal.MOUTH_Y - Seal.BODY.position.y) * ENVELOPE.size.y / Seal.BODY.size.y
    rect.size.y = clampf(lip - rect.position.y, 0.0, rect.size.y)
    return rect

func _has_point(point: Vector2) -> bool:
    if phase == Phase.INSIDE and is_instance_valid(envelope):
        for i in leaf_count:
            if _visible_insert(i).has_point(point):return true
        return false
    if phase != Phase.FOLDED:return false
    # On a quick re-grip the moving fold may have left its old bounds.
    var t:=_visible_progress()
    var face:=_upper_face(t)
    if t>.5:face.size.y+=_exposed_height(face.size.y,t)
    return face.has_point(point)

func _gui_input(event: InputEvent) -> void:
    if completing or queued_open or phase == Phase.READING:
        return
    if event.is_action_pressed("ui_accept"):
        advance();accept_event();return
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed and not event.canceled:
            _stop_motion()
            dragging = true
            blocked = false
            _edge(1.0)
            cue.emit("paper_touch")
            origin = event.position
            grip_progress = progress
            max_travel = 0.0
            pull_trail = 0.0
        elif dragging:
            if not event.canceled:_track(event.position)
            dragging = false
            # Progress from a cancelled pull remains visible during the
            # rebound. A new sideways or reverse drag must not spend it.
            var travel:float = (event.position.y-origin.y) * (-1.0 if phase==Phase.INSIDE else 1.0)
            var span:=140.0 if phase==Phase.INSIDE else 155.0
            var tap:=max_travel<6.0 and grip_progress*span<6.0
            var forward:bool=travel>=6.0 and travel>pull_trail and (grip_progress<=0.0 or travel>=absf(event.position.x-origin.x))
            if not event.canceled and (tap or (progress>=.58 and forward)):
                advance()
            else:
                _return_to_rest()
        accept_event()
    elif event is InputEventMouseMotion and dragging:
        if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
            _track(event.position)
        else:
            # A dropped release followed by a hover is not a second pull.
            dragging=false
            _return_to_rest()
        accept_event()

func _track(point: Vector2) -> void:
    max_travel = maxf(max_travel, point.distance_to(origin))
    var dy := point.y - origin.y
    var travel:=-dy if phase==Phase.INSIDE else dy
    # A deliberate push back cancels even if the paper still sticks out.
    # Moving forward again uses the same gesture without an extra click.
    var allowance:=REVERSE_TRAVEL/maxf(.1,get_global_transform().y.length())
    pull_trail=clampf(pull_trail,travel-allowance,travel+allowance)
    var delta:=travel/(140.0 if phase==Phase.INSIDE else 155.0)
    if not blocked and max_travel>22.0 and delta<-.06 and grip_progress+delta<=0.0:
        blocked=true
        cue.emit("paper_stop")
        _edge(1.45)
        edge_motion.tween_property(self,"lift",.78,.20)
    _pose(clampf(grip_progress + delta, 0.0, 1.0))

func _notification(what: int) -> void:
    if dragging and what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT]:
        dragging = false
        _return_to_rest()

func _stop_motion() -> void:
    if motion and motion.is_valid():
        motion.kill()

func _return_to_rest() -> void:
    _stop_motion()
    motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    _edge(0.0)
    motion.tween_method(_pose, progress, 0.0, .16)

func advance() -> void:
    if completing or phase == Phase.READING:
        return
    if is_instance_valid(ink_view) and not ink_ready:
        queued_open=true
        return
    completing = true
    dragging = false
    _stop_motion()
    cue.emit("paper" if phase == Phase.INSIDE else "flip")
    motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    motion.tween_method(_pose, progress, 1.0, lerpf(.30,.09,progress))
    if phase == Phase.INSIDE:
        motion.tween_method(_land, 0.0, 1.0, .20)
    motion.tween_callback(finished.emit)

func _visible_progress()->float:
    # Keep the input from the first frame, but never display an unprinted face.
    return 0.0 if is_instance_valid(ink_view) and not ink_ready else progress

func _upper_face(t:float)->Rect2:
    # Move the crease at the same rate as the free edge. In particular the
    # lower edge never runs past the end of the page before settling back.
    var opening := .5-.5*cos(PI*t)
    var width := lerpf(FOLDED.size.x, open_rect.size.x, opening)
    var half_height := lerpf(FOLDED.size.y, open_rect.size.y * .5, opening)
    var hinge := lerpf(FOLDED.end.y, open_rect.get_center().y, opening)
    var x := lerpf(FOLDED.get_center().x,open_rect.get_center().x,opening) - width*.5
    return Rect2(x, hinge - half_height, width, half_height)

func _exposed_height(half_height:float,t:float)->float:
    return -half_height*cos(PI*t)

func _draw() -> void:
    if not paper:
        return
    if phase == Phase.READING:
        draw_texture_rect_region(paper, OPEN, PAPER)
        return
    if phase == Phase.INSIDE:
        if is_instance_valid(envelope):
            for i in range(leaf_count-1,-1,-1):
                var visible_part := _visible_insert(i)
                var sample := BACK
                sample.size.y *= visible_part.size.y / FOLDED.size.y
                sample.position.y = BACK.end.y - sample.size.y
                _draw_folded_face(visible_part, sample)
        return
    var t:=_visible_progress()
    var upper:=_upper_face(t)
    var x:=upper.position.x
    var hinge:=upper.end.y
    var width:=upper.size.x
    var half_height:=upper.size.y
    draw_texture_rect_region(paper, upper, FRONT)
    _draw_ink(upper,0)
    var tip := hinge+_exposed_height(half_height,t)
    # The two leaves used to coincide exactly, making a closed fold look
    # like one blank sheet. Leave a narrow lip of the same stock showing.
    # Keep the writing covered until the player actually starts unfolding.
    var lip:=(10.0+lift*7.0)*(1.0-smoothstep(0.0,.32,t))
    if lip>.1:
        var edge:=Rect2(x,upper.position.y,width,lip+1.0)
        var sample:=Rect2(FRONT.position,Vector2(FRONT.size.x,FRONT.size.y*edge.size.y/half_height))
        draw_texture_rect_region(paper,edge,sample)
        draw_texture_rect_region(paper,Rect2(x,edge.end.y-3.0,width,2.0),sample,Color(.73,.69,.63))
        tip+=lip
    var panel := Rect2(x, minf(tip, hinge), width, absf(tip - hinge))
    if panel.size.y < .1:
        return
    if t < .5:
        _draw_folded_face(panel, BACK)
    else:
        var shade := lerpf(.83, 1.0, smoothstep(.5, 1.0, t))
        draw_texture_rect_region(paper, panel, BACK, Color(shade, shade, shade))
        _draw_ink(panel,1,Color(shade,shade,shade))

func _draw_folded_face(rect: Rect2, sample: Rect2) -> void:
    draw_set_transform(Vector2(0, rect.end.y), 0.0, Vector2(1, -1))
    draw_texture_rect_region(paper, Rect2(rect.position.x, 0, rect.size.x, rect.size.y), sample, Color(.95, .93, .90))
    draw_set_transform(Vector2.ZERO)
