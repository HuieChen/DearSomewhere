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

    var proximity := 0.0
    var bearing := Vector2.RIGHT
    var impression := 0.0

    func stroke_arc(r:float,start:float,end:float,ink:Color,width:float)->void:
        draw_arc(Vector2.ZERO,r,start,end,40,Color("fff3d9"),width+3.0,true)
        draw_arc(Vector2.ZERO,r,start,end,40,ink,width,true)

    func _draw() -> void:
        if impression > 0.0:
            # Keep the printed clue in the centre clear.
            var margin:=Vector2(radius*.58,radius*.48)
            var tick:=PackedVector2Array([margin+Vector2(-8,0),margin+Vector2(-2,6),margin+Vector2(10,-9)])
            draw_polyline(tick,Color("fff3d9"),7.0,true)
            draw_polyline(tick,Color("365b49"),3.5,true)
        elif progress >= 0.0:
            var r:=radius*.84
            draw_arc(Vector2.ZERO,r,-PI*.5,PI*1.5,64,Color("634a3c"),3.0,true)
            stroke_arc(r,-PI*.5,-PI*.5+TAU*maxf(progress,.04),Color("356b60"),4.0)
        elif proximity > 0.0:
            var half_width:=lerpf(.18,.68,proximity)
            var at:=bearing.angle()
            stroke_arc(radius*.87,at-half_width,at+half_width,Color("87532e"),lerpf(2.0,4.0,proximity))

var focus_marks := FocusMarks.new()

func set_reading_progress(value: float) -> void:
    if is_equal_approx(focus_marks.progress,value):return
    focus_marks.progress = value
    focus_marks.queue_redraw()

func set_search_feedback(direction:Vector2,closeness:float)->void:
    if is_equal_approx(focus_marks.proximity,closeness) and focus_marks.bearing.is_equal_approx(direction):return
    focus_marks.proximity=closeness
    focus_marks.bearing=direction
    focus_marks.queue_redraw()

func confirm_reading()->void:
    focus_marks.impression=.62
    focus_marks.queue_redraw()
    set_process(true)

func _process(delta:float)->void:
    focus_marks.impression=maxf(0.0,focus_marks.impression-delta)
    if focus_marks.impression<=0.0:
        focus_marks.queue_redraw()
        set_process(false)

func _ready() -> void:
    set_process(false)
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
