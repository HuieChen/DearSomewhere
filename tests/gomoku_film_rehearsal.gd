extends "res://tests/five_day_playthrough.gd"
const Film = preload("res://tests/film_routes/gomoku.gd")
var day := 1
var frames := {}
var watching := false

func run() -> void:
	var save_arg := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--film-day="): day = int(arg.trim_prefix("--film-day="))
		if arg.begins_with("--final-save="): save_arg = arg.trim_prefix("--final-save=")
	if day < 1 or day > 5 or not save_arg.begins_with("user://qa/"):
		quit(2)
		return
	var lang := "zh" if day % 2 else "en"
	root.unfocusable = true
	root.size = Vector2i(1280,720)
	root.content_scale_size = Vector2i(1600,900)
	root.title = "Dear Somewhere · Gomoku rehearsal"
	DirAccess.make_dir_recursive_absolute(evidence)
	host = Host.new()
	host.allow_display_changes = false
	root.add_child(host)
	await settle(.45)
	host.core.save_path = save_arg
	host.campaign.journey.path = "user://qa/gomoku-campaign.json"
	host.preferences.path = "user://qa/gomoku-preferences.json"
	host.preferences.set_value("language",lang)
	host.core.new_game()
	host.campaign.journey.new_journey()
	# Rehearsal checkpoint outside the film fragment. Once on the street
	# the route uses only the same input interface as the five-day recording.
	host.campaign.journey.state.day = day
	host.campaign.journey.state.intro_seen = true
	var minute: int = [600,720,600,720,720][day-1]
	host.campaign.journey.state.minute = minute
	host.core.state.minute = minute
	host.core.state.location = "post_office"
	host._world("post_office")
	await settle(.7)
	watching = true
	watch.call_deferred()
	var ok: bool = await Film.play(self)
	watching = false
	if ok:
		await shot("returned")
	print("GOMOKU_REHEARSAL day=",day," language=",lang," passed=",ok," street=",host.core.state.location," saved=",host.campaign.journey.state.chess_corner)
	quit(0 if ok else 1)

func watch() -> void:
	while watching:
		var label := ""
		var dialog = host.modal
		if is_instance_valid(dialog) and dialog.name == "ChessInvitation":
			label = "invitation"
		var board = node("PlayingBoard")
		if is_instance_valid(board) and board.model.moves.size() >= 2:
			label = "reply" if board.model.result.is_empty() else "result"
		if label != "" and not frames.has(label) and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(evidence+label+".png")
			frames[label] = true
		await settle(.1)
