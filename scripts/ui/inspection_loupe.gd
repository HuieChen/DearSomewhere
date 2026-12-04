extends Control
## A live view through the measured opening in the generated frame.
const FRAME = preload("res://assets/ui/inspection/loupe.png")
const OPTICS = preload("res://scripts/ui/inspection_loupe.gdshader")
const CENTER = Vector2(522, 513) / 1254.0
const OPENING = Vector2(750, 760) / 1254.0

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
