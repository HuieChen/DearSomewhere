extends RefCounted

const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")
static var previews:Dictionary={}

static func texture(piece:Dictionary)->Texture2D:
	var path:=str(piece.get("asset_path",""))
	if path.is_empty():return null
	# Old cuts keep the original asset path. Use the same cleaned edge as the
	# music card both in the folio and on the letter, including restored drafts.
	if path=="res://assets/authoring/music_card_20261208/raccoon.webp":
		return preload("res://scripts/campaign/music_card_ink.gd").raccoon()
	if not piece.has("asset_crop"):return load(path) as Texture2D
	var key:=path+str(piece.asset_crop)+str(piece.get("asset_matte",""))
	if previews.has(key):return previews[key]
	var source:Image
	# The museum plates ship as JPEGs. An editor .import sidecar can remain
	# when its generated texture is absent, so use the actual plate if present.
	if path.get_extension().to_lower() in ["jpg","jpeg"] and FileAccess.file_exists(path):
		source=Image.new()
		if source.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:return null
	elif ResourceLoader.exists(path,"Texture2D"):
		var imported:=load(path) as Texture2D
		if imported:source=imported.get_image()
	elif FileAccess.file_exists(path):
		source=Image.new()
		var bytes:=FileAccess.get_file_as_bytes(path)
		match path.get_extension().to_lower():
			"jpg","jpeg":source.load_jpg_from_buffer(bytes)
			"webp":source.load_webp_from_buffer(bytes)
			"png":source.load_png_from_buffer(bytes)
	if source==null or source.is_empty():return null
	if source.is_compressed() and source.decompress()!=OK:return null
	var crop:Array=piece.asset_crop
	var dimensions:=Vector2(source.get_size())
	var bounds:=Rect2(Vector2(crop[0],crop[1])*dimensions,Vector2(crop[2],crop[3])*dimensions)
	var pixels:=source.get_region(Rect2i(bounds))
	var factor:=minf(1.0,512.0/maxi(pixels.get_width(),pixels.get_height()))
	if factor<1.0:pixels.resize(maxi(1,roundi(pixels.get_width()*factor)),maxi(1,roundi(pixels.get_height()*factor)),Image.INTERPOLATE_LANCZOS)
	var matte:=str(piece.get("asset_matte",""))
	if not matte.is_empty():
		pixels.convert(Image.FORMAT_RGBA8)
		for y in pixels.get_height():
			for x in pixels.get_width():
				var thread:=pixels.get_pixel(x,y)
				thread.a=smoothstep(.48,.68,thread.get_luminance()) if matte=="gray" else smoothstep(.04,.16,thread.get_luminance())
				pixels.set_pixel(x,y,thread)
	Bitmap.prepare_mipmaps(pixels)
	var result:=ImageTexture.create_from_image(pixels)
	previews[key]=result
	return result

static func fit(art:Texture2D,box:Rect2)->Rect2:
	var natural:=art.get_size()
	var fitted:=natural*minf(box.size.x/natural.x,box.size.y/natural.y)
	return Rect2(box.get_center()-fitted*.5,fitted)
