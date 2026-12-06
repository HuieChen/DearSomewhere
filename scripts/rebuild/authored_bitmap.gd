extends RefCounted
## Authored lossless rasters are shipped as source files so the layer alpha survives export.
static var textures: Dictionary = {}

static func texture(path: String, retain: bool = true) -> Texture2D:
	if not retain or not textures.has(path):
		var pixels := Image.load_from_file(path)
		if pixels == null or pixels.is_empty():
			push_error("Could not open artwork: " + path)
			return null
		pixels.generate_mipmaps()
		var result:=ImageTexture.create_from_image(pixels)
		if not retain:return result
		textures[path] = result
	return textures[path]

