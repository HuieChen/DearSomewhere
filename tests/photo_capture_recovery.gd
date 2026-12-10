extends SceneTree
const Camera = preload("res://scripts/ui/field_camera.gd")
var checks := 0
var failures: Array[String] = []
var output := "user://qa/photo_capture_recovery/"

class ChangingLab extends RefCounted:
	var owner: Control
	var exposure := 0.2
	func metadata() -> Dictionary:
		return {"exposure": exposure}
	func render(image: Image) -> Image:
		var result := image.duplicate()
		result.set_pixel(0, 0, Color(exposure, 0, 0))
		await owner.get_tree().process_frame
		exposure = 0.8
		return result

func _initialize():
	run.call_deferred()

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures.append(label)
		printerr(label)

func image(color: Color) -> Image:
	var pixels := Image.create(64, 36, false, Image.FORMAT_RGB8)
	pixels.fill(color)
	return pixels

func key(code: Key):
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame

func make_camera(locale: String, directory: String):
	var camera = Camera.new()
	camera.locale = locale
	camera.save_directory = directory
	root.add_child(camera)
	camera.size = Vector2(1600, 900)
	camera.lab = null
	return camera

func run():
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="): output = arg.trim_prefix("--qa-out=").path_join("media") + "/"
	DirAccess.make_dir_recursive_absolute(output)
	root.size = Vector2i(1280, 720)
	root.content_scale_size = Vector2i(1600, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	for locale: String in ["zh", "en"]:
		var directory := output.path_join(locale + "_blocked")
		FileAccess.open(directory, FileAccess.WRITE).store_string("blocked save directory")
		var state := {"calls": 0, "saved": 0, "closed": 0, "shutters": 0}
		var camera = make_camera(locale, directory)
		camera.location_caption = "First location"
		camera.capture_provider = func():
			state.calls += 1
			await process_frame
			return image(Color.RED if state.calls == 1 else Color.BLUE)
		camera.photo_saved.connect(func(_path): state.saved += 1)
		camera.closed.connect(func(): state.closed += 1)
		camera.cue.connect(func(kind):
			if kind == "camera": state.shutters += 1)
		await camera.take_photo()
		check(state.saved == 0, locale + " failed write publishes no photo")
		check(not camera.checkpoint_for_quit(), locale + " unsaved exposure blocks application quit")
		await camera.take_photo()
		check(state.calls == 1 and state.saved == 0, locale + " repeated failure retains one exposure")
		await create_timer(3.4).timeout
		check(not camera.status_label.text.is_empty(), locale + " save failure remains visible")
		camera.location_caption = "Later location"
		camera._toggle_format()
		check(DirAccess.rename_absolute(directory, directory + ".blocker") == OK, locale + " restore writable destination")
		await key(KEY_C)
		await camera.wait_for_pending_save()
		check(state.calls == 1, locale + " retry preserves the original exposure")
		check(state.shutters == 1, locale + " retry does not play a second shutter")
		check(state.saved == 1 and camera.gallery_paths.size() == 1, locale + " retry publishes exactly one print")
		if state.saved == 1:
			var saved := Image.load_from_file(camera.last_photo_path)
			check(saved != null and saved.get_size() == Vector2i(64, 36), locale + " retry preserves captured format")
			check(saved != null and saved.get_pixel(0, 0).r > 0.95, locale + " retry preserves captured pixels")
			var data: Dictionary = Camera.photo_metadata(camera.last_photo_path)
			check(data.get("location") == "First location", locale + " retry preserves captured location")
			var original := Image.load_from_file(data.get("original", ""))
			check(original != null and original.get_pixel(0, 0).r > 0.95, locale + " original backup matches exposure")
			check(camera._print_clip.visible, locale + " successful retry keeps original photo ejection")
			check(camera.checkpoint_for_quit(), locale + " saved exposure permits quit")
			check(DirAccess.get_files_at(directory).size() == 2, locale + " album contains only finished PNG and metadata")
		camera._request_close()
		check(state.closed == 1, locale + " successful retry permits closing")
		camera.queue_free()
		await process_frame
		var queued_directory := output.path_join(locale + "_queued")
		FileAccess.open(queued_directory, FileAccess.WRITE).store_string("blocked save directory")
		var queued = make_camera(locale, queued_directory)
		var closes := {"count": 0}
		queued.closed.connect(func(): closes.count += 1)
		queued.capture_provider = func():
			await process_frame
			return image(Color.GREEN)
		queued.take_photo()
		queued._request_close()
		await queued.wait_for_pending_save()
		check(closes.count == 0, locale + " close during failed capture does not discard exposure")
		check(not queued.checkpoint_for_quit(), locale + " queued close still protects failed exposure")
		check(DirAccess.rename_absolute(queued_directory, queued_directory + ".blocker") == OK, locale + " restore queued capture destination")
		queued._request_close()
		await queued.wait_for_pending_save()
		check(closes.count == 1 and queued.gallery_paths.size() == 1, locale + " close retries save before leaving")
		queued.queue_free()
		await process_frame
		var filtered = make_camera(locale, output.path_join(locale + "_recipe"))
		var lab := ChangingLab.new()
		lab.owner = filtered
		filtered.lab = lab
		filtered.capture_provider = func(): return image(Color.WHITE)
		await filtered.take_photo()
		var recipe: Dictionary = Camera.photo_metadata(filtered.last_photo_path).get("camera", {})
		check(is_equal_approx(float(recipe.get("exposure", -1)), 0.2), locale + " recipe matches settings used by rendered print")
		filtered.lab = null
		filtered.queue_free()
		await process_frame
		var instant = make_camera(locale, output.path_join(locale + "_instant"))
		instant._toggle_format()
		instant.capture_provider = func(): return image(Color.BLUE)
		await instant.take_photo()
		var print_pixels := Image.load_from_file(instant.last_photo_path)
		var backup_pixels := Image.load_from_file(str(Camera.photo_metadata(instant.last_photo_path).get("original", "")))
		check(print_pixels != null and print_pixels.get_size() == Vector2i(34, 34), locale + " instant format crops the centered square")
		check(backup_pixels != null and backup_pixels.get_size() == Vector2i(64, 36), locale + " instant backup keeps full landscape exposure")
		check(instant._print_paper.size.x < instant._print_paper.size.y, locale + " instant format uses upright ejection paper")
		instant.queue_free()
		await process_frame
	FileAccess.open(output.path_join("receipt.json"), FileAccess.WRITE).store_string(JSON.stringify({"checks": checks, "failures": failures}, "  "))
	print("PHOTO_CAPTURE_RECOVERY ", checks, " checks / ", failures.size(), " failures")
	quit(0 if failures.is_empty() else 1)
