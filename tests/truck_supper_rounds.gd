extends "res://tests/food_truck_first_dish_input.gd"
## Replay the complete first hot ticket through the real embedded kitchen.
## After the street setup, all gameplay changes come from pointer events.
const Geometry = preload("res://modules/restaurant/world/pan_geometry.gd")
var variant_id := 0
var game
var kitchen_view: Control
var w
var pan
var room
var report := {}
var stage_name := "street"
var frames_observed := 0
var stacked_contact := {}
var traveled := {}
var released := {}
var first_escape := {}
var entry := {}
var supports := []
var pan_shapes := []
var path_ticks := 0
var max_grip_lag := 0.0
var min_clearance := INF
var last_pointer := Vector2.ZERO
var busy_dish := false
var max_penetration := 0.0
var worst_contact := []
var recovery_ticks := 0
var under_water := 0
var water_misses := 0
var max_gap := 0.0
var english := false

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--round="): variant_id = arg.trim_prefix("--round=").to_int()
	english = "--english" in OS.get_cmdline_user_args()
	root.unfocusable = true
	root.mode = Window.MODE_WINDOWED
	root.content_scale_size = Vector2i(1600,900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size = Vector2i(960,540) if english else Vector2i(1280,720)
	host = Host.new()
	host.allow_display_changes = false
	root.add_child(host)
	host.size = Vector2(1600,900)
	host.preferences.values.language = "en" if english else "zh"
	host.core.save_path = out.path_join("round.json")
	host.core.new_game()
	var j = host.campaign.journey
	j.path = out.path_join("day.json")
	check(j.new_journey(), "new isolated save")
	j.state.intro_seen = true
	j.state.day = 1 + (variant_id % 5)
	j.state.minute = 780
	host.core.state.minute = 780
	host.core.state.location = "food_truck"
	host._world("food_truck")
	await pause(.8)
	host.walker.foot = Vector2(host._shop_fronts.food_truck.x,872)
	host._refresh_shop_fronts()
	await pause(.28)
	var entrance: Button = host._shop_fronts.food_truck.door
	await capture_pan("00-door")
	if not require(not entrance.disabled, "street door active"): finish(); return
	await click_root_control(entrance)
	await wait_for_truck_door()
	kitchen_view = host.modal
	if not check_entry_view(kitchen_view): finish(); return
	game = kitchen_view.kitchen
	w = game.world
	pan = w.pan
	room = game.truck_room
	await pause(.55)
	var projection: Transform2D = w.get_global_transform_with_canvas()
	report = {"round":variant_id, "en":english, "day":j.state.day, "view":str(projection), "ticks":Engine.physics_ticks_per_second}
	if not require(game.has_node("CounterProjection") and not projection.is_equal_approx(Transform2D.IDENTITY), "live overhead counter"): finish(); return
	var board_rect: Rect2 = w.cutting_board.rect()
	report["board"] = str(board_rect)
	if not require(board_rect == w._stations.chop and room.table.board == projection * board_rect and board_rect.size.y > 100, "visible board matches new cutting surface"):finish();return
	await capture_pan("01-counter")
	await press_control(kitchen_view, room.window_note)
	var order := game.modal_body.find_child("FirstWarmOrder",true,false) as Control
	if not require(is_instance_valid(order) and order.is_visible_in_tree(), "guest's warm order on the paper"): finish(); return
	await press_control(kitchen_view,order)
	if not require(game.session.first_dish_pending and game.session.current_customer.brief_kind == "comfort", "accepted a hot order"): finish(); return
	for node in w.get_children():
		if node.has_meta("pan_support"):
			for pad in node.get_children():
				if pad is CollisionShape2D and pad.shape is RectangleShape2D:
					supports.append(Rect2(pad.position-pad.shape.size*0.5,pad.shape.size))
	for shape in pan.rigid.get_children():
		if shape is CollisionShape2D and shape.shape is RectangleShape2D:
			pan_shapes.append(shape)
	if not require(pan_shapes.size() >= 7 and supports.size() >= 4,"all wall, foot and worktop contact surfaces in the test"):finish();return
	physics_frame.connect(sample_food)
	if not await prepare_carrot(): finish(); return
	if "--dry" not in OS.get_cmdline_user_args():
		if not await fill_and_return(): finish(); return
	if not await transfer_cut_batch(): finish(); return
	if not await add_mushroom(): finish(); return
	if not await cook(): finish(); return
	await serve()
	finish()

func require(value: bool, label: String) -> bool:
	check(value, label)
	if not value: print("STUCK ",stage_name," ",label)
	return value

func pause(seconds: float) -> void:
	await create_timer(seconds).timeout

func act(p: Vector2, kind: String) -> void:
	var v: Vector2 = w.get_global_transform_with_canvas() * p
	var pixel: Vector2 = kitchen_view.viewport.get_final_transform() * v
	if not Rect2(Vector2.ZERO, Vector2(kitchen_view.viewport.size)).has_point(pixel):
		check(false,"unreachable painted location at " + stage_name + " " + str(v))
	last_pointer = v
	await pointer(kitchen_view, v, kind)

func swipe(a: Vector2, b: Vector2, frames: int) -> void:
	for index in range(1, frames+1):
		await act(a.lerp(b, index/float(frames)),"move")

func tap(at: Vector2) -> void:
	for kind in ["move","down","up"]: await act(at,kind)
	await pause(.16)

func stage(label: String) -> void:
	stage_name = label
	print("ROUND ",variant_id," ", label, " ",Time.get_ticks_msec()," ",pan.offset, " water=", snappedf(pan.water_ml,.1), " dish=", game.session.dish.size())

# Separating axes for the real moving boxes (base, sloped walls and feet)
# against the four actual static supports, including the vertical edges.
func inspect_supports() -> void:
	for shape: CollisionShape2D in pan_shapes:
		var t: Transform2D = pan.rigid.transform * shape.transform
		var half: Vector2 = shape.shape.size * .5
		var extents := t.x.abs()*half.x + t.y.abs()*half.y
		for pad: Rect2 in supports:
			var offset: Vector2 = pad.get_center()-t.origin
			var span := pad.size*.5
			var overlaps := extents + span - offset.abs()
			if overlaps.y <= 0 or overlaps.x <= 0: continue
			var on_x := half.x + span.dot(t.x.abs()) - absf(offset.dot(t.x))
			var on_y := half.y + span.dot(t.y.abs()) - absf(offset.dot(t.y))
			var depth := minf(minf(overlaps.y,overlaps.x),minf(on_x,on_y))
			if depth > max_penetration:
				max_penetration = depth
				worst_contact = [stage_name,frames_observed,str(t.origin),str(pad)]

func sample_pan() -> void:
	if pan.recovering: recovery_ticks += 1
	if pan.active:
		path_ticks += 1
		max_grip_lag = maxf(max_grip_lag,pan.rigid.to_global(pan.grip.local_anchor).distance_to(pan.grip.target))
	inspect_supports()
	if pan.faucet_on and pan.under_tap():
		var hit: Vector2 = pan.local_point(pan.tap_impact())
		under_water += 1
		var r: Vector2 = (hit - Geometry.CENTER) / Geometry.RADIUS
		if r.length() > 1.001:
			water_misses += 1
		max_gap = maxf(max_gap, r.length())

func sample_food() -> void:
	if busy_dish or not is_instance_valid(w): return
	frames_observed += 1
	sample_pan()
	for food: RigidBody2D in w._foods.get_children():
		var id := food.get_instance_id()
		if not released.has(id) or not is_instance_valid(food) or food.is_queued_for_deletion(): continue
		var p: Vector2 = pan.local_point(food.position)
		if stage_name == "stir" and w._spatula.active and not pan.contains(food.position):
			if w._spatula._face_contacts.has(food.get_rid()) and pan.contains_food(food):
				stacked_contact[id] = true
		if not entry.has(id):
			entry[id] = {"flight_min_y":p.y, "start_tick":frames_observed,"fastest_up":0.0,"admissions":0,"registered":false}
		var flight: Dictionary = entry[id]
		var enrolled: bool = food.get_meta("enrolled",false)
		if enrolled and not flight.registered: flight.admissions += 1
		flight.registered = enrolled
		if not traveled.has(id):
			flight.flight_min_y = minf(flight.flight_min_y,p.y)
			flight.fastest_up = maxf(flight.fastest_up,pan.rigid.linear_velocity.y-food.linear_velocity.y)
			if not food.get_meta("enrolled",false) or not pan.contains_food(food): continue
			traveled[id] = {"x":[p.x,p.x],"y":[p.y,p.y],"first_tick":frames_observed,"max_side_speed":0.0}
		var stats: Dictionary = traveled[id]
		stats.x[0] = minf(stats.x[0],p.x)
		stats.x[1] = maxf(stats.x[1],p.x)
		stats.y[0] = minf(stats.y[0],p.y)
		stats.y[1] = maxf(stats.y[1],p.y)
		stats.max_side_speed = maxf(stats.max_side_speed, absf(food.linear_velocity.x - pan.rigid.linear_velocity.x))
		var side_drop := maxf((732-p.x)*33.0/37.0,(p.x-884)*33.0/41.0)
		var clearance := 599.0-maxf(side_drop,0)-p.y
		min_clearance = minf(min_clearance,clearance)
		if not first_escape.has(id) and (clearance < 0 or absf(p.x - Geometry.CENTER.x) > Geometry.RADIUS.x or p.y < 490.0 or not enrolled):
			first_escape[id] = [stage_name,frames_observed,str(p)]

func pickup(id: String) -> bool:
	await press_control(kitchen_view,room.fridge_entry)
	if not require(room.station == "fridge","open the ingredient cabinet"): return false
	var slot: Control = room.buttons.get(id)
	await capture_pan("02-fridge-"+id)
	if not require(is_instance_valid(slot) and slot.is_visible_in_tree(),"visible "+id):return false
	var portion := Vector2(.62,.60) if id=="carrot" else Vector2(.53,.57)
	if variant_id == 3 and id=="carrot":
		var p: Vector2 = slot.get_global_transform_with_canvas() * (slot.size * portion)
		for step in ["move", "down"]:await pointer(kitchen_view,p,step)
		await pointer(kitchen_view,p-Vector2(32,18),"move")
		await pause(.27)
		if not require(w._dragging and room.station=="room","hold through the cabinet transition"):return false
	else:
		await press_control(kitchen_view, slot, portion)
	print("PICK ",id," ",room.station, " held=",w._held)
	return require(is_instance_valid(w._held) and w._held.get_meta("id","")==id,"pick "+id)

func prepare_carrot() -> bool:
	stage("board")
	if not await pickup("carrot"): return false
	var food: RigidBody2D = w._held
	var board: Vector2 = w.cutting_board.rect().get_center() + (Vector2(-28, -5) if variant_id==4 else Vector2(50,10))
	await act(board-Vector2(0,80),"move")
	await pause(.15)
	await act(board,"move")
	await pause(.25)
	if variant_id==3:await act(board,"up")
	else:await tap(board)
	await pause(.6)
	await capture_pan("03-board")
	if not require(food.get_meta("on_board",false) and not is_instance_valid(w._held),"carrot rests on painted board"):return false
	stage("cut")
	var knife: Node2D = w._knife_visual
	var start: Vector2 = w.to_local(knife.to_global(knife.GRIP))
	await act(start,"move")
	await pause(.10)
	await act(start,"down")
	await pause(.18)
	if not require(w._knife_held,"grip the visible handle"):return false
	var aim: Vector2 = food.position + start - w.to_local(knife.to_global(knife.BLADE_MID))
	var travel := Vector2(0,68).rotated(knife.rotation)
	# On the left of the board the carrot can settle lengthwise along the
	# blade. Start and end beyond both edges, just as the visible guide does.
	if variant_id == 4:
		var axis := travel.normalized()
		var chord: PackedVector2Array = w._knife_chord(food, food.position - axis*160, food.position + axis*160)
		if not require(chord.size()==2,"both edges of the long cut are visible"): return false
		var back := food.position.distance_to(chord[0])
		var front := food.position.distance_to(chord[1])
		travel = axis * maxf(travel.length(),maxf(back,front)+5.0)
		report["blade_travel"] = {"back":back, "front":front, "reach":travel.length()}
		print("BLADE ",report["blade_travel"])
	var weight := food.mass
	await swipe(start,aim-travel,12)
	await swipe(aim-travel,aim+travel,10)
	await act(aim+travel,"up")
	await pause(.45)
	await capture_pan("04-cut")
	var wood: Rect2 = room.table.painted_board
	var placed := true
	var rest: Transform2D = knife.get_global_transform_with_canvas()
	var grip: Vector2 = w.to_local(knife.to_global(knife.GRIP))
	for pixel: Vector2 in knife.rest_outline():
		if not wood.has_point(rest*pixel): placed = false
	check(placed,"the handle as well as the blade rests on the original wooden plank")
	check(not Geometry.painted_at(pan.local_point(grip)), "a resting grip never straddles the burner")
	report["knife"] = {"wood":str(wood),"grip":str(grip),"all_on_wood":placed}
	var total := 0.0
	var count := 0
	for piece: RigidBody2D in w._foods.get_children():
		if piece.get_meta("cut",false):
			count += 1
			total += piece.mass
	print("CUT ", count, " ", total, " of ",weight)
	return require(count >= 2 and absf(weight-total)<.0001,"cut all the way through, preserving mass")

func transfer_pan(to_sink: bool) -> bool:
	max_grip_lag = 0.0
	path_ticks = 0
	var grip: Vector2 = pan.point(Vector2(1042 if variant_id==1 else 1000,580))
	var end_center: Vector2 = pan.PIVOT + (pan.sink_offset() if to_sink else pan.home_offset())
	var aim: Vector2 = grip + end_center - pan.rigid.position
	if variant_id == 1: aim.x += 35 if to_sink else -40
	await act(grip,"move")
	await act(grip,"down")
	if not require(pan.active and not w.lid.active and room.station=="room", "catch handle only at "+str(grip)): return false
	var lift := Vector2(0,98)
	if variant_id == 1:
		await swipe(grip,aim,9)
	else:
		await swipe(grip,grip-lift,14)
		await swipe(grip-lift,aim-lift,32)
		await capture_pan("05-sink-air" if to_sink else "08-stove-air")
		await swipe(aim-lift,aim,14)
	var gap_at_up: float = pan.rigid.position.distance_to(end_center)
	var drop := Time.get_ticks_msec()
	await act(aim,"up")
	var ticks := 0
	var steady := 0
	while ticks < 400 and steady < 8:
		await physics_frame
		ticks += 1
		var seated: bool = pan.under_tap() and not pan.placing and not pan.falling if to_sink else pan.on_stove()
		steady = steady+1 if seated else 0
	if not require(steady==8,"pan stays on support across successive frames"): return false
	ticks -= 8
	print("SETDOWN ",to_sink," ",pan.offset," ",pan.angle," ticks=",ticks," at=",aim," active=",pan.active)
	report[stage_name+"-setdown"] = {"ticks":ticks, "grip_ticks":path_ticks,"peak_lag":max_grip_lag, "game_ms":1000.0*ticks/Engine.physics_ticks_per_second,"gap_at_release":gap_at_up, "wall_ms":Time.get_ticks_msec()-drop,"offset":str(pan.offset),"angle":pan.angle}
	if stage_name in ["stove","faucet"]:
		check(ticks < Engine.physics_ticks_per_second * (1.25 if variant_id == 1 else .65), "light pan settles promptly after release")
	else:
		check(ticks < Engine.physics_ticks_per_second * 1.1, "a full transfer finishes without a long wait")
		check(gap_at_up < absi(int(pan.home_offset().x - pan.sink_offset().x)) * .8, "loaded pan follows before release")
	await capture_pan(("06-sink" if to_sink else "09-stove") + ("-loaded" if stage_name.begins_with("loaded-") else ""))
	if not require(not pan.active and not pan.placing and not pan.falling and (pan.under_tap() if to_sink else pan.on_stove()),"pan landed on intended support"):return false
	await pause(.18)
	return true

func rinse_tools() -> bool:
	# First rinse at the tap. Then put each tool back by hand, leaving the basin free.
	var stream: Vector2 = pan.faucet_art.outlet() + Vector2(0,29)
	for tool in [w.cloth,w.sponge]:
		var start: Vector2 = tool.position
		await act(start,"move")
		await act(start,"down")
		if not require(tool.active and not pan.active and not pan.faucet_dragging, "pick up the intended cleaning tool"):return false
		await swipe(start,stream,12)
		await pause(.18)
		if not require(tool.position.distance_to(stream)<2.0,"tool reaches stream"):return false
		await swipe(stream,start,13)
		await act(start,"up")
		if not require(not tool.active and tool.position.distance_to(start) < 2.0,"tool returns to dry strip"):return false
	await capture_pan("05-rinsed")
	return require(w.cloth.wetness > 0 and pan.faucet_on, "rinsing the cloth leaves the tap open")

func fill_and_return() -> bool:
	stage("faucet")
	var faucet: Vector2 = pan.faucet_art.TAP_LEFT if variant_id%2==0 else pan.faucet_art.TAP_RIGHT
	if variant_id != 2:
		await tap(faucet)
		if not require(pan.faucet_on,"open tap"):return false
	if variant_id==0 and not await rinse_tools():return false
	if not await transfer_pan(true):return false
	if variant_id == 2:await tap(faucet)
	stage("water")
	for tool in [w.sponge,w.cloth]:
		check(tool.z_index < pan.pan_back.z_index and not pan.contains(tool.position),"cleaning tools stay clear of the pan")
		check(not Geometry.painted_at(pan.local_point(tool.position)), "cleaning tools remain visible when the sink is occupied")
	# Pause the stream once in a real soup order. Test the short-fill hint,
	# the actual handle and water retention without editing the world state.
	if variant_id==4 and pan.faucet_on and pan.water_ml<40.0:
		await tap(faucet)
		if not require(not pan.faucet_on, "close the tap early"):return false
		report["short_fill"] = pan.water_ml
		if pan.water_ml>0 and pan.water_ml<70.0:
			check(("splash" if english else "一点水") in game._first_dish_step(), "an interrupted trickle is not a full pot")
	if not pan.faucet_on:
		report["resume_ml"] = pan.water_ml
		await tap(faucet)
		if not require(pan.faucet_on and pan.water_ml>=report["resume_ml"],"reopen at the same tap without losing the first water"):return false
	for tick in 400:
		if pan.water_ml >= 115.0: break
		await physics_frame
	var hit: Vector2 = pan.tap_impact()
	var local: Vector2 = pan.local_point(hit)
	report["water_ml"] = pan.water_ml
	report["water_tip"] = game.hint_label.text
	check(not game.hint_label.text.contains("可以装盘") and not game.hint_label.text.to_lower().contains("ready to serve"),"a pan of water is not a finished meal")
	report["impact"] = str(local)
	report["open_at_sample"] = pan.faucet_on
	await capture_pan("07-water")
	var frame: Transform2D = w.get_global_transform_with_canvas()
	var front: Vector2 = frame*pan.point(Geometry.CENTER+Vector2.DOWN*Geometry.RADIUS.y)
	var edge: float = (frame*pan.faucet_art.BASIN_RECT.end).y
	var bottom: Vector2 = frame*pan.point(Vector2(810,668))
	check(front.y<edge and bottom.y>edge,"the sink hides the lower wall, never the opening")
	check(game.instruction_bar.position.y>edge and room.table._apron.is_visible_in_tree(), "front bevel clears the instruction strip")
	check(hit.y>pan.faucet_art.outlet().y+7.0,"the stream has visible clearance below the spout")
	for valve: Vector2 in [pan.faucet_art.TAP_LEFT,pan.faucet_art.TAP_RIGHT]:
		check(pan.faucet_art.hits_handle(valve) and not pan.contains(valve+Vector2.DOWN*11.0),"the painted valve clears the back rim even at its base")
	check(not pan.faucet_art.hits_handle(hit),"the stream landing in the skillet does not turn the tap")
	report["sink"] = {"rim_y":front.y,"edge_y":edge,"base_y":bottom.y,"stream":hit.y-pan.faucet_art.outlet().y}
	if not require(pan.water_ml>=100 and hit.is_finite() and local.y<Geometry.front_y(local.x),"water stays behind the near rim"):return false
	await tap(faucet)
	if not require(not pan.faucet_on,"tap closes while the pan sits below"): return false
	stage("stove")
	if not await transfer_pan(false):return false
	report["retained_ml"] = pan.water_ml
	for piece in w._foods.get_children():
		check(piece.get_meta("on_board",false), "moving the pot left the cut pieces on the board")
	return require(pan.water_ml>0 and pan.on_stove(),"water on the burner without reset")

func transfer_cut_batch() -> bool:
	stage("cut-pan")
	var pickup_at := Vector2.INF
	var min_radius := INF
	for piece: RigidBody2D in w._foods.get_children():
		for dx in range(-18,19,3):
			for dy in range(-18,19,3):
				var d := Vector2(dx,dy)
				var p := piece.position + d
				if d.length() < min_radius and w.food_hit(piece,p) and w._food_at(p) == piece:
					min_radius = d.length()
					pickup_at = p
	if not require(pickup_at.is_finite(),"cut food reachable on board"):return false
	var target: Vector2 = pan.point([Geometry.CENTER,Vector2(690,580),Vector2(929,582),Vector2(810,624),Vector2(707,565)][variant_id])
	await act(pickup_at,"move")
	await act(pickup_at,"down")
	await swipe(pickup_at,pickup_at+Vector2(0,-18),3)
	if not require(is_instance_valid(w._held) and w._drag_group.size()==w._foods.get_child_count()-1, "pick up cut batch by a slice"): return false
	if variant_id == 0:
		var lifted := pickup_at-Vector2(0,150)
		var over: Vector2 = pan.point(Vector2(810,500))
		await swipe(pickup_at-Vector2(0,18),lifted,19)
		await swipe(lifted,over,37)
		await swipe(over,target,20)
	else:
		await swipe(pickup_at-Vector2(0,18),target,7 if variant_id==1 else 18)
	for part in w._foods.get_children():
		released[part.get_instance_id()] = "carrot"
	await act(target,"up")
	return await settled("10-carrot")

func settled(label: String) -> bool:
	var held_ticks := 0
	var elapsed := 0
	for tick in 360:
		if is_instance_valid(w._held):
			held_ticks += 1
			if tick in [60, 120, 200]:
				print("DROP ",label," ticks=",held_ticks," pos=",pan.local_point(w._held.position),
					" target=",pan.local_point(w._pan_release_center())," velocity=",w._held.linear_velocity,
					" contacts=",w._held.get_contact_count()," supported=",w._on_top_of_pan_food(w._held,true))
		elif game.session.dish.size() == released.size():break
		await physics_frame
		elapsed += 1
	await pause(.65)
	var positions := []
	var contained := 0
	for part in w._foods.get_children():
		positions.append(str(pan.local_point(part.position)))
		if pan.contains_food(part) and part.get_meta("enrolled",false):
			contained += 1
			if not pan.contains(part.position):
				var supported := false
				for lower in part.get_colliding_bodies():
					if lower.get_parent()==w._foods and lower.get_meta("enrolled",false) and pan.contains(lower.position) and lower.position.y>part.position.y:
						supported = true
				check(supported,"food crossing the lip is physically supported inside the pan")
	report[label] = {"hand_ticks":held_ticks, "entry_ticks":elapsed,"landed":contained, "points":positions}
	print("LAND ",label," ",report[label])
	await capture_pan(label)
	check(held_ticks < Engine.physics_ticks_per_second, "no stalled grip")
	return require(not is_instance_valid(w._held) and contained==released.size() and game.session.dish.size()==contained, "every piece stays inside after " + label)

func add_mushroom() -> bool:
	stage("second-pan")
	if not await pickup("mushroom"):return false
	released[w._held.get_instance_id()] = "mushroom"
	var opening: Vector2 = pan.point([Vector2(835,574),Vector2(810,624),Vector2(707,565),Vector2(929,582),Geometry.CENTER][variant_id])
	if variant_id!=1:
		var above := opening - Vector2(0,92)
		await act(above,"move")
		await pause(.28)
		await swipe(above,opening,15)
	await tap(opening)
	if not await settled("11-second"):return false
	if variant_id == 4:
		stage("loaded-to-sink")
		if not await transfer_pan(true):return false
		stage("loaded-return")
		if not await transfer_pan(false):return false
		if not await settled("11-return"):return false
	return true

func dial(index: int) -> void:
	var knob = game._stove_knob
	var p: Vector2 = knob.get_global_transform_with_canvas() * (knob.CENTER + Vector2.UP.rotated(knob.DETENTS[index]) * 32.0)
	for kind in ["move","down","up"]: await pointer(kitchen_view,p,kind)
	await pause(.22)

func stir() -> bool:
	stage("stir")
	var before_stroke: Dictionary = {}
	for piece in w._foods.get_children():
		before_stroke[piece.get_instance_id()] = float(piece.get_meta("thermal",{}).get("stir_work",0))
	var spatula = w._spatula
	var start := Vector2.INF
	for x in range(-33,22,3):
		var point: Vector2 = w.to_local(spatula.to_global(Vector2(x,0)))
		if spatula.can_pick(point):
			start = point
			break
	if not require(start.is_finite(), "exposed tool in the utensil cup"):return false
	await act(start,"move")
	await act(start,"down")
	if not require(spatula.active,"pick up the spatula by its visible face"):return false
	var above: Vector2 = pan.point(Vector2(810,478))
	var up := Vector2(start.x, maxf(435.0,start.y-92))
	await swipe(start,up,16)
	await swipe(up,above,46)
	await pause(.22)
	var hand := above
	for i in 3:
		var piece = w._foods.get_child(i%w._foods.get_child_count())
		var arm: Vector2 = spatula.to_global(spatula.grip.local_anchor)-spatula.global_position
		var dir := 1.0 if piece.position.x<pan.point(Geometry.CENTER).x else -1.0
		var left: Vector2 = piece.position + arm - Vector2(27*dir,-1)
		var right: Vector2 = piece.position + arm + Vector2(30*dir,-7)
		await swipe(hand,left,22)
		await swipe(left,right,25)
		hand=right
	await capture_pan("12-stir")
	var mouth: Vector2 = spatula.cup_mouth().get_center()
	await swipe(hand,hand-Vector2(0,104),27)
	await swipe(hand-Vector2(0,104),mouth-Vector2(0,100),46)
	await swipe(mouth-Vector2(0,100),mouth,24)
	await act(mouth,"up")
	await pause(.95)
	var contacts := 0
	var stacked_stirred := 0
	for piece in w._foods.get_children():
		var id: int = piece.get_instance_id()
		if float(piece.get_meta("thermal",{}).get("stir_work",0))>before_stroke[id]:
			contacts+=1
			if stacked_contact.has(id): stacked_stirred+=1
	report["stacked_touched"]=stacked_contact.size()
	report["stacked_stirred"]=stacked_stirred
	if "--stack-contact" in OS.get_cmdline_user_args():
		check(stacked_stirred>0,"the blade touched a supported slice above the pan centre sensor and stirred it")
	report["stirred"]=contacts
	return require(contacts>0 and not spatula.active,"actual food contact then release utensil")

func inspect_surface(lens, label: String) -> void:
	var farthest := 0.0
	var visible := true
	var direction := true
	var overlaps := 0
	var seen := []
	for record in lens.pieces.values():
		var ink: PackedVector2Array = record.surface
		var side: Vector2 = pan.local_point(record.body.position)-Geometry.CENTER
		if side.x * (record.art.position.x-lens.CENTER.x)<-.01: direction=false
		for point in ink:
			farthest = maxf(farthest,point.distance_to(lens.CENTER))
		if ink.size()<4 or not record.art.is_visible_in_tree(): visible=false
		for earlier in seen:
			if not Geometry2D.intersect_polygons(earlier,ink).is_empty(): overlaps+=1
		seen.append(ink)
	check(farthest<lens.RIM and visible and seen.size()==released.size(),label+" entire painted batch inside the near rim")
	check(direction,label+" close view keeps left and right in the same order")
	report[label] = {"pieces":seen.size(),"overlaps":overlaps,"clearance":lens.RIM-farthest}

func inspect_pan() -> bool:
	var lens = game.pan_closeup
	var pan_id: int = pan.rigid.get_instance_id()
	var before: int = game.session.dish.size()
	var wall: Vector2 = pan.point(Vector2(810,646))
	for kind in ["move","down","up"]: await act(wall,kind)
	await pause(.37)
	if not require(lens.visible and w.simulation_running and not w.controls_enabled,"click the pan wall after releasing the last ingredient"): return false
	check(lens.pieces.size()==released.size(),"same physical pieces in closeup")
	check(not game.session.heating,"looking at the pan never changes the heat")
	await capture_pan("11-near-raw")
	inspect_surface(lens,"raw_surface")
	var edge := PackedVector2Array([Vector2(300,0),Vector2(330,0),Vector2(310,40)])
	check(Geometry2D.intersect_polygons(edge,lens._blade_sweep(Vector2.ZERO,Vector2(100,0))).is_empty(),"an empty pass cannot touch a distant ingredient")
	check(not Geometry2D.intersect_polygons(edge,lens._blade_sweep(Vector2(100,10),Vector2(460,10))).is_empty(),"a fast pass across the edge still makes contact")
	for raw in lens.pieces.values():
		check(preload("res://modules/restaurant/assets/cooking_appearance.gd").juice_amount(raw.body.get_meta("definition"),raw.art.thermal) < .05,"cold ingredients have no released film")
	var dial_point: Vector2 = lens.knob.get_global_transform_with_canvas()*(lens.knob.CENTER+Vector2.UP.rotated(lens.knob.DETENTS[2])*32.0)
	for kind in ["move","down","up"]: await pointer(kitchen_view,dial_point,kind)
	await pause(.3)
	if not require(game.session.heating and game.session.heat_level=="medium","closeup uses the actual heat detents"): return false
	if not lens.pieces.is_empty():
		var part = lens.pieces.values()[0]
		var p: Vector2=part.art.position
		var previous: float=part.body.get_meta("thermal",{}).get("stir_work",0.0)
		await pointer(kitchen_view,p-Vector2(42,0),"down")
		if variant_id != 2:
			for i in 15: await pointer(kitchen_view,p+Vector2(6*i-42,7*sin(i*.22)),"move")
		await capture_pan("11-near-stir")
		await pointer(kitchen_view,p+Vector2(42,0),"up")
		check(part.body.get_meta("thermal",{}).get("stir_work",0.0)>previous,"sweep stirs a real piece")
	await pause(.3)
	var key := InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_ESCAPE
	root.push_input(key)
	await pause(.42)
	return require(not lens.visible and w.controls_enabled and pan.rigid.get_instance_id()==pan_id and game.session.heating and game.session.dish.size()==before,"Esc returns to the same live heat and batch")

func cook() -> bool:
	stage("heat")
	if not await inspect_pan(): return false
	if not require(game.session.heating and game.session.heat_level=="medium","dial under the painted stove"): return false
	await capture_pan("12-heat")
	if variant_id in [1,2,3,4] and not await stir():return false
	var elapsed := 0.0
	while elapsed < 72:
		# Carrots are allowed raw. To inspect a cooked slice, wait for heat
		# to reach its own core as well as satisfying the order evaluator.
		var through: bool = game.session.dish.all(func(item): return item.get("thermal",{}).get("cooked",0.0)>=.99)
		if int(game.session.plate().raw_count)==0 and elapsed>=2.0 and through:break
		await pause(.5)
		elapsed += .5
		if fmod(elapsed,10.0)==0: print("HEAT ",elapsed," ",game.session.plate().raw_count," ",pan.water_ml)
	report["heat_seconds"] = elapsed
	if game.session.heating:
		for kind in ["move","down","up"]: await act(pan.point(Vector2(810,646)),kind)
		await pause(.4)
		if not require(game.pan_closeup.visible,"reopen closeup to see cooked meal"): return false
		await capture_pan("12-near-cooked")
		inspect_surface(game.pan_closeup,"cooked_surface")
		for record in game.pan_closeup.pieces.values():
			var def: Dictionary=record.body.get_meta("definition")
			var actual: Vector2=record.body.get_meta("thermal_shape",Vector2.ONE)
			var expected: Vector2=preload("res://modules/restaurant/domain/food_thermal.gd").shape(record.art.thermal,def)
			print("COOKED ",def.id," dose=",record.art.thermal.cooked," collision=",actual," expected=",expected)
			check(record.art.thermal.cooked>=.99 and actual.y<.98 and actual.distance_to(expected)<.026,"cooked art and collision both change")
			if str(def.id) in ["mushroom", "carrot", "zucchini"]:
				var film := preload("res://modules/restaurant/assets/cooking_appearance.gd").juice_amount(def, record.art.thermal)
				check(film > .05, "the same cooked piece gains surface moisture")
		await press_control(kitchen_view,game.pan_closeup.back)
		await pause(.3)
	await dial(0)
	await capture_pan("13-cooked")
	if not require(not game.session.heating and int(game.session.plate().raw_count)==0, "cooked and dial off"): return false
	var finished := 0
	for piece in w._foods.get_children():
		if released.has(piece.get_instance_id()) and pan.contains_food(piece) and piece.get_meta("enrolled",false): finished+=1
	print("READY ", finished," heat_seconds=",elapsed," escapes=",first_escape)
	check(first_escape.is_empty(), "no registered piece crosses the side or bottom of the pan")
	return require(finished==released.size() and traveled.size()==finished and game.session.dish.size()==finished,"all the same pieces still present")

func serve() -> void:
	stage("plate")
	busy_dish = true
	await tap(w.plate.center)
	await pause(.45)
	if not require(game._modal_kind=="plating" and game.modal.visible, "click painted dish"):return
	var all_button: Control = game.modal_body.find_child("PlateAll",true,false)
	if not require(is_instance_valid(all_button),"plate cooked food"):return
	if "--quick-plate" in OS.get_cmdline_user_args():
		var fast: Button = game.modal_body.find_child("PlateServe",true,false)
		check(fast.text==game._word("直接装盘出餐") and not w.plated,"one-action route starts with the empty dish")
		await press_control(kitchen_view,fast)
		await pause(.78)
		await capture_pan("15-served")
		check(game.session.served==1 and game._modal_kind=="dish_showcase","one action plates, photographs and serves")
		return
	if variant_id in [0,3]:
		if not await hit_action(kitchen_view,"汤碗"):return
		if not await hit_action(kitchen_view,"从锅盛汤（100 ml）"):return
		report["broth_ml"]=game.session.presentation.get("broth_ml",0.0)
		check(float(report.broth_ml)>0.0 and game.session.presentation.vessel=="bowl","ladle from this batch into a bowl")
	await press_control(kitchen_view, all_button)
	if not await move_food_on_plate(): return
	await capture_pan("14-plate")
	var served_count := 0
	for item in w._foods.get_children():
		if released.has(item.get_instance_id()) and item.get_meta("plated",false):served_count+=1
	report["on_plate"] = served_count
	if not require(served_count==released.size() and game.session.plate().unique_count==2,"all original pieces on the serving dish"):return
	if variant_id==2:
		if not await hit_action(kitchen_view,"完成摆盘，回厨房"):return
		await press_control(kitchen_view,game._serve_action)
		if not require(game.session.served==0 and game._modal_kind=="plating","reopen the plate without serving twice"):return
	var serve_button: Control = game.modal_body.find_child("PlateServe",true,false)
	if not require(is_instance_valid(serve_button),"serve the dish"):return
	await press_control(kitchen_view, serve_button)
	await pause(.78)
	await capture_pan("15-served")
	if not require(game.session.served==1 and game._modal_kind=="dish_showcase","meal handed over once"):return
	report["review"] = str(game._pending_serve_result.get("feedback",""))
	report["score"] = game._pending_serve_result.get("score",0)
	if not await hit_action(kitchen_view,"看看客人的反馈  ▶"):return
	await pause(.6)
	await capture_pan("16-guest")
	check(is_instance_valid(game.modal.get_node_or_null("GuestConversation")),"guest reacts to meal")

func move_food_on_plate() -> bool:
	var plate: Control = game._plating_canvas
	if not require(plate._visuals.size()>0 and plate._ceramic_rect().size.x>704.0,"the close shot fills the left work surface"): return false
	var sorted: Array = plate._visuals.values()
	sorted.sort_custom(func(a,b):return a.art.get_index()>b.art.get_index())
	var top: Dictionary = sorted.front()
	var body: RigidBody2D = top.body
	var start: Vector2 = top.art.position
	var hull: PackedVector2Array = top.outline
	var press := exposed_face(top, hull)
	if not require(press.is_finite(),"the painted top piece has a reachable face"): return false
	var pose := body.position
	var projection := plate.get_global_transform_with_canvas()
	var edge: Vector2 = plate.center()+Vector2(.96,-.60)*plate.radius()
	await pointer(kitchen_view,projection*press,"down")
	if not require(plate.dragging and plate.selected==body,"pointer selects the visible top piece"): return false
	await pointer(kitchen_view,projection*edge,"move")
	check(body.position.is_equal_approx(pose) and top.art.position.distance_to(start)>8.0,"held preview moves without writing to the physical plate")
	var cancel := InputEventMouseButton.new()
	cancel.button_index=MOUSE_BUTTON_RIGHT
	cancel.pressed=true
	cancel.position=projection*edge
	kitchen_view.viewport.push_input(cancel,true)
	await pointer(kitchen_view,projection*edge,"up")
	check(not plate.dragging and body.position.is_equal_approx(pose) and top.art.position.is_equal_approx(start),"right-click restores the held piece")
	await pointer(kitchen_view,projection*press,"down")
	await pointer(kitchen_view,projection*edge,"move")
	await pointer(kitchen_view,projection*edge,"up")
	await pause(.1)
	var destination: Vector2 = top.art.position
	check(not plate.dragging and not body.position.is_equal_approx(pose) and body.freeze,"release commits a single stable resting location")
	for p: Vector2 in hull:
		check(((top.art.transform*p-plate.center())/plate.radius()).length() <= .98,"the full visible cut stays inside the plate")
	await pause(.20)
	return require(top.art.position.is_equal_approx(destination),"plate does not shift on the next physics frames")

func exposed_face(record: Dictionary, hull: PackedVector2Array) -> Vector2:
	var source: Node2D = record.body.get_node_or_null("FoodArt")
	if source == null: return Vector2.INF
	var bounds := Rect2(hull[0], Vector2.ZERO)
	for vertex in hull: bounds = bounds.expand(vertex)
	for ring in [0.0,.12,.24,.36]:
		for direction in 12:
			var local: Vector2 = bounds.get_center()+Vector2.from_angle(direction*TAU/12)*bounds.size*ring
			if w.food_hit(record.body,w.to_local(source.to_global(local))): return record.art.transform*local
	return Vector2.INF

func finish() -> void:
	if physics_frame.is_connected(sample_food):
		physics_frame.disconnect(sample_food)
		check(recovery_ticks==0, "no automatic return or loss of control")
		check(max_penetration < 1.5, "pan floor stays above the platform")
		if "--dry" in OS.get_cmdline_user_args():
			check(under_water==0 and pan.water_ml==0,"the dry meal never added water")
		else:
			check(water_misses==0 and under_water>0, "tap impact remains within the projected rim")
	report["arrivals"] = entry
	for key in entry:check(entry[key].admissions==1,"one addition for each physical piece")
	report["support"] = {"lowest_clearance":min_clearance if min_clearance < INF else null,"depth":max_penetration, "worst":worst_contact, "auto_reset_ticks":recovery_ticks, "pour_ticks":under_water, "pour_misses":water_misses, "max_pour_radius":max_gap}
	report.merge({"checks":checks,"failures":failures,"last_stage":stage_name,"ticks_watched":frames_observed,"tracked":traveled,"escapes":first_escape})
	var file := FileAccess.open(out.path_join("round.json.report"),FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	file.close()
	print("SUPPER ",JSON.stringify(report))
	# Use the same close path as a player leaving after service. Quitting
	# the tree immediately bypasses the kitchen's audio retirement hook.
	if failures.is_empty() and is_instance_valid(host):
		host._close_window_after_save.call_deferred()
	else:
		if is_instance_valid(host):host.sound.shutdown()
		quit(1)
