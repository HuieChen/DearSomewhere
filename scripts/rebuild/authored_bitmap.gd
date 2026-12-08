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
	var task: int
	func decode(path: String, prepare: Callable) -> void:
		pixels = Image.load_from_file(path)
		if prepare.is_valid(): prepare.call(pixels)

static var _pending: Dictionary = {}

static func prepare_image(path: String, mipmaps := true) -> void:
	if _pending.has(path): return
	var job := PreparedImage.new()
	_pending[path] = job
	job.task = WorkerThreadPool.add_task(job.decode.bind(path, prepare_mipmaps if mipmaps else Callable()))

static func ready_to_upload(path: String) -> bool:
	if not _pending.has(path): return false
	var job: PreparedImage = _pending[path]
	return WorkerThreadPool.is_task_completed(job.task)

static func take_image(path: String, mipmaps := true) -> Image:
	if _pending.has(path):
		var job: PreparedImage = _pending[path]
		WorkerThreadPool.wait_for_task_completion(job.task)
		_pending.erase(path)
		return job.pixels
	var pixels := Image.load_from_file(path)
	if mipmaps: prepare_mipmaps(pixels)
	return pixels

static func finish_pending() -> void:
	for job: PreparedImage in _pending.values():
		WorkerThreadPool.wait_for_task_completion(job.task)
	_pending.clear()

static func texture(path: String, retain: bool = true) -> Texture2D:
	if not retain or not textures.has(path):
		var pixels := Image.load_from_file(path)
		if pixels == null or pixels.is_empty():
			push_error("Could not open artwork: " + path)
			return null
		prepare_mipmaps(pixels)
		var result:=ImageTexture.create_from_image(pixels)
		if not retain:return result
		textures[path] = result
	return textures[path]

