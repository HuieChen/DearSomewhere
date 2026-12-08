extends "res://tests/authored_shop_and_kitchen_input.gd"

var canvas: Control
var kitchen

func run() -> void:
	while get_tree().current_scene == null: await get_tree().process_frame
	host = get_tree().current_scene
	get_window().size = Vector2i(1120, 630) if lang == "zh" else Vector2i(1280, 720)
	if host.has_method("_world"):
		var day := OS.get_environment("TRUCK_DAY").to_int()
		assert(day >= 1 and day <= 5)
		host.allow_display_changes = false
		host.preferences.values.language = lang
		host.core.new_game()
		host.campaign.journey.new_journey()
		host.campaign.journey.state.day = day
		host.campaign.journey.state.intro_seen = true
		host.core.state.location = "food_truck"
		host._world("food_truck")
		await wait_s(.6)
		await place_at_door("food_truck", 780)
		check(host.campaign.journey.state.day == day, "visit the truck on campaign day %d" % day)
		if not await accept_invitation("food_truck"): finish(); return
		await key_enter_shop()
	await wait_s(.6)
	kitchen = host.modal.kitchen
	await click(kitchen.truck_room.open_service)
	var id := "ketchup" if lang == "zh" else "mustard"
	await click(kitchen.truck_room.fridge_entry, Vector2(.54, .49))
	var slot: Control = kitchen.truck_room.buttons[id]
	await click(slot, exposed(slot, kitchen.truck_room))
	var bottle: RigidBody2D = kitchen.world._held
	check(is_instance_valid(bottle) and bottle.get_meta("id") == id, "take the illustrated bottle from the fridge")
	if not is_instance_valid(bottle): finish(); return
	kitchen.world.drop_held(false)
	kitchen._show_plating()
	await wait_s(.3)
	canvas = kitchen._plating_canvas
	var balance := float(bottle.get_meta("remaining_ml"))
	for action: Button in kitchen.modal_body.find_children("*", "Button", true, false):
		if action.text == kitchen._word("成品淋酱"):
			await click(action)
			break
	check(canvas.mode == "sauce" and canvas.sauce_id == id, "choose the available sauce in the regular controls")
	var left := Vector2(-.91, 0)
	await pointer(left, "down")
	await wait_s(.35)
	var strokes: Array = kitchen.session.presentation.get("strokes", [])
	check(strokes.size() == 1, "the first squeeze marks the near rim")
	if strokes.is_empty(): finish(); return
	check(absf(float(strokes[0].points[0][0]) - left.x) < .012, "the mark lands at the pointer near the rim")
	var tool := canvas.get_node_or_null("PouringBottle") as Sprite2D
	check(is_instance_valid(tool) and tool.visible and tool.texture == preload("res://modules/restaurant/assets/truck_art.gd").texture(id), "the held tool uses the original fridge art")
	await snap("squeezing")
	await pointer(Vector2(-.55, -.16), "move")
	await pointer(Vector2(0, -1.22), "move")
	await wait_s(.1)
	var paused := float(bottle.get_meta("remaining_ml"))
	await wait_s(.22)
	check(is_equal_approx(paused, float(bottle.get_meta("remaining_ml"))) and kitchen.world.audio.ui_dispense_mode == "", "off the plate both flow and sound stop")
	await pointer(Vector2(.55, -.16), "move")
	await wait_s(.15)
	await pointer(Vector2(.91, 0), "move")
	await wait_s(.10)
	await pointer(Vector2(.91, 0), "up")
	check(strokes.size() == 2 and float(strokes[-1].points[0][0]) > .45, "returning to the plate starts a separate mark")
	check(not canvas.drawing and kitchen.world.audio.ui_dispense_mode == "" and (tool == null or not tool.visible), "release puts away the bottle and stops its sound")
	await snap("separate-strokes")
	await pointer(Vector2(-.68, .10), "down")
	for i in 46:
		await pointer(Vector2(-.68 + .030 * i, .12 + .22 * sin(float(i) * .28)), "move")
	check(canvas.drawing and absf(float(strokes[-1].points[-1][0]) - .67) < .05, "one long squeeze reaches its final point")
	await pointer(Vector2(.67, .12), "up")
	var used := balance - float(bottle.get_meta("remaining_ml"))
	var drawn := 0.0
	for stroke: Dictionary in strokes: drawn += float(stroke.amount_ml)
	check(used > 1 and absf(drawn - used) < .02, "all sauce removed from the bottle is recorded on the dish")
	var selector := kitchen.modal_body.find_children("*", "OptionButton", true, false)[0] as OptionButton
	check(selector.get_item_text(selector.selected).ends_with("%.0f ml" % float(bottle.get_meta("remaining_ml"))), "the visible quantity follows the real bottle")
	await snap("finished-drizzle")
	var saved: Array = kitchen.session.plate().presentation.strokes.duplicate(true)
	kitchen._close_modal()
	kitchen._show_plating()
	await wait_s(.2)
	check(kitchen.session.presentation.strokes == saved, "reopening the plate keeps the arrangement")
	canvas = kitchen._plating_canvas
	canvas.mode = "sauce"
	var nearly_full := 120.0 - float(kitchen.session.garnishes[0].amount_ml) - .1
	kitchen.session.add_garnish(id, nearly_full)
	var before_limit := float(bottle.get_meta("remaining_ml"))
	await pointer(Vector2.ZERO, "down")
	await wait_s(.3)
	await pointer(Vector2.ZERO, "up")
	check(absf(before_limit - float(bottle.get_meta("remaining_ml")) - .1) < .01, "the dish limit charges only what lands on the plate")
	check(visible_label(kitchen._word("盘里的酱已经有 120 ml 了。")), "the dish limit has its own localized feedback")
	canvas.clear_sauce()
	bottle.set_meta("remaining_ml", .12)
	await pointer(Vector2.ZERO, "down")
	await wait_s(.3)
	await pointer(Vector2.ZERO, "up")
	check(is_zero_approx(float(bottle.get_meta("remaining_ml"))) and not canvas.drawing and kitchen.world.audio.ui_dispense_mode == "", "the last drop stops both the bottle and its sound")
	check(visible_label(kitchen._word("这瓶酱已经挤完了。")), "the empty bottle has its own localized feedback")
	finish()

func visible_label(value: String) -> bool:
	for label: Label in kitchen.modal_body.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and label.text == value: return true
	return false

func pointer(uv: Vector2, action: String) -> void:
	var at: Vector2 = point_at(canvas, (canvas.center() + uv * canvas.radius()) / canvas.size)
	var event: InputEventMouse
	if action == "move":
		event = InputEventMouseMotion.new()
	else:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = action == "down"
		event = button
	event.position = at
	event.global_position = at
	event.button_mask = 0 if action == "up" else MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame

func finish() -> void:
	print("TRUCK_DRIZZLE checks=%d failures=%d " % [checks, fails.size()], fails)
	get_tree().quit(0 if fails.is_empty() else 1)
