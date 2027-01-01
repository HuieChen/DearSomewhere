extends Control
## Adapter for the recovered physical kitchen. The town scene and campaign remain mounted.
const Kitchen = preload("res://modules/restaurant/restaurant.tscn")
const Archive = preload("res://modules/restaurant/storage/kitchen_archive.gd")
const UI = preload("res://scripts/ui/paper_ui.gd")
const DESIGN := Vector2i(1600, 900)
var host: Control
var kitchen: Node
var viewport: SubViewport
var container: SubViewportContainer
var result: Dictionary = {}
var storage_folder := ""
var _receipt_file := "shifts.json"
var previous_ticks := 60
var previous_steps := 8
var submitting := false
var _installed := false
var _paused_for_switch := false
var _app_active := true
var _street_stage: Control
var _street_visibility := true
var _street_process_mode := Node.PROCESS_MODE_INHERIT

func _ready() -> void:
	name = "FoodTruckKitchen"
	set_meta("owns_viewport_focus",true)
	storage_folder = host.core.save_path.get_basename() + "_kitchen"
	_street_stage = host.stage
	if is_instance_valid(_street_stage):
		_street_visibility = _street_stage.visible
		_street_process_mode = _street_stage.process_mode
		# An opaque kitchen covers the whole window. Keep the exact street
		# state for the return trip without drawing or updating it underneath.
		_street_stage.hide()
		_street_stage.process_mode = Node.PROCESS_MODE_DISABLED
	previous_ticks = Engine.physics_ticks_per_second
	previous_steps = Engine.max_physics_steps_per_frame
	Engine.physics_ticks_per_second = 120
	Engine.max_physics_steps_per_frame = 16
	_installed = true
	var backdrop := ColorRect.new()
	backdrop.color = Color("493b31")
	backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(backdrop)
	container = SubViewportContainer.new()
	container.name = "CookingViewportContainer"
	container.size = Vector2(DESIGN)
	# Native viewport routing also updates get_global_mouse_position(), which
	# the recovered tools use continuously for aiming and hover feedback.
	container.stretch = false
	container.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(container)
	viewport = SubViewport.new()
	viewport.name = "CookingViewport"
	viewport.size = DESIGN
	viewport.size_2d_override = DESIGN
	viewport.size_2d_override_stretch = true
	viewport.world_2d = World2D.new()
	PhysicsServer2D.space_set_param(viewport.world_2d.space,PhysicsServer2D.SPACE_PARAM_SOLVER_ITERATIONS,16)
	viewport.handle_input_locally = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)
	viewport.gui_disable_input = false
	kitchen = Kitchen.instantiate()
	kitchen.name = "RecoveredPhysicalKitchen"
	var campaign=host.get("campaign")
	# Recipes and guest notes stay together. A meal cooked after the credits
	# must not make Xianyu remember a shift in an unfinished chapter.
	if is_instance_valid(campaign) and campaign.journey.state.get("town_visit",false):
		_receipt_file = "town_shifts.json"
	var past := Archive.read(storage_folder.path_join(_receipt_file), TYPE_DICTIONARY)
	var shifts: Dictionary = past.value if past.value is Dictionary else {}
	var first_dish := not shifts.values().any(func(shift: Variant):return shift is Dictionary and int(shift.get("served",0))>0)
	var entry := {"player_id":"Anne", "display_name":"Anne", "shift_seconds":720.0, "first_dish":first_dish,
		"repository_path":storage_folder+"/cookbook.json", "letters_path":storage_folder+"/letters.json",
		"food_truck":true, "counter_service":true, "host_handles_escape":true, "locale":host.preferences.values.language,
		"campaign_day":int(campaign.journey.state.day) if is_instance_valid(campaign) else 1,
		"minute":int(host.core.state.minute), "audio_bus":"SolmereFoley"}
	kitchen.configure(entry)
	kitchen.shift_completed.connect(func(value: Dictionary):result = value.duplicate(true))
	kitchen.exit_requested.connect(_leave)
	viewport.add_child(kitchen)
	var close := UI.paper_close(self, Rect2(1516,17,69,64), request_close)
	close.name = "CloseCooking"
	preload("res://modules/restaurant/ui/paper_action.gd").style(close)
	close.clip_text = false
	close.accessibility_name = host._tr("暂停或离开厨房", "Pause or leave the kitchen")
	close.tooltip_text = close.accessibility_name

	get_viewport().size_changed.connect(_fit)
	resized.connect(_fit)
	_fit()

func _notification(what: int) -> void:
	# Window focus still releases the knife, turner and unfinished drags.
	# Only leaving the application suspends an active board or pan. Rebuilding
	# a pause menu here would discard a batch halfway through its transfer.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_app_active = false
		_check_switch()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		# On Windows an activation can arrive inside the minimize operation.
		# Wait for the native mode to settle before advancing the burner.
		_app_active = true
		_check_switch.call_deferred()

func _check_switch() -> void:
	if not is_inside_tree(): return
	if _app_active and get_window().mode != Window.MODE_MINIMIZED:
		_resume_after_switch()
		return
	if not is_instance_valid(kitchen) or submitting or get_tree().paused: return
	if not is_instance_valid(kitchen.service) or kitchen.service.phase not in ["board", "pan"]: return
	if kitchen.modal.visible or not kitchen.world.simulation_running: return
	_paused_for_switch = true
	get_tree().paused = true
	# A restore from the taskbar need not send a second activation.
	get_tree().process_frame.connect(_check_switch)

func _resume_after_switch() -> void:
	if not _paused_for_switch: return
	_paused_for_switch = false
	get_tree().process_frame.disconnect(_check_switch)
	get_tree().paused = false

func _input(event:InputEvent) -> void:
	if not is_instance_valid(viewport) or not is_instance_valid(kitchen):return
	if event is InputEventKey and event.pressed and not event.echo and kitchen.world.key_is(event,KEY_ESCAPE):
		# Put an idle bottle down before returning a plated meal to the pan.
		# A live stroke still cancels through the regular pointer release.
		var plate = kitchen._plating_canvas
		if not (kitchen.modal.visible and kitchen._modal_kind=="plating" and is_instance_valid(plate) and plate.put_away_dressing()):
			request_close()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		var pointer: Vector2 = container.get_global_transform_with_canvas().affine_inverse() * event.position
		if Rect2(Vector2.ZERO, container.size).has_point(pointer): return
		# The kitchen won't receive this release. Cancel the pointer's pour
		# before it can keep dispensing at the last position inside the pan.
		var counter = kitchen.service
		if is_instance_valid(counter) and counter.phase=="pan" and not kitchen.modal.visible:
			if counter.pours.release_at_margin():
				get_viewport().set_input_as_handled()
				return
		if kitchen.release_pointer_gesture(true):
			get_viewport().set_input_as_handled()

func _fit() -> void:
	if not is_instance_valid(container) or not is_instance_valid(viewport) or size.x<=0 or size.y<=0:return
	var fit_scale := minf(size.x/DESIGN.x,size.y/DESIGN.y)
	var logical_size := Vector2(DESIGN)*fit_scale
	var to_pixels := get_viewport().get_final_transform()*get_global_transform_with_canvas()
	var physical_size := logical_size*to_pixels.get_scale().abs()
	var backing := Vector2i(maxi(1,ceili(physical_size.x)),maxi(1,ceili(physical_size.y)))
	# Render text and contours at their displayed pixel size. The 1600x900
	# authored coordinates remain unchanged inside the viewport.
	if viewport.size!=backing: viewport.size=backing
	container.size=Vector2(backing)
	container.scale=logical_size/Vector2(backing)
	container.position=(size-logical_size)*.5
	var close:=get_node_or_null("CloseCooking") as Button
	if close: close.position=container.position+Vector2(logical_size.x-close.size.x-12,12)

func request_close() -> void:
	# The parent must not dismiss the whole cooking session on Escape.
	if not is_instance_valid(kitchen):return
	# Escape and the corner button share the same save/retry path. The
	# tally represents a closed shift and cannot resume a kitchen.
	if kitchen._modal_kind in ["intro","result"]:
		kitchen._request_exit()
		return
	if is_instance_valid(kitchen.service) and kitchen.service.request_close(): return
	if kitchen.release_pointer_gesture(): return
	if not kitchen.modal.visible and is_instance_valid(kitchen.truck_room) and kitchen.truck_room.visible and kitchen.truck_room.station!="room":
		if not kitchen.truck_room.moving:kitchen.truck_room.zoom("room")
		return
	if kitchen.modal.visible: kitchen._close_modal()
	else: kitchen._show_pause()

func close_safely() -> void:
	request_close()

func shutdown_audio_for_quit() -> void:
	if not is_instance_valid(kitchen) or not is_instance_valid(kitchen.world.audio):return
	var audio = kitchen.world.audio
	audio.shutdown()
	var deadline := Time.get_ticks_msec() + 1000
	while audio.has_pending_playbacks() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	if audio.has_pending_playbacks():push_warning("Kitchen audio retirement reached the bounded quit deadline.")

func checkpoint_for_quit() -> bool:
	_resume_after_switch()
	if not kitchen._result_emitted:kitchen._settle(false)
	var error := _save_receipt()
	if not error.is_empty():
		host.core.last_save_error = host._tr("这一餐还没存上，厨房保持打开。", "This meal could not be saved. The kitchen is still open.")
		return false
	return true

func _leave() -> void:
	if submitting:return
	submitting = true
	var error := _save_receipt()
	if not error.is_empty():
		submitting = false
		kitchen._exit_emitted = false
		# The shift has already ended. Leave the same tally and exit button
		# available, without offering to resume a closed kitchen.
		kitchen._show_settlement_save_problem(host._tr("今天的记录还没存上。再点一次「收起围裙」试试。", "Today's record hasn't saved yet. Try Leave the kitchen again."))
		return
	# The signal may originate inside SubViewportContainer's GUI dispatch.
	# Keep its viewport mounted until the release/unhandled-input pass ends.
	_finish_leave.call_deferred()

func _finish_leave() -> void:
	if not is_inside_tree() or not is_instance_valid(host):return
	# Reuse the host transition after the receipt has actually been saved.
	# Closing this viewport restores the same street, with no second walk.
	if host.modal==self:host._change_scene(host._refresh_shop_fronts)

func _save_receipt() -> String:
	if not kitchen._persist_achievements():return "achievements"
	if not kitchen._persist_letters():return "guest_notes"
	if result.is_empty():return "missing_result"
	var id := str(result.get("session_id",""))
	if id.is_empty():return "missing_session"
	var path := storage_folder.path_join(_receipt_file)
	var saved := Archive.read(path, TYPE_DICTIONARY)
	if saved.unreadable:return "unreadable_ledger"
	var receipts: Dictionary = saved.value if saved.value != null else {}
	if saved.primary_valid and receipts.has(id):return ""
	# A retry may have recovered the very same receipt. Keep its first result.
	if not receipts.has(id):receipts[id] = result.duplicate(true)
	return Archive.write(path, receipts, saved.primary_valid)

func _exit_tree() -> void:
	_resume_after_switch()
	if _installed:
		Engine.physics_ticks_per_second = previous_ticks
		Engine.max_physics_steps_per_frame = previous_steps
	if is_instance_valid(_street_stage) and _street_stage.is_inside_tree():
		_street_stage.process_mode = _street_process_mode
		_street_stage.visible = _street_visibility
