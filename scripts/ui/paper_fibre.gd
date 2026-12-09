extends RefCounted
## A relief mask from modules/restaurant/assets/paper/ivory_fibers.png.
## Draw on generated paper stock before ink. Imported artwork keeps its own finish.
const MASK = preload("res://assets/ui/paper_fibre.png")
static func polygon(canvas: CanvasItem, points: PackedVector2Array, uv: PackedVector2Array, strength := 1.0) -> void:
    canvas.draw_polygon(points, PackedColorArray([Color(1, 1, 1, strength)]), uv, MASK)

static func rect(canvas: CanvasItem, bounds: Rect2, region := Rect2(0, 0, 1, 1)) -> void:
    if bounds.has_area():
        var pixels := MASK.get_size()
        canvas.draw_texture_rect_region(MASK, bounds, Rect2(region.position * pixels, region.size * pixels))
