extends SceneTree
const Adapter = preload("res://scripts/campaign/food_truck_cooking.gd")
var host
var view
var checks := 0
var failures: Array[String] = []
class FixtureCore extends RefCounted:
	var save_path := "user://truck_render_scale/save.json"
	var state := {"minute":600}
class FixturePreferences extends RefCounted:
	var values := {"language":"en"}
class FixtureHost extends Control:
	var core := FixtureCore.new()
	var preferences := FixturePreferences.new()
	var stage := Control.new()
	func _init() -> void: add_child(stage)
	func _tr(_zh: String,en: String) -> String: return en
func _initialize() -> void: call_deferred("run")
func check(ok: bool, text: String) -> void:
	checks += 1
	if not ok: failures.append(text)
func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = KEY_PAUSE
	event.pressed = true
	root.push_input(event)
func run() -> void:
	root.content_scale_size = Vector2i(1600,900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	host = FixtureHost.new()
	root.add_child(host)
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view = Adapter.new()
	view.host = host
	host.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for width in [1280,1600,1920,2560,3840]:
		root.size = Vector2i(width,roundi(width*9.0/16.0))
		await process_frame
		await process_frame
		view._fit()
		var displayed: Vector2 = view.container.size*view.container.scale
		var factor: Vector2 = (root.get_final_transform()*view.get_global_transform_with_canvas()).get_scale().abs()
		var expected := Vector2i(ceili(displayed.x*factor.x),ceili(displayed.y*factor.y))
		print("TRUCK_RENDER_SIZE ",JSON.stringify({"width":width,"actual":str(view.viewport.size),"expected":str(expected),"displayed":str(displayed),"factor":str(factor)}))
		# The displayed size is reconstructed through two float transforms. A
		# ceil of 2160.0002 must not demand a spurious extra raster row.
		var rounding: Vector2 = (Vector2(view.viewport.size)-displayed*factor).abs()
		check(rounding.x<=1.01 and rounding.y<=1.01,"framebuffer matches display pixels within one rounding pixel at "+str(width))
		check(view.viewport.size_2d_override==Adapter.DESIGN and view.viewport.size_2d_override_stretch,"authored coordinates stay stable at "+str(width))
		check(Rect2(Vector2.ZERO,view.size).encloses(Rect2(view.container.position,displayed)),"letterboxing fits at "+str(width))
		view.kitchen._show_pause()
		await process_frame
		var resume: Button
		for button: Button in view.kitchen.modal_body.find_children("*","Button",true,false):
			if button.text=="Keep cooking": resume=button
		check(is_instance_valid(resume),"same real pause control is available at "+str(width))
		if resume:
			var point: Vector2 = view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*resume.get_global_rect().get_center()
			point = root.get_final_transform()*point
			for down in [true,false]:
				var event := InputEventMouseButton.new()
				event.position = point
				event.global_position = point
				event.button_index = MOUSE_BUTTON_LEFT
				event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
				event.pressed = down
				root.push_input(event)
				await process_frame
			check(not view.kitchen.modal.visible,"actual pointer routing reaches that control at "+str(width))
	var game = view.kitchen
	game._close_modal()
	game.world.set_controls_enabled(true)
	game.world.spawn_ingredient(game._definition("oil"))
	game.world._squeezing = true
	key(KEY_ESCAPE)
	check(not game.world._squeezing and not game.modal.visible,"campaign Escape cancels pouring without opening Pause")
	key(KEY_ESCAPE)
	check(game.modal.visible and game._modal_kind=="pause","next Escape opens the ordinary pause after the gesture ends")
	check(host.stage.process_mode==Node.PROCESS_MODE_DISABLED,"covered street stays suspended during the kitchen")
	view.queue_free()
	await process_frame
	check(host.stage.process_mode==Node.PROCESS_MODE_INHERIT and host.stage.visible,"street state is restored on exit")
	host.queue_free()
	await process_frame
	await create_timer(.15).timeout
	for failure in failures: push_error(failure)
	print("%s: truck render scale and routed input, %d checks" % ["PASS" if failures.is_empty() else "FAIL",checks])
	quit(0 if failures.is_empty() else 1)
