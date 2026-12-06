extends RefCounted
## Samples the original painting in place where the foreground passes over a resident.
static func foreground(parent: CanvasItem, texture: Texture2D, artwork: Rect2, contour: PackedVector2Array) -> Polygon2D:
    var layer := Polygon2D.new()
    layer.polygon = contour
    var uv := PackedVector2Array()
    for point: Vector2 in contour:
        uv.append((point-artwork.position)/artwork.size*texture.get_size())
    layer.uv = uv
    layer.texture = texture
    layer.antialiased = true
    layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    parent.add_child(layer)
    return layer
