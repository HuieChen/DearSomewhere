extends SceneTree
## Isolated real production host; entry/story coverage lives in the full test.
var host
var view
var checks := 0
var failures: Array[String] = []
func _initialize():run.call_deferred()
func check(ok: bool, message: String):
	checks += 1
	if not ok:failures.append(message)
func key(logical: Key, physical: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode=logical;event.physical_keycode=physical;event.pressed=down
		Input.parse_input_event(event)
		await process_frame
func pointer(point: Vector2, down: bool) -> void:
	var screen:Vector2=root.get_final_transform()*view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*point
	var event := InputEventMouseButton.new()
	event.position=screen;event.global_position=screen;event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=down;event.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(event)
	await process_frame
func run():
	root.size=Vector2i(1280,720);root.content_scale_size=Vector2i(1600,900);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	host=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	host.allow_display_changes=false
	root.add_child(host);current_scene=host
	host.core.new_game();host.campaign.journey.new_journey();host.campaign.journey.state.intro_seen=true
	host.core.state.location="food_truck";host._world("food_truck")
	await create_timer(.5).timeout
	await host._open_food_truck_kitchen(true)
	await create_timer(.7).timeout
	view=host.modal
	var game=view.kitchen
	for codes in [[KEY_ESCAPE,KEY_ESCAPE],[KEY_ESCAPE,KEY_PAUSE],[KEY_NONE,KEY_ESCAPE]]:
		await pointer(game.world.plate.center,true)
		check(game.world.plate.active,"visible plate receives the press for "+str(codes))
		await key(codes[0],codes[1])
		check(not game.world.plate.active and not game.modal.visible,"one Escape only releases the plate for "+str(codes))
		await pointer(game.world.plate.center,false)
		check(not game.modal.visible,"old plate release cannot open plating for "+str(codes))
		if game.modal.visible:game._close_modal()
		await key(codes[0],codes[1])
		check(game.modal.visible and game._modal_kind=="pause","next separate Escape opens pause for "+str(codes))
		await key(codes[0],codes[1])
		check(not game.modal.visible and game.world.controls_enabled,"next separate Escape resumes for "+str(codes))
		if game.modal.visible:game._close_modal()
	for failure in failures:printerr(failure)
	print("CAMPAIGN_CANCEL ",checks," ",failures)
	if failures.is_empty():host._close_window_after_save.call_deferred()
	else:quit.call_deferred(1)
