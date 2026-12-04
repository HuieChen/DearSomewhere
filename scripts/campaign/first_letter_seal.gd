extends Control
## The original button-and-string envelope, registered around its stitched pocket.
signal opened
signal paper_lifted

const Art = preload("res://scripts/campaign/campaign_art.gd")
# Keep the flap hinge and stitched pocket registered in both 1500 px source canvases.
const BODY := Rect2(210, 551, 1080, 700)
const CLOSED_IMAGE := Rect2(165, 490, 1170, 850)
const OPEN_IMAGE := Rect2(190, 267, 1115, 1040)
const MOUTH_Y := 730.0
const BUTTON := Vector2(769, 750)
const STRING_END := Vector2(1044, 820)
var art: Texture2D = Art.texture("grandmother_closed")
var open_art: Texture2D = Art.texture("grandmother_opened")
var lift := 0.0:
    set(value):
        lift = value
        queue_redraw()
var pulling := false
var opening := false
var press_at := Vector2.ZERO
var travelled := 0.0
var motion: Tween

func _ready() -> void:
    mouse_default_cursor_shape = CURSOR_POINTING_HAND

func _has_point(point: Vector2) -> bool:
    var pixel := BODY.position + point / size * BODY.size
    var tail := Geometry2D.get_closest_point_to_segment(pixel, BUTTON, STRING_END)
    var loop := Geometry2D.get_closest_point_to_segment(pixel, BUTTON, Vector2(770, 990))
    return pixel.distance_to(tail) <= 34.0 or pixel.distance_to(loop) <= 74.0

func _gui_input(event: InputEvent) -> void:
    if opening:
        return
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed:
            _stop_motion()
            pulling = true
            press_at = event.position
            travelled = 0.0
            lift = .025
        elif pulling:
            _track(event.position)
            pulling = false
            if not event.canceled and (lift >= .54 or (travelled < 6.0 and _has_point(event.position))):
                open_seal()
            else:
                _settle()
        accept_event()
    elif event is InputEventMouseMotion and pulling:
        _track(event.position)
        accept_event()

func _track(point: Vector2) -> void:
    travelled = maxf(travelled, point.distance_to(press_at))
    lift = clampf(.025 + (press_at.y - point.y) / (size.y * .48), 0, .88)

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and pulling:
        pulling = false
        _settle()

func _stop_motion() -> void:
    if motion and motion.is_valid():
        motion.kill()

func _settle() -> void:
    _stop_motion()
    motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    motion.tween_property(self, "lift", 0.0, .17)

func open_seal() -> void:
    if opening:
        return
    opening = true
    pulling = false
    _stop_motion()
    paper_lifted.emit()
    motion = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    motion.tween_property(self, "lift", 1.0, lerpf(.32, .14, lift))
    motion.tween_interval(.09)
    motion.tween_callback(opened.emit)

func _draw() -> void:
    var ratio := size / BODY.size
    if lift > 0.0 and open_art:
        var lip := (MOUTH_Y - BODY.position.y) * ratio.y
        var top := Rect2(OPEN_IMAGE.position, Vector2(OPEN_IMAGE.size.x, MOUTH_Y - OPEN_IMAGE.position.y))
        var bottom := Rect2(top.position.x, MOUTH_Y, top.size.x, OPEN_IMAGE.end.y - MOUTH_Y)
        var left := (top.position.x - BODY.position.x) * ratio.x
        var height := top.size.y * ratio.y * smoothstep(0.0, 1.0, lift)
        draw_texture_rect_region(open_art, Rect2(left, lip, bottom.size.x * ratio.x, bottom.size.y * ratio.y), bottom)
        if height > 0.1:
            draw_texture_rect_region(open_art, Rect2(left, lip - height, top.size.x * ratio.x, height), top)
    if lift < 1.0 and art:
        var destination := Rect2((CLOSED_IMAGE.position - BODY.position) * ratio, CLOSED_IMAGE.size * ratio)
        draw_texture_rect_region(art, destination, CLOSED_IMAGE, Color(1, 1, 1, 1.0 - smoothstep(0.05, 0.82, lift)))
