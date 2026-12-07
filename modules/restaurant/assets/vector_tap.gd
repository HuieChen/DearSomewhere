extends RefCounted
## Smooth vector contours traced from the tiny supplied tap, not a new bitmap.
## Keep the artist's silhouette, colour bands and separate rotating knobs.
static var pieces: Dictionary = {}

static func paint(target: Node2D, texture: Texture2D, region: Rect2i) -> void:
	var key := str(region)
	if not pieces.has(key): pieces[key] = _trace(texture.get_image(), region)
	for piece: Dictionary in pieces[key]:
		target.draw_colored_polygon(piece.outline, piece.color)
		var closed: PackedVector2Array = piece.outline.duplicate()
		closed.append(closed[0])
		target.draw_polyline(closed, piece.color, 0.6, true)

static func _trace(source: Image, region: Rect2i) -> Array:
	if source.is_compressed(): source.decompress()
	var groups := {
		0:{"mask":Image.create(region.size.x,region.size.y,false,Image.FORMAT_RGBA8),"colour":Color(0,0,0,0),"count":0},
		1:{"mask":Image.create(region.size.x,region.size.y,false,Image.FORMAT_RGBA8),"colour":Color(0,0,0,0),"count":0},
	}
	for y in region.size.y:
		for x in region.size.x:
			var colour := source.get_pixelv(region.position + Vector2i(x,y))
			if colour.a < 0.45: continue
			for band in (2 if colour.get_luminance() > 0.69 else 1):
				groups[band].mask.set_pixel(x,y,Color.WHITE)
				groups[band].colour += colour
				groups[band].count += 1
	var result: Array = []
	var bands: Array = groups.keys()
	bands.sort()
	for band in bands:
		var item: Dictionary = groups[band]
		if int(item.count) == 0: continue
		var bitmap := BitMap.new()
		bitmap.create_from_image_alpha(item.mask)
		var colour: Color = item.colour / float(item.count)
		colour.a = 1.0
		for polygon: PackedVector2Array in bitmap.opaque_to_polygons(Rect2i(Vector2i.ZERO,region.size),1.4):
			if polygon.size() < 3: continue
			var area := 0.0
			for i in polygon.size(): area += polygon[i].cross(polygon[(i+1)%polygon.size()])
			if absf(area) < 2.0: continue
			# Two corner-cutting passes remove export stair-steps at close range.
			for pass_index in 2:
				var smooth := PackedVector2Array()
				for i in polygon.size():
					var a := polygon[i]
					var b := polygon[(i+1)%polygon.size()]
					smooth.append(a.lerp(b,0.20))
					smooth.append(a.lerp(b,0.80))
				polygon = smooth
			for i in polygon.size(): polygon[i] += Vector2(region.position)
			result.append({"outline":polygon,"color":colour})
	return result
