extends SceneTree
## Restore the recovered prototype's physics contract without changing town physics.
func _initialize():
	_run_fixture.call_deferred()

func _run_fixture():
	# Let the host project's startup window override settle before the recovered
	# fixture sets its own size and samples rendered pixels.
	for frame in 3:await process_frame
	Engine.physics_ticks_per_second=120
	Engine.max_physics_steps_per_frame=16
	ProjectSettings.set_setting("physics/2d/solver/solver_iterations",16)
	root.content_scale_size=Vector2i(1600,946)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	var target:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fixture="):target=arg.trim_prefix("--fixture=")
	if target.is_empty():quit(2);return
	set_script(load(target))
	_initialize()
