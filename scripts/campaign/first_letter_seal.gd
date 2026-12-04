extends Control
## The flap and seal share the original envelope pixels and the fold at its top edge.
signal opened
signal paper_lifted

const Art = preload("res://scripts/campaign/campaign_art.gd")
# Tight bounds of the envelope on the authored 1492 × 1054 transparent canvas.
const SOURCE = Rect2(151, 116, 1185, 831)
const SEAL = Vector2(.509, .45)
const FLAP = [Vector2(.001,.002), Vector2(.996,.014), Vector2(.611,.472),
    Vector2(.597,.547), Vector2(.563,.599), Vector2(.526,.618),
    Vector2(.481,.618), Vector2(.442,.586), Vector2(.414,.537), Vector2(.408,.466)]
var art: Texture2D = Art.texture("envelope")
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
    return ((point / size - SEAL) / Vector2(.13,.19)).length_squared() <= 1.0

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
    if art == null:
        return
    draw_texture_rect_region(art, Rect2(Vector2.ZERO, size), SOURCE)
    if lift <= .001:
        return
    var base := PackedVector2Array()
    var folded := PackedVector2Array()
    var uv := PackedVector2Array()
    var kraft_uv := PackedVector2Array()
    var hinge := cos(lift * PI * .72)
    for point: Vector2 in FLAP:
        base.append(point * size)
        var crease := lerpf(.002, .014, point.x)
        folded.append(Vector2(point.x, crease + (point.y - crease) * hinge) * size)
        uv.append((SOURCE.position + point * SOURCE.size) / art.get_size())
        # Sample an unmarked part of the same envelope below the moving wax.
        var kraft := Vector2(.65,.36) + point * Vector2(.24,.33)
        kraft_uv.append((SOURCE.position + kraft * SOURCE.size) / art.get_size())
    draw_polygon(base, PackedColorArray([Color.WHITE]), kraft_uv, art)
    draw_colored_polygon(PackedVector2Array([base[0], base[1], Vector2(.511,.52)*size]), Color("7e5a3e"))
    # The folded cream sheet is visible only inside the mouth of the envelope.
    draw_colored_polygon(PackedVector2Array([Vector2(.08,.066)*size, Vector2(.915,.08)*size,
        Vector2(.515,.50)*size]), Color("f6e8cb"))
    if absf(hinge) > .008:
        if hinge > 0:
            draw_polygon(folded, PackedColorArray([Color.WHITE]), uv, art)
        else:
            draw_polygon(folded, PackedColorArray([Color(.89,.86,.82)]), kraft_uv, art)
