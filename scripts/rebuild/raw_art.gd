extends RefCounted
## Prefer the authored pixels. Postal layers and walking poses rely on their
## original alpha, before Godot processes edges and generates import mipmaps.
static func read(path:String,source:=PackedByteArray())->Image:
	if not source.is_empty() or FileAccess.file_exists(path):
		var bytes:=source if not source.is_empty() else FileAccess.get_file_as_bytes(path)
		if bytes.is_empty():return null
		var image:=Image.new()
		var status:=ERR_FILE_UNRECOGNIZED
		match path.get_extension().to_lower():
			"png":status=image.load_png_from_buffer(bytes)
			"jpg","jpeg":status=image.load_jpg_from_buffer(bytes)
			"webp":status=image.load_webp_from_buffer(bytes)
			_:return Image.load_from_file(path)
		if status==OK:return image
		return null
	# A stock export may only contain the imported texture. Obtain a private
	# copy because callers may crop it, clear pixels or build their own mip chain.
	if not ResourceLoader.exists(path,"Texture2D"):return null
	var texture:=ResourceLoader.load(path,"Texture2D",ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	if texture==null:return null
	var pixels:=texture.get_image()
	if pixels==null or pixels.is_empty():return null
	if pixels.is_compressed() and pixels.decompress()!=OK:return null
	if pixels.has_mipmaps():pixels.clear_mipmaps()
	return pixels
