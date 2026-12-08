extends RefCounted
## Standalone fixtures have no campaign host to retire native audio voices.
## Finish all assertions first, then use the production audio shutdown API.
static func close(game: Node, tree: SceneTree) -> void:
	game.process_mode=Node.PROCESS_MODE_DISABLED
	game.world.audio.shutdown()
	var deadline:=Time.get_ticks_msec()+1000
	while game.world.audio.has_pending_playbacks() and Time.get_ticks_msec()<deadline:
		await tree.process_frame
	game.queue_free()
	await tree.process_frame
	await tree.process_frame
