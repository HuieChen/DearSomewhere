extends RefCounted
## Display-sized copies only. Original files and imported resources stay unchanged.
const MAX_CACHED_TEXTURES: int = 48
static var textures: Dictionary = {}
static var recent: Array[String] = []

static func get_texture(path: String, max_edge: int = 1024) -> Texture2D:
	var key := path + "|" + str(max_edge)
	if textures.has(key):
		recent.erase(key)
		recent.append(key)
		return textures[key]
	# Do not put the full scan into ResourceLoader's shared cache. Other callers
	# may hold an original for another purpose; this display copy never alters it.
	var image:=Image.new()
	var packed_path := path if path.ends_with(".svg") else path.get_basename()+".webp"
	if FileAccess.file_exists(packed_path):
		var bytes := FileAccess.get_file_as_bytes(packed_path)
		if bytes.is_empty():return null
		var error := image.load_svg_from_string(bytes.get_string_from_utf8()) if packed_path.ends_with(".svg") else image.load_webp_from_buffer(bytes)
		if error != OK:return null
	elif ResourceLoader.exists(packed_path, "Texture2D"):
		# Stock exports can keep just the imported texture. Decode a private
		# copy, like the raw path, so the scan can be resized for this drawer.
		var imported := ResourceLoader.load(packed_path, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
		if imported == null:return null
		image = imported.get_image()
	else:
		return null
	var texture := from_image(image, max_edge)
	if texture == null:
		return null
	textures[key] = texture
	recent.append(key)
	while recent.size() > MAX_CACHED_TEXTURES:
		textures.erase(recent.pop_front())
	# Removing a cache reference cannot invalidate textures still held by cards.
	return texture

static func from_image(image: Image, max_edge: int = 1024) -> Texture2D:
	var pixels:=prepare_image(image,max_edge)
	return ImageTexture.create_from_image(pixels) if pixels else null

static func prepare_image(image: Image, max_edge: int = 1024) -> Image:
	if image == null or image.is_empty():
		return null
	if image.is_compressed() and image.decompress() != OK:
		return null
	if image.detect_alpha() != Image.ALPHA_NONE:
		image.fix_alpha_edges()
	var edge := maxi(image.get_width(), image.get_height())
	if max_edge > 0 and edge > max_edge:
		var ratio := float(max_edge) / edge
		image.resize(maxi(1, roundi(image.get_width() * ratio)), maxi(1, roundi(image.get_height() * ratio)), Image.INTERPOLATE_LANCZOS)
	if not image.has_mipmaps(): image.generate_mipmaps()
	return image
