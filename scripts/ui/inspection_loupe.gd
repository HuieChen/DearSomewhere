extends Control
## A live view through the measured opening in the generated frame.
const FRAME = preload("res://assets/ui/inspection/loupe.png")
const OPTICS = preload("res://scripts/ui/inspection_loupe.gdshader")
const DESK_SIZE := Vector2(284, 284)
const ROOM_SIZE := Vector2(248, 248)
const CENTER = Vector2(499.5, 505.5) / 1254.0
# Extend the optical surface a few pixels under the brass rim.
const OPENING = Vector2(763, 781) / 1254.0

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
    var fit := func():
        glass.size = size * OPENING
        glass.position = size * CENTER - glass.size * 0.5
    resized.connect(fit)
    fit.call()
