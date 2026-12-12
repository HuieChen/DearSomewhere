extends RefCounted

## The sound device has its own clock. A test rendered at a fixed timestep can
## finish several game frames before the mixer retires the last metal contact.
static func retire(kitchen: Node, tree: SceneTree) -> bool:
	var audio = kitchen.world.audio
	audio.muted = true
	audio.shutdown()
	var start := Time.get_ticks_msec()
	# Allow queued contacts that stopped just before shutdown to leave the native mixer too.
	while Time.get_ticks_msec() - start < 100 or audio.has_pending_playbacks():
		if Time.get_ticks_msec() - start > 1500: return false
		OS.delay_msec(2)
		await tree.process_frame
	kitchen.queue_free()
	await tree.process_frame
	await tree.process_frame
	return true
