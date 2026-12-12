extends SceneTree

const Paper = preload("res://scripts/rebuild/final_paper_map.gd")
const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)

func run() -> void:
	var first := Node.new()
	root.add_child(first)
	check(Paper._town_texture == null, "fresh launch")
	Paper.prepare_map(first)
	check(Bitmap.queued(Paper.MAP_PATH), "real map decoding in progress")
	first.free()
	await process_frame
	await process_frame
	check(Paper._town_texture == null, "the departed scene cannot publish a texture")
	var next := Node.new()
	root.add_child(next)
	await Paper.prepare_map(next)
	var loaded := Paper.map_texture()
	check(loaded != null and loaded.get_size() == Paper.SOURCE_REGION.size, "next scene obtains the original map")
	check(not Bitmap.queued(Paper.MAP_PATH), "decode job consumed")
	await Paper.prepare_map(next)
	check(Paper.map_texture() == loaded, "further visits reuse the same texture")
	next.queue_free()
	await process_frame
	print("MAP_WARMUP_RETURN ", checks, " checks ", failures)
	quit(0 if failures.is_empty() else 1)
