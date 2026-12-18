extends RefCounted
## Authored lossless rasters are shipped as source files so the layer alpha survives export.
static var textures: Dictionary = {}
# Workers read pixels for the first room and its dialogue, while
# the main thread retains ownership of ImageTextures, controls and hit masks.
# Raw PNG/WebP bypass the importer. Bleed colour into invisible texels before
# creating reduced levels, so a tilted or small cutout samples its paint at the edge.
static func prepare_mipmaps(pixels: Image) -> void:
	if pixels == null or pixels.is_empty() or pixels.has_mipmaps(): return
	if pixels.detect_alpha() != Image.ALPHA_NONE:
		pixels.fix_alpha_edges()
	pixels.generate_mipmaps()

class PreparedImage:
	var pixels: Image
	var detail: Image
	var task: int
	func decode(path: String, prepare: Callable, region: Rect2i, transform: Callable) -> void:
		if pixels == null: pixels = preload("res://scripts/rebuild/raw_art.gd").read(path)
		if pixels != null and region.has_area():
			pixels = pixels.get_region(region)
		# Finish any local retouching before building the mip chain. All
		# returned pixels remain job-local until the main thread joins it.
		if pixels != null and transform.is_valid(): detail = transform.call(pixels)
		if prepare.is_valid(): prepare.call(pixels)

static var _pending: Dictionary = {}

# A caller with an imported texture may pass a private CPU copy. Ownership
# transfers to the worker, which only ever touches the Image.
static func prepare_image(path: String, mipmaps := true, region := Rect2i(), transform := Callable(), source: Image = null) -> void:
	var key := "%s|%s" % [path,region] if region.has_area() else path
	if _pending.has(key): return
	var job := PreparedImage.new()
	job.pixels = source
	_pending[key] = job
	job.task = WorkerThreadPool.add_task(job.decode.bind(path, prepare_mipmaps if mipmaps else Callable(), region, transform))

static func queued(key: String) -> bool:
	return _pending.has(key)

static func ready_to_upload(path: String) -> bool:
	if not _pending.has(path): return false
	var job: PreparedImage = _pending[path]
	return WorkerThreadPool.is_task_completed(job.task)

static func preparing(path: String, region := Rect2i()) -> bool:
	# A synchronous consumer can already have taken the result. In that
	# case the preloader must use the cache, not wait on a removed task.
	var key := "%s|%s" % [path,region] if region.has_area() else path
	return queued(key) and not ready_to_upload(key)

static func take_image(path: String, mipmaps := true, region := Rect2i()) -> Image:
	return take_prepared(path, mipmaps, region).pixels

static func take_prepared(path: String, mipmaps := true, region := Rect2i(), transform := Callable()) -> PreparedImage:
	var key := "%s|%s" % [path,region] if region.has_area() else path
	if _pending.has(key):
		var job: PreparedImage = _pending[key]
		WorkerThreadPool.wait_for_task_completion(job.task)
		_pending.erase(key)
		return job
	var fallback := PreparedImage.new()
	fallback.decode(path, prepare_mipmaps if mipmaps else Callable(), region, transform)
	return fallback

static func finish_pending() -> void:
	for job: PreparedImage in _pending.values():
		WorkerThreadPool.wait_for_task_completion(job.task)
	_pending.clear()

static func texture(path: String, retain: bool = true) -> Texture2D:
	if not retain or not textures.has(path):
		var pixels := preload("res://scripts/rebuild/raw_art.gd").read(path)
		if pixels == null or pixels.is_empty():
			push_error("Could not open artwork: " + path)
			return null
		prepare_mipmaps(pixels)
		var result:=ImageTexture.create_from_image(pixels)
		if not retain:return result
		textures[path] = result
	return textures[path]

