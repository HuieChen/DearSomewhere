extends Control
## Only the paper above the lip of the envelope can be seen or picked up.
signal finished
signal cue(kind: String)

const HAND_PATH="res://assets/fonts/grandma_20261205/Xiaolai-Regular.ttf"
static var ZH_HAND:FontFile=_load_hand()
const EN_HAND=preload("res://assets/fonts/Caveat.ttf")

static func _load_hand()->FontFile:
    var font:=FontFile.new()
    font.data=FileAccess.get_file_as_bytes(HAND_PATH)
    return font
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
var phase: Phase
var envelope: Control
var progress := 0.0
var rest := 0.0
var dragging := false
var completing := false
var origin := Vector2.ZERO
var max_travel := 0.0
var motion: Tween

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
    _pose(0.0)

func _pose(value: float) -> void:
    progress = value
    if envelope:
        envelope.position = ENVELOPE.position + Vector2.DOWN * (195.0 * value)
        envelope.modulate.a = 1.0 - smoothstep(.77, 1.0, value)
    queue_redraw()

func _land(value: float) -> void:
    rest = value
    queue_redraw()

func _insert_rect() -> Rect2:
    var rect := FOLDED
    rect.position.y = lerpf(lerpf(116.0, 15.0, progress), FOLDED.position.y, rest)
    return rect

func _visible_insert() -> Rect2:
    var rect := _insert_rect()
    var lip := envelope.position.y + (Seal.MOUTH_Y - Seal.BODY.position.y) * ENVELOPE.size.y / Seal.BODY.size.y
    rect.size.y = clampf(lip - rect.position.y, 0.0, rect.size.y)
    return rect

func interaction_feedback_rect() -> Rect2:
    if phase == Phase.INSIDE and is_instance_valid(envelope):return _visible_insert()
    return FOLDED

func _has_point(point: Vector2) -> bool:
    if phase == Phase.INSIDE and is_instance_valid(envelope):
        return _visible_insert().has_point(point)
    return phase == Phase.FOLDED and FOLDED.has_point(point)

func _gui_input(event: InputEvent) -> void:
    if completing or phase == Phase.READING:
        return
    if event.is_action_pressed("ui_accept"):
        advance();accept_event();return
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed:
            _stop_motion()
            dragging = true
            origin = event.position
            max_travel = 0.0
        elif dragging:
            _track(event.position)
            dragging = false
            if not event.canceled and (progress >= .58 or (max_travel < 6.0 and _has_point(event.position))):
                advance()
            else:
                _return_to_rest()
        accept_event()
    elif event is InputEventMouseMotion and dragging:
        _track(event.position)
        accept_event()

func _track(point: Vector2) -> void:
    max_travel = maxf(max_travel, point.distance_to(origin))
    var dy := point.y - origin.y
    _pose(clampf(-dy / 140.0 if phase == Phase.INSIDE else dy / 155.0, 0.0, 1.0))

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and dragging:
        dragging = false
        _return_to_rest()

func _stop_motion() -> void:
    if motion and motion.is_valid():
        motion.kill()

func _return_to_rest() -> void:
    _stop_motion()
    motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    motion.tween_method(_pose, progress, 0.0, .16)

func advance() -> void:
    if completing or phase == Phase.READING:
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

func _draw() -> void:
    if not paper:
        return
    if phase == Phase.READING:
        draw_texture_rect_region(paper, OPEN, PAPER)
        return
    if phase == Phase.INSIDE:
        if is_instance_valid(envelope):
            var visible_part := _visible_insert()
            var sample := BACK
            sample.size.y *= visible_part.size.y / FOLDED.size.y
            sample.position.y = BACK.end.y - sample.size.y
            for i in range(leaf_count-1,0,-1):
                var behind:=Rect2(visible_part.position+Vector2(9,-5)*i,visible_part.size)
                behind.size.y+=5*i
                _draw_folded_face(behind,sample)
            _draw_folded_face(visible_part, sample)
        return
    var t := progress
    var width := lerpf(FOLDED.size.x, OPEN.size.x, smoothstep(0, 1, t))
    var half_height := lerpf(FOLDED.size.y, OPEN.size.y * .5, t)
    var hinge := lerpf(FOLDED.end.y, OPEN.get_center().y, t)
    var x := (size.x - width) * .5
    draw_texture_rect_region(paper, Rect2(x, hinge - half_height, width, half_height), FRONT)
    var tip := hinge - half_height * cos(PI * t)
    var panel := Rect2(x, minf(tip, hinge), width, absf(tip - hinge))
    if panel.size.y < .1:
        return
    if t < .5:
        _draw_folded_face(panel, BACK)
    else:
        var shade := lerpf(.83, 1.0, smoothstep(.5, 1.0, t))
        draw_texture_rect_region(paper, panel, BACK, Color(shade, shade, shade))

func _draw_folded_face(rect: Rect2, sample: Rect2) -> void:
    draw_set_transform(Vector2(0, rect.end.y), 0.0, Vector2(1, -1))
    draw_texture_rect_region(paper, Rect2(rect.position.x, 0, rect.size.x, rect.size.y), sample, Color(.95, .93, .90))
    draw_set_transform(Vector2.ZERO)
