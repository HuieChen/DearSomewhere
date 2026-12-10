extends RefCounted
## PlayerFilm route. Start in town with the map available during truck hours
## (10:00–18:30, closing time exclusive), or at the recipe:3 after_trial invitation.
## Use an isolated save with an unearned charred_truck achievement.
## Returns to the community street through the normal shift settlement.

var driver
var host
var kitchen
var w
var ingredient := "potato"

static func play(d) -> bool:
	return await new().run(d)

func run(d) -> bool:
	driver = d
	host = d.host
	if not await enter():
		return false
	kitchen = host.modal.kitchen
	w = kitchen.world
	if not verify(not kitchen.achievements.has_charred_truck(), "use a save that has yet to earn the truck achievement"):
		return false
	if not await meal() or not await collect_achievement():
		return false
	return await leave_shift()

func leave_shift() -> bool:
	for attempt in 7:
		if not is_instance_valid(host.modal):
			await driver.wait_ready()
			return verify(host.view == "world", "returned to the community street")
		match kitchen._modal_kind:
			"result":
				if not await action("收起围裙"):
					return false
			"pause":
				var caption := "提前收班并结算" if kitchen.session.phase == "service" else "收起围裙"
				if not await action(caption):
					return false
			_:
				await key(KEY_ESCAPE)
		await wait_s(.65)
	return verify(false, "could not leave the shift: " + str(kitchen._modal_kind) + " / " + str(kitchen._settlement_save_problem))

func enter() -> bool:
	if is_instance_valid(host.modal) and host.modal.name == "FoodTruckKitchen":
		return true
	if is_instance_valid(host.modal) and host.modal.get_meta("occasion", "") == "after_trial":
		if not await answer("Choice_accept"):
			return false
	else:
		if not await driver.travel("food_truck"):
			return false
		if not verify(host._shop_fronts.has("food_truck") and host.campaign.can_enter_shop("food_truck"), "truck is open"):
			return false
		var front: Dictionary = host._shop_fronts["food_truck"]
		if front.admission == "waiting":
			var chef = host._street_road.world.get_node_or_null("Resident_chef")
			if not verify(is_instance_valid(chef), "chef is on the street"):
				return false
			var bubble: Control = chef.get_node("ChefCatBubble")
			if not bubble.is_visible_in_tree():
				'await click(chef.get_node("TalkToChef"))
				var approach_until := Time.get_ticks_msec() + 9000
				while not bubble.is_visible_in_tree() and Time.get_ticks_msec() < approach_until:
					await wait_s(.12)'
			if not verify(bubble.is_visible_in_tree(), "chef's conversation bubble is available"):
				return false
			await click(bubble)
			if not await answer("Choice_cook"):
				return false
		var until := Time.get_ticks_msec() + 15000
		while front.admission != "ready" and Time.get_ticks_msec() < until:
			await wait_s(.12)
		if not verify(front.admission == "ready", "chef reached the door"):
			return false
		await click(front.door)
	var timeout := Time.get_ticks_msec() + 12000
	while not is_instance_valid(driver.node("FoodTruckKitchen")) and Time.get_ticks_msec() < timeout:
		await wait_s(.12)
	await wait_s(.75)
	return verify(is_instance_valid(host.modal) and host.modal.name == "FoodTruckKitchen", "opened the working kitchen")

func answer(choice_id: String) -> bool:
	for page in 20:
		var choice: Control = driver.node(choice_id)
		if is_instance_valid(choice) and choice.is_visible_in_tree():
			await click(choice)
			return true
		var advance: Control = driver.node("AdvanceDialogue")
		if not verify(is_instance_valid(advance) and advance.is_visible_in_tree(), "dialogue advances toward " + choice_id):
			return false
		await wait_s(.5)
		await click(advance)
	return verify(false, "timed out waiting for " + choice_id)

func meal() -> bool:
	step("stock")
	if kitchen.truck_room.open_service.is_visible_in_tree():
		await click(kitchen.truck_room.open_service)
	await click(kitchen.truck_room.fridge_entry,Vector2(.54,.49))
	var slot: Control = kitchen.truck_room.buttons.get(ingredient)
	if not is_instance_valid(slot):
		verify(false,"ingredient is stocked in the fridge")
		return false
	var uv := exposed(slot)
	if not verify(uv.is_finite(), "exposed ingredient"): return false
	await click(slot,uv)
	var body: RigidBody2D = w._held
	if not verify(is_instance_valid(body) and body.get_meta("id") == ingredient, "pick the original ingredient"):return false
	var batch = body.get_meta("batch_uid")
	var board: Vector2 = w._stations.chop.get_center() + Vector2(45,0)
	await move(board,false)
	await wait_s(.35)
	await tap_world(board)
	await wait_s(.9)
	if not verify(body.get_meta("on_board", false), "food on chopping board"):return false
	step("knife")
	var original_mass := body.mass
	var parts: Array = []
	for attempt in 3:
		if not is_instance_valid(body):
			break
		var grip: Vector2 = w._knife_handle_rect().get_center()
		await mouse(grip, true)
		if w._knife_held:
			await wait_s(.27)
			var arm: Vector2 = w._knife_visual.to_global(w.KNIFE_BLADE_MID) - grip
			var target: Vector2 = body.global_position
			var forward := Vector2.DOWN.rotated(w._knife_visual.global_rotation)
			var before := target - arm - forward * 75
			var after := target - arm + forward * 75
			await slide(grip, before, .5)
			await slide(before, after, .3)
			await mouse(after, false)
		else:
			await mouse(grip, false)
		await wait_s(.38)
		var retained_mass := 0.0
		for food in w._foods.get_children():
			if food.get_meta("batch_uid", "") == batch and food.get_meta("cut", false):
				parts.append(food)
				retained_mass += food.mass
		if not parts.is_empty():
			if not verify(parts.size() >= 2 and absf(retained_mass - original_mass) < .0001, "blade cut separate pieces and preserved their mass"):
				return false
			break
		await key(KEY_Q)
	if not verify(parts.size() >= 2, "sliced the original food on the board"):
		return false
	# Move knife out of the way with Q, the supported rack shortcut.
	await key(KEY_Q)
	step("water")
	var valve := Vector2(416,732)
	await mouse(valve,true)
	await slide(valve,valve+Vector2(0,70),.37)
	await mouse(valve+Vector2(0,70),false)
	if not verify(w.pan.faucet_on,"actual faucet opened"):return false
	var handle: Vector2 = w.pan.point(Vector2(1000,581))
	await mouse(handle,true)
	if not verify(w.pan.active, "pan lifted by the handle"):return false
	var nozzle: Vector2 = w.pan.faucet_art.outlet()
	var pan_center := preload("res://modules/restaurant/world/pan_geometry.gd").CENTER
	var target_center := Vector2(nozzle.x, lerpf(nozzle.y, w.pan.faucet_art.sink_surface_y(), .48))
	var center: Vector2 = w.pan.point(pan_center)
	var dest := handle + target_center - center
	var raised := handle - Vector2(0, 150)
	await slide(handle, raised, .52)
	await slide(raised, dest - Vector2(0, 150), 1.1)
	await slide(dest - Vector2(0, 150), dest, .52)
	await wait_s(.4)
	var fill_until := Time.get_ticks_msec() + 16000
	while w.pan.water_ml < 120 and Time.get_ticks_msec() < fill_until:
		if not w.pan.active:
			# A real focus change can release a tool. Regrip at its current handle.
			dest = w.pan.point(Vector2(1000, 581))
			await mouse(dest, true)
		if w.pan.active and not w.pan.under_tap():
			center = w.pan.point(pan_center)
			var adjusted := dest + (target_center - center).limit_length(72)
			await slide(dest, adjusted, .28)
			dest = adjusted
		await wait_s(.28)
	if not verify(w.pan.water_ml>=100,"water really enters the pan"):return false
	await slide(dest,dest-Vector2(0,150),.38)
	await slide(dest-Vector2(0,150),raised,1.0)
	await slide(raised,handle,.6)
	await mouse(handle,false)
	await mouse(valve,true)
	await slide(valve,valve-Vector2(0,75),.40)
	await mouse(valve-Vector2(0,75),false)
	await key(KEY_R)
	await wait_s(1.0)
	if not verify(not w.pan.faucet_on,"tap closed before lighting burner"):return false
	step("heat")
	var mark := Vector2.INF
	for part in parts:
		for dy in range(-16,17,4):
			for dx in range(-16,17,4):
				var probe: Vector2 = part.position+Vector2(dx,dy)
				if w._food_at(probe) == part:
					mark=probe
					break
			if mark.is_finite():break
		if mark.is_finite():break
	if not verify(mark.is_finite(),"cut food can be picked by visible pixels"):return false
	var pan_point: Vector2 = w.pan.point(Vector2(810,582))
	await mouse(mark,true)
	if not verify(parts.has(w._held),"lift a real cut piece"):return false
	var clear_rim := pan_point-Vector2(0,148)
	var lifted := mark-Vector2(0,145)
	await slide(mark,lifted,.53)
	await wait_s(.28)
	await slide(lifted,clear_rim,.85)
	await wait_s(.32)
	await slide(clear_rim,pan_point,.60)
	await wait_s(.28)
	await mouse(pan_point,false)
	for i in 20:
		await wait_s(.24)
		if kitchen.session.dish.size()==parts.size():break
	if not verify(kitchen.session.dish.size()==parts.size(),"cut pieces enter actual pan"):return false
	await click_heat(kitchen._stove_knob,3)
	if not verify(kitchen.session.heating and kitchen.session.heat_level=="high","high flame"):return false
	await wait_s(1.4)
	await click_heat(kitchen._stove_knob,2)
	if not verify(kitchen.session.heat_level=="medium" and kitchen.session.heating,"medium flame"):return false
	step("stir")
	var tool = w._spatula
	var painted: Vector2 = tool.global_position
	for x in range(-33,22,3):
		var pos: Vector2 = tool.to_global(Vector2(x,0))
		if tool.can_pick(pos):
			painted=pos
			break
	await mouse(painted,true)
	if not verify(tool.active,"painted spatula handle lifts tool"):return false
	var hand: Vector2 = painted
	var above: Vector2 = w.pan.point(Vector2(810,468))
	await slide(hand,hand-Vector2(0,110),.45)
	await slide(hand-Vector2(0,110),above,1.35)
	await wait_s(.4)
	hand=above
	var touched := false
	for stroke in 12:
		if not tool.active:
			break
		var part: RigidBody2D = parts[stroke % parts.size()]
		var head: Vector2 = tool.to_global(Vector2(-14, 0))
		var hand_anchor: Vector2 = tool.to_global(tool.grip.local_anchor)
		var grip_offset := hand_anchor - head
		var local_food: Vector2 = w.pan.local_point(part.global_position)
		var direction := 1 if local_food.x < 810 else -1
		var start_x := clampf(local_food.x - direction * 36, 728, 895)
		var end_x := clampf(local_food.x + direction * 48, 728, 895)
		var depth := clampf(local_food.y, 550, 627)
		var approach: Vector2 = w.pan.point(Vector2(start_x, 508)) + grip_offset
		var start: Vector2 = w.pan.point(Vector2(start_x, depth)) + grip_offset
		var end: Vector2 = w.pan.point(Vector2(end_x, depth - 6)) + grip_offset
		await slide(hand, approach, .38)
		await slide(approach, start, .4)
		await slide(start, end, .62)
		hand = end
		touched = parts.any(func(piece): return tool._contacts.has(piece.get_instance_id()))
		if touched:
			break
	if tool.active:
		var mouth: Vector2 = tool.cup_mouth().get_center()
		await slide(hand,hand-Vector2(0,118),.48)
		await slide(hand-Vector2(0,118),mouth-Vector2(0,90),.9)
		await slide(mouth-Vector2(0,90),mouth,.48)
		await mouse(mouth,false)
	else:
		await mouse(hand,false)
	await wait_s(.85)
	var return_until := Time.get_ticks_msec() + 5200
	while w.has_active_utensil() and Time.get_ticks_msec() < return_until:
		await wait_s(.15)
	if not verify(touched and not w.has_active_utensil(), "spatula contacted the food and returned to rest"):
		return false
	if not w.pan.on_stove():
		await key(KEY_R)
		await wait_s(.9)
	if not verify(w.pan.on_stove(), "pan is back on its support after stirring"):
		return false
	if not await keep_food_in_pan(parts):
		return false
	if not ready_to_serve(parts):
		await click_heat(kitchen._stove_knob, 3)
		if not verify(kitchen.session.heating and w.truck_burner.lit(), "the burner is heating the broth"):
			return false
	var cook_until := Time.get_ticks_msec() + 100000
	while not ready_to_serve(parts) and Time.get_ticks_msec() < cook_until:
		await wait_s(.2)
	if not ready_to_serve(parts):
		var temperatures := parts.map(func(piece): return piece.get_meta("thermal", {}))
		return verify(false, "heat did not finish the serving: " + str(temperatures))
	await click_heat(kitchen._stove_knob,1)
	if not verify(kitchen.session.heat_level=="low","low flame"):return false
	await click_heat(kitchen._stove_knob,0)
	if not verify(not kitchen.session.heating,"heat off"):return false
	step("plate")
	await tap_world(w.plate.center)
	if not verify(kitchen._modal_kind=="plating","painted dish opens plating"):return false
	for caption in ["汤碗","从锅盛汤（100 ml）","全部装盘（%d 块）" % parts.size(),"拍照并交给顾客"]:
		if not await action(caption):return false
	await wait_s(.5)
	if not verify(kitchen._modal_kind=="dish_showcase" and not kitchen._photo.is_empty(),"served photo exists"):return false
	await wait_s(1.8)
	step("guest")
	if not await action("看看客人的反馈  ▶"):return false
	if not verify(not kitchen._letters.is_empty(),"guest received and rated dish"):return false
	await wait_s(2.1)
	return await action("继续招待下一位")

func keep_food_in_pan(parts: Array) -> bool:
	# A physical stir can move a piece onto the counter. Use its current
	# visible position to put it back before checking the serving.
	for part: RigidBody2D in parts:
		if w.pan.contains(part.position) and part.get_meta("enrolled", false):
			continue
		var pick := Vector2.INF
		for radius in [0, 5, 10, 16, 22]:
			for direction in 8:
				var probe: Vector2 = part.position + Vector2.from_angle(direction * TAU / 8.0) * float(radius)
				if w._food_at(probe) == part:
					pick = probe
					break
			if pick.is_finite():
				break
		if not verify(pick.is_finite(), "a piece moved by the spatula can be picked back up"):
			return false
		await mouse(pick, true)
		if w._held != part:
			await mouse(pick, false)
			return verify(false, "could not lift the loose piece at " + str(pick))
		var lift := pick - Vector2(0, 128)
		var center: Vector2 = w.pan.point(Vector2(810, 581))
		var above := center - Vector2(0, 139)
		await slide(pick, lift, .48)
		await slide(lift, above, .72)
		await slide(above, center, .5)
		await mouse(center, false)
		await wait_s(.8)
		if not verify(w.pan.contains(part.position) and part.get_meta("enrolled", false), "the loose piece landed back in the pan"):
			return false
	return true

func ready_to_serve(parts:Array) -> bool:
	for p in parts:
		if float(p.get_meta("thermal",{}).get("cooked",0)) < .99:return false
	return true

func point_at(button: Control, fraction: Vector2) -> Vector2:
	var point := button.get_global_transform_with_canvas() * (button.size * fraction)
	if button.get_viewport() != driver.root:
		# The kitchen renders at the actual framebuffer resolution, while its
		# objects keep authored 1600x946 coordinates. Cross that viewport's pixel
		# transform before going through the container and the outer window.
		point = host.modal.container.get_global_transform_with_canvas() * button.get_viewport().get_final_transform() * point
	return driver.root.get_final_transform() * point

func hover_at(button: Control, fraction: Vector2) -> Vector2:
	var screen := point_at(button, fraction)
	var event := InputEventMouseMotion.new()
	event.position = screen
	event.global_position = screen
	Input.parse_input_event(event)
	await driver.process_frame
	return screen

func click(button: Control, fraction := Vector2(.5, .5)) -> void:
	var screen := await hover_at(button, fraction)
	for down:bool in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=screen
		e.global_position=screen
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		Input.parse_input_event(e)
		await driver.process_frame
	await wait_s(.46)

func click_heat(knob: Control, stop: int) -> void:
	var mark: Vector2 = knob.CENTER + Vector2.UP.rotated(knob.DETENTS[stop]) * 33
	await click(knob, mark / knob.size)

func world_button(point:Vector2,down:bool)->void:
	var screen:=world_point(point)
	var event:=InputEventMouseButton.new()
	event.position=screen;event.global_position=screen;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down
	event.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(event)
	await driver.process_frame

func world_point(point:Vector2)->Vector2:
	return driver.root.get_final_transform()*host.modal.container.get_global_transform_with_canvas()*host.modal.viewport.get_final_transform()*point

func mouse(at:Vector2,down:bool)->void:
	await move(at,not down)
	await world_button(at,down)
	await driver.physics_frame
func move(at:Vector2,held:bool)->void:
	var p := world_point(at)
	var e:=InputEventMouseMotion.new()
	e.position=p;e.global_position=p;e.button_mask=MOUSE_BUTTON_MASK_LEFT if held else 0
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await driver.process_frame
func slide(a:Vector2,b:Vector2,sec:float)->void:
	var t:=Time.get_ticks_msec()
	while true:
		var u:=clampf((Time.get_ticks_msec()-t)/(sec*1000),0,1)
		await move(a.lerp(b,smoothstep(0,1,u)),true)
		if u>=1:return
func tap_world(at:Vector2)->void:
	await mouse(at,true);await mouse(at,false);await wait_s(.4)
func key(code:Key)->void:
	for press in [true,false]:
		var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=press
		Input.parse_input_event(e);Input.flush_buffered_events();await driver.process_frame

func exposed(b:Control)->Vector2:
	var siblings:=b.get_parent().get_children()
	var samples := [10, 9, 11, 8, 12, 7, 13, 6, 14, 5, 15, 4, 16, 3, 17, 2, 18]
	for row: int in samples:
		for col: int in samples:
			var uv:=Vector2(col,row)/20.0
			var local:=b.size*uv
			if not b._has_point(local):continue
			if not b._has_point(local + Vector2(2, 0)) or not b._has_point(local - Vector2(2, 0)):continue
			if not b._has_point(local + Vector2(0, 2)) or not b._has_point(local - Vector2(0, 2)):continue
			var p:=b.get_global_transform_with_canvas()*local
			if not Rect2(0,0,1600,900).has_point(p):continue
			var clear:=true
			for i:int in range(b.get_index()+1,siblings.size()):
				var other=siblings[i]
				if other is TextureButton and other.visible and other._has_point(other.get_global_transform_with_canvas().affine_inverse()*p):
					clear=false
					break
			if clear:return uv
	return Vector2.INF


func collect_achievement() -> bool:
	step("achievement")
	var handle: Vector2 = w.pan.point(Vector2(1000, 581))
	await mouse(handle, true)
	if not verify(w.pan.active, "lift pan after service"):
		return false
	var raised := handle - Vector2(0, 155)
	var parked := handle - Vector2(425, 20)
	await slide(handle, raised, .52)
	await slide(raised, Vector2(parked.x, raised.y), .95)
	await slide(Vector2(parked.x, raised.y), parked, .5)
	await mouse(parked, false)
	await wait_s(.6)
	if not verify(not w.pan.on_stove(), "pan moved off the painted burner"):
		return false

	var room = kitchen.truck_room
	await click(room.fridge_entry, Vector2(.54, .49))
	var bottle: Control = room.buttons["oil"]
	var uv := exposed(bottle)
	if not verify(bottle.is_visible_in_tree() and uv.is_finite(), "original oil sprite in the fridge"):
		return false
	await click(bottle, uv)
	if not verify(is_instance_valid(w._held) and w._held.get_meta("id", "") == "oil", "oil bottle in hand"):
		return false
	await click_heat(kitchen._stove_knob, 2)
	var mark: Vector2 = w.truck_burner.CENTER - Vector2(0, 135)
	await move(mark, false)
	await wait_s(.6)
	await mouse(mark, true)
	var until := Time.get_ticks_msec() + 4500
	while not is_instance_valid(kitchen._achievement_toast) and Time.get_ticks_msec() < until:
		await driver.process_frame
	await mouse(mark, false)
	if not verify(is_instance_valid(kitchen._achievement_toast) and kitchen.achievements.has_charred_truck(), "new achievement saved and banner visible"):
		return false
	var title: String = kitchen._word("碳烤餐车")
	await wait_s(.52)
	var label_visible := false
	if is_instance_valid(kitchen._achievement_toast):
		for label: Label in kitchen._achievement_toast.find_children("*", "Label", true, false):
			if label.text == title and label.is_visible_in_tree():
				label_visible = true
				break
	if not verify(label_visible, "visible achievement title " + title):
		return false
	print("FILM_KITCHEN_TITLE ", title)
	await wait_s(3.05)
	await key(KEY_Q)
	return true

func action(caption: String) -> bool:
	var until := Time.get_ticks_msec() + 2500
	while Time.get_ticks_msec() < until:
		for button: Button in kitchen.modal_body.find_children("*", "Button", true, false):
			if not button.is_visible_in_tree() or caption_key(button.text) != caption_key(kitchen._word(caption)):
				continue
			if not await scroll_to(button):
				return false
			await click(button)
			return true
		await wait_s(.1)
	return verify(false, "missing action " + caption)

func scroll_to(button: Control) -> bool:
	var ancestor := button.get_parent()
	while ancestor and not ancestor is ScrollContainer:
		ancestor = ancestor.get_parent()
	var scroll := ancestor as ScrollContainer
	if scroll == null:
		return true
	for attempt in 9:
		var window := scroll.get_global_rect().grow(-6)
		var target := button.get_global_rect().get_center()
		if window.has_point(target):
			return true
		var cursor := point_at(scroll, Vector2(.72, .48))
		var motion := InputEventMouseMotion.new()
		motion.position = cursor
		motion.global_position = cursor
		Input.parse_input_event(motion)
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN if target.y > window.end.y else MOUSE_BUTTON_WHEEL_UP
		wheel.position = cursor
		wheel.global_position = cursor
		wheel.pressed = true
		Input.parse_input_event(wheel)
		await driver.process_frame
		var release := wheel.duplicate() as InputEventMouseButton
		release.pressed = false
		Input.parse_input_event(release)
		await wait_s(.11)
	return verify(false, "could not scroll to " + button.text)

func caption_key(text: String) -> String:
	# Navigation marks can be rendered as button icons.
	return text.replace("▶", "").replace("→", "").strip_edges()

func verify(ok: bool, description: String) -> bool:
	if ok:
		print("FILM_KITCHEN OK ", description)
	else:
		push_error("FILM_KITCHEN " + description)
	return ok

func step(id: String) -> void:
	print("FILM_KITCHEN ", id)

func wait_s(seconds: float) -> void:
	await driver.settle(seconds)
