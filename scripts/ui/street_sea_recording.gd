extends RefCounted

## All four streets share these original MP3 bytes. Each street owns its player
## and its own playback position, volume and spatial effects.
const PATH := "res://assets/audio/foley/gentle_ocean_cc0.mp3"
static var _stream: AudioStreamMP3
static var _job := -1

# The cover already uses this recording. Reuse only its read-only
# looping resource, never the player, its offset, bus or gain.
static func share_loop(sample: AudioStreamMP3) -> void:
	if _job < 0 and _stream == null and sample != null and sample.loop:
		_stream = sample

static func queue_load() -> void:
	if _job < 0 and _stream == null:
		_job = WorkerThreadPool.add_task(_read)

static func _read() -> void:
	var sample := AudioStreamMP3.load_from_file(PATH)
	if sample != null:
		sample.loop = true
	_stream = sample

static func finish() -> void:
	if _job >= 0:
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1

static func wait_ready(tree: SceneTree) -> void:
	while _job >= 0 and not WorkerThreadPool.is_task_completed(_job):
		await tree.process_frame
	finish()

static func recording() -> AudioStreamMP3:
	finish()
	if _stream == null:
		_read()
	return _stream
