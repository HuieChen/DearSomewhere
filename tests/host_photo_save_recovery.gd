extends SceneTree
const Host = preload("res://scripts/rebuild/final_playable.gd")
var game: Control
var camera: Control
var checks := 0
var failures: Array[String] = []
var output := ""
var saved: Array[String] = []
var calls := 0
var phase := "capturing"
var english := false

func _initialize():
	var isolated := false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--final-save=user://qa/"): isolated = true
		if arg.begins_with("--qa-out="): output = arg.trim_prefix("--qa-out=")
		if arg == "--english": english = true
	if not isolated or output.is_empty(): quit(2); return
	run.call_deferred()

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures.append(label)
		printerr(label)

func run():
	root.unfocusable = true
	auto_accept_quit = false
	game = Host.new()
	game.allow_display_changes = false
	root.add_child(game)
	game.size = Vector2(1600, 900)
	game.preferences.values.language = "en" if english else "zh"
	game.core.state.location = "community_center"
	game._world()
	await process_frame
	game._camera()
	await process_frame
	camera = game.modal
	var directory := output.path_join("blocked_destination")
	FileAccess.open(directory, FileAccess.WRITE).store_string("blocked camera directory")
	camera.save_directory = directory
	camera.capture_provider = func():
		calls += 1
		await process_frame
		var pixels := Image.create(64, 36, false, Image.FORMAT_RGB8)
		pixels.fill(Color("73a7b1"))
		return pixels
	camera.photo_saved.connect(func(path: String): saved.append(path))
	root.tree_exiting.connect(final_receipt)
	camera.shutter.pressed.emit()
	game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await camera.wait_for_pending_save()
	await process_frame
	check(not game._window_close_pending, "failed exposure keeps the game window open")
	check(is_instance_valid(game.get_node_or_null("SaveFailureNotice")), "window explains why unsaved exposure remains open")
	check(saved.is_empty() and calls == 1, "failed window close does not replace or publish the exposure")
	check(is_instance_valid(camera) and camera.is_visible_in_tree(), "camera remains available for recovery")
	check(DirAccess.rename_absolute(directory, directory + ".blocker") == OK, "destination becomes writable")
	await camera.take_photo()
	check(saved.size() == 1 and calls == 1, "same exposure saves once after failure")
	check(camera.checkpoint_for_quit(), "camera checkpoint recovers")
	phase = "saved"
	game.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await create_timer(8).timeout
	check(false, "orderly shutdown completes after recovery")
	quit(1)

func final_receipt():
	check(phase == "saved", "application never exits while the photograph is unsaved")
	check(saved.size() == 1 and FileAccess.file_exists(saved[0]), "recovered photograph exists at orderly exit")
	check(game._window_close_pending, "host uses orderly shutdown after successful recovery")
	FileAccess.open(output.path_join("receipt.json"), FileAccess.WRITE).store_string(JSON.stringify({"checks": checks, "failures": failures, "locale": "en" if english else "zh"}, "  "))
	print("HOST_PHOTO_SAVE_RECOVERY ", checks, " checks / ", failures.size(), " failures")
	if not failures.is_empty(): quit(1)
