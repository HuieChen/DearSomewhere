extends Control
## A live view through the measured opening in the generated frame.
const FRAME = preload("res://assets/ui/inspection/loupe.png")
const OPTICS = preload("res://scripts/ui/inspection_loupe.gdshader")
# A 220 mm envelope is drawn 445 units wide on the mail pile. The opening
# occupies 763/1254 of the supplied image, giving this glass a 70 mm aperture.
const DESK_SIZE := Vector2(232, 232)
const CENTER = Vector2(499.5, 505.5) / 1254.0
# Extend the optical surface a few pixels under the brass rim.
const OPENING = Vector2(763, 781) / 1254.0

# Includes the clear lens and handle, leaving wood in the transparent corners clickable.
static func silhouette()->PackedVector2Array:
    var points:=PackedVector2Array()
    for i in 25:
        var angle:=deg_to_rad(57.0+i*335.0/24.0)
        points.append(CENTER+Vector2(cos(angle)*0.365,sin(angle)*0.37))
    points.append_array(PackedVector2Array([Vector2(.96,.85),Vector2(.97,.91),
            Vector2(.93,.96),Vector2(.86,.97),Vector2(.80,.92)]))
    return points

class FocusMarks extends Node2D:
    var progress := -1.0
    var radius := 0.0

    func _draw() -> void:
        if progress < 0:return
        # Two fine arcs close in at the sides of the measured aperture.
        var r:=radius*lerpf(.86,.56,progress)
        for angle:float in [0.0,PI]:
            draw_arc(Vector2.ZERO,r,angle-.23,angle+.23,12,Color("705936"),3.2,true)
            draw_arc(Vector2.ZERO,r,angle-.23,angle+.23,12,Color("fff1cf"),1.6,true)

var focus_marks := FocusMarks.new()

func set_reading_progress(value: float) -> void:
    if is_equal_approx(focus_marks.progress,value):return
    focus_marks.progress = value
    focus_marks.queue_redraw()

func _ready() -> void:
    mouse_filter = MOUSE_FILTER_IGNORE
    var copy := BackBufferCopy.new()
    copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
    add_child(copy)
    var glass := ColorRect.new()
    glass.name = "OpticalAperture"
    glass.mouse_filter = MOUSE_FILTER_IGNORE
    var optics := ShaderMaterial.new()
    optics.shader = OPTICS
    glass.material = optics
    add_child(glass)
    var frame := TextureRect.new()
    frame.texture = FRAME
    frame.texture_filter = TEXTURE_FILTER_LINEAR
    frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    frame.mouse_filter = MOUSE_FILTER_IGNORE
    add_child(frame)
    frame.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    focus_marks.name="OpticalFocusMarks"
    add_child(focus_marks)
    var fit := func():
        focus_marks.position = size * CENTER
        focus_marks.radius = minf(size.x*OPENING.x,size.y*OPENING.y)*.5
        glass.size = size * OPENING
        glass.position = size * CENTER - glass.size * 0.5
    resized.connect(fit)
    fit.call()
