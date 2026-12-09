extends RefCounted
## A relief mask from modules/restaurant/assets/paper/ivory_fibers.png.
## Apply to stock before ink, in the sheet's own coordinates through a fold.
const MASK = preload("res://assets/ui/paper_fibre.png")
const SURFACE = preload("res://scripts/ui/paper_fibre.gdshader")
static var plain: ShaderMaterial

static func finish(shader: Shader) -> ShaderMaterial:
    var result := ShaderMaterial.new()
    result.shader = shader
    result.set_shader_parameter("fibre_mask", MASK)
    return result

static func on_stock(stock: CanvasItem) -> void:
    if plain == null:
        plain = finish(SURFACE)
    stock.material = plain

static func polygon(canvas: CanvasItem, points: PackedVector2Array, uv: PackedVector2Array, strength := 1.0) -> void:
    canvas.draw_polygon(points, PackedColorArray([Color(1, 1, 1, strength)]), uv, MASK)

static func rect(canvas: CanvasItem, bounds: Rect2, region := Rect2(0, 0, 1, 1)) -> void:
    if bounds.has_area():
        var pixels := MASK.get_size()
        canvas.draw_texture_rect_region(MASK, bounds, Rect2(region.position * pixels, region.size * pixels))
