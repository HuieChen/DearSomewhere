extends Node
## Reduce rendering work when another application owns focus. Keep simulation,
## audio and save handling running, and retain the player's foreground limit.
const BACKGROUND_FPS := 20
const MINIMIZED_FPS := 10

var _enabled := false
var _limited := false
var _app_active := true
var _foreground_limit := 0
var _background_limit := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	_enabled = not Engine.is_editor_hint() and DisplayServer.get_name() != "headless"
	# Unfocusable QA views and fixed-rate movie capture must keep their own clock.
	_enabled = _enabled and not get_window().unfocusable
	var args := OS.get_cmdline_args()
	if args.has("--write-movie") or args.has("--fixed-fps"):
		_enabled = false
	if _enabled:
		_sync_initial_focus.call_deferred()

func _sync_initial_focus() -> void:
	if is_inside_tree() and _enabled:
		_app_active = get_window().has_focus()
		if not _app_active or get_window().mode == Window.MODE_MINIMIZED:
			_limit_background()

func _notification(what:int) -> void:
	if not _enabled:
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_app_active = false
		_limit_background()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_app_active = true
		_restore_foreground()
		# Windows can reactivate the app *during* minimization, before
		# Window.mode has settled. Recheck once after the native event.
		_check_minimized.call_deferred()

func _check_minimized() -> void:
	if is_inside_tree() and get_window().mode == Window.MODE_MINIMIZED:
		_limit_background()

func _limit_background() -> void:
	if _limited:
		return
	_foreground_limit = Engine.max_fps
	_background_limit = _foreground_limit
	_limited = true
	_update_limit(get_window().mode == Window.MODE_MINIMIZED)
	set_process(true)

func _process(_delta:float) -> void:
	# The window can be minimized after losing focus, or restored behind
	# another app. No per-frame polling in the foreground.
	var minimized := get_window().mode == Window.MODE_MINIMIZED
	if not minimized and (_app_active or get_window().has_focus()):
		_app_active = true
		_restore_foreground()
	else:
		_update_limit(minimized)

func _update_limit(minimized:bool) -> void:
	if not _limited or Engine.max_fps != _background_limit:
		# Another system deliberately took over while we were in background.
		_limited = false
		set_process(false)
		return
	var target := BACKGROUND_FPS
	if minimized:
		# Leave one catch-up step at both 60 Hz (town) and 120 Hz (kitchen).
		var floor_fps := ceili(float(Engine.physics_ticks_per_second) / maxi(1, Engine.max_physics_steps_per_frame - 1))
		target = clampi(floor_fps, MINIMIZED_FPS, BACKGROUND_FPS)
	if _foreground_limit > 0: target = mini(target, _foreground_limit)
	if _background_limit != target:
		_background_limit = target
		Engine.max_fps = target

func _restore_foreground() -> void:
	set_process(false)
	if not _limited:
		return
	# Respect another component explicitly changing the cap while in background.
	if Engine.max_fps == _background_limit:
		Engine.max_fps = _foreground_limit
	_limited = false

func _exit_tree() -> void:
	_restore_foreground()
