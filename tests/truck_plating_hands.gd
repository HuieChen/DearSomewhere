extends "res://tests/truck_supper_rounds.gd"
## Quick controls repro or the full order, with the same events sent through the embedded kitchen.

func run() -> void:
	if "--full-plate" in OS.get_cmdline_user_args():
		await super.run()
		return
	english = "--english" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--round="): variant_id = int(arg.trim_prefix("--round="))
	root.unfocusable = true
	root.content_scale_size = Vector2i(1600,900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size = Vector2i(960,540) if english else Vector2i(1280,720)
	if "--wide-plate" in OS.get_cmdline_user_args(): root.size = Vector2i(1920,1080)
	host = Host.new()
	host.allow_display_changes = false
	root.add_child(host)
	host.size = Vector2(1600,900)
	host.preferences.values.language = "en" if english else "zh"
	host.core.save_path = out.path_join("counter.json")
	host.core.new_game()
	var journey = host.campaign.journey
	journey.path = out.path_join("day.json")
	check(journey.new_journey(),"isolated journey")
	journey.state.intro_seen = true
	journey.state.day = 1 + variant_id % 5
	journey.state.minute = 780
	host.core.state.minute = 780
	host.core.state.location = "food_truck"
	host._world("food_truck")
	await pause(.65)
	host.walker.foot = Vector2(host._shop_fronts.food_truck.x,872)
	host._refresh_shop_fronts()
	await pause(.28)
	await click_root_control(host._shop_fronts.food_truck.door)
	await wait_for_truck_door()
	kitchen_view = host.modal
	if not check_entry_view(kitchen_view): finish(); return
	game = kitchen_view.kitchen
	w = game.world
	pan = w.pan
	room = game.truck_room
	await pause(.5)
	report = {"day":journey.state.day,"en":english,"setup":"two whole foods and one bottle"}
	if "--portion-size" in OS.get_cmdline_user_args():
		await board_size()
		finish()
		return
	if "--board-click" in OS.get_cmdline_user_args():
		await board_click()
		finish()
		return
	# Only this short test supplies ingredients. The --full-plate path cooks a real order.
	for id in ["carrot","mushroom"]:
		if not require(w.spawn_ingredient(game._definition(id)),"spawn "+id): finish(); return
		w.drop_into_pan()
		await pause(1.1)
	if not require(game.session.dish.size()==2,"both ingredients enter the pan"): finish(); return
	var sauce := "mustard" if english else "ketchup"
	if not require(w.spawn_ingredient(game._definition(sauce)),"take bottle"): finish(); return
	var bottle: RigidBody2D = w._held
	if english:
		for spice: String in ["salt","oil","mustard"]:
			var translated: String = game._word("调料已拿到锅边。"+w.ingredient_operation_hint(game._definition(spice)))
			check((translated.to_ascii_buffer().get_string_from_ascii()==translated and translated.contains("Esc")),"English bottle hint "+spice)
	w.drop_held(false,false)
	game._show_plating()
	await pause(.38)
	var revision: int = game._plating_revision
	var all_food := game.modal_body.find_child("PlateAll",true,false) as Button
	await press_control(kitchen_view,all_food)
	check(game._plating_revision==revision+1,"one batch is one edit")
	await exercise_plate()
	if not game.modal.visible:
		game._show_plating()
		await pause(.4)
	var condiment := "盘面调味" if game.modal_body.find_child("PlateSeasoningRack",true,false) else "成品淋酱"
	if await hit_action(kitchen_view,condiment):
		await exercise_bottle(bottle)
	finish()

func move_food_on_plate() -> bool:
	var initial: Dictionary = {}
	var plate = game._plating_canvas
	for id in plate._visuals:
		initial[id] = plate._visuals[id].art.position
	await exercise_plate()
	if not game.modal.visible or not await super.move_food_on_plate(): return false
	# The edge gesture deliberately stacks pieces. Pick them apart again
	# by the exposed paint before handing the plate to the guest.
	await capture_pan("rim-drag")
	var projection: Transform2D = plate.get_global_transform_with_canvas()
	var pieces: Array = plate._visuals.values()
	pieces.sort_custom(func(a,b):return a.art.get_index()>b.art.get_index())
	for item in pieces:
		var delta: Vector2 = initial[item.body.get_instance_id()]-item.art.position
		if delta.length()<=4:continue
		var grasp := _reachable_face(item,plate)
		if not require(grasp.is_finite(),"visible handle remains after a deliberate stack"):return false
		await pointer(kitchen_view,projection*grasp,"down")
		if not require(plate.dragging and plate.selected==item.body,"grip one piece after overlap"):return false
		await pointer(kitchen_view,projection*(grasp+delta),"move")
		await pointer(kitchen_view,projection*(grasp+delta),"up")
		await pause(.12)
		check(item.art.position.distance_to(initial[item.body.get_instance_id()])<2,"hand returns the piece before service")
	return true

func _reachable_face(item: Dictionary, plate: Control) -> Vector2:
	var vertices: PackedVector2Array = item.art.transform*item.outline
	var area := Rect2(vertices[0],Vector2.ZERO)
	for p in vertices:area=area.expand(p)
	for y in range(1,12):
		for x in range(1,12):
			var at := area.position+area.size*Vector2(x,y)/12.0
			if not _ink_at(item,at):continue
			var clear := true
			for other in plate._visuals.values():
				if other.art.get_index()>item.art.get_index() and _ink_at(other,at):
					clear=false
					break
			if clear:return at
	return Vector2.INF

func _ink_at(item: Dictionary, at: Vector2) -> bool:
	var art: Node2D = item.body.get_node("FoodArt")
	return w.food_hit(item.body,w.to_local(art.to_global(item.art.transform.affine_inverse()*at)))

func escape() -> void:
	for down: bool in [true,false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.physical_keycode = KEY_ESCAPE
		key.pressed = down
		root.push_input(key,true)
		await process_frame
	await pause(.08)

func right_click(at: Vector2) -> void:
	for down: bool in [true,false]:
		var button := InputEventMouseButton.new()
		button.position = at
		button.global_position = at
		button.button_index = MOUSE_BUTTON_RIGHT
		button.button_mask = MOUSE_BUTTON_MASK_LEFT | (MOUSE_BUTTON_MASK_RIGHT if down else 0)
		button.pressed = down
		kitchen_view.viewport.push_input(button,true)
		await process_frame

func exercise_plate() -> void:
	var plate = game._plating_canvas
	var foods: Array = plate._visuals.values()
	if not require(foods.size()>=2,"multiple plated ingredients"): return
	foods.sort_custom(func(a,b): return a.art.get_index()>b.art.get_index())
	var top: Dictionary = foods.front()
	var bottom: Dictionary = foods.back()
	var original: Vector2 = top.body.position
	var start: Vector2 = top.art.position
	var revision: int = game._plating_revision
	var projection: Transform2D = plate.get_global_transform_with_canvas()
	var footprint_list: Array[Rect2] = []
	var worst := 0.0
	for item in foods:
		var outline: PackedVector2Array = item.outline
		var bounds := Rect2(item.art.transform*outline[0],Vector2.ZERO)
		for vertex in outline:
			var tip: Vector2 = item.art.transform*vertex
			bounds = bounds.expand(tip)
			check(((tip-plate.center())/plate.radius()).length()<=.98,"automatic arrangement fits on the ceramic")
		for other in footprint_list:
			worst = maxf(worst,bounds.intersection(other).get_area()/maxf(1.0,minf(bounds.get_area(),other.get_area())))
		footprint_list.append(bounds)
	report["footprints"] = str(footprint_list)
	report["largest_pair_overlap"] = worst
	check(worst < .18,"each serving has a visible place on the plate")
	await capture_pan("plate-start")
	var press := exposed_face(top,top.outline)
	if not require(press.is_finite(),"top ingredient has an opaque handle"): return
	var crossing: Vector2 = bottom.art.position + (press-start) + Vector2(0,-12)
	var target: Vector2 = plate.center()+Vector2(.45,-.47)*plate.radius()
	await pointer(kitchen_view,projection*press,"down")
	if not require(plate.dragging and plate.selected==top.body,"slide the visible ingredient"): return
	await pointer(kitchen_view,projection*crossing,"move")
	check(top.art.z_index>bottom.art.z_index or (top.art.z_index==bottom.art.z_index and top.art.get_index()>bottom.art.get_index()),"held piece stays above the resting one")
	await capture_pan("crossing")
	await pointer(kitchen_view,projection*target,"move")
	await pointer(kitchen_view,projection*(press+Vector2(1,0)),"move")
	check(top.art.position.distance_to(start)<2,"returning to the pickup point does not strand the preview")
	await pointer(kitchen_view,projection*press,"up")
	check(original.is_equal_approx(top.body.position) and revision==game._plating_revision,"return to origin keeps original arrangement")
	await pointer(kitchen_view,projection*press,"down")
	await pointer(kitchen_view,projection*target,"move")
	await pointer(kitchen_view,Vector2(-12,200),"up")
	check(not plate.dragging and top.art.position.is_equal_approx(start),"window margin cancels the drag")
	if plate.dragging: await right_click(projection*target)
	await pointer(kitchen_view,projection*press,"down")
	await pointer(kitchen_view,projection*target,"move")
	await escape()
	check(game.modal.visible and game._modal_kind=="plating" and not plate.dragging,"first Escape cancels only the drag")
	await pointer(kitchen_view,projection*target,"up")
	check(original.is_equal_approx(top.body.position) and game._plating_revision==revision,"late release cannot change the dish")
	if not game.modal.visible: return
	check(top.art.position.is_equal_approx(start),"Escape restores painted position")
	await capture_pan("plate-restored")
	check(top.art.z_index==bottom.art.z_index,"resting depth after cancellation")
	# A fast move may have only the press and release. Do not use the last motion.
	await pointer(kitchen_view,projection*press,"down")
	await pointer(kitchen_view,projection*target,"up")
	await pause(.14)
	var moved: Vector2 = top.body.position
	var visible: Vector2 = top.art.position
	check(not moved.is_equal_approx(original) and game._plating_revision==revision+1,"fast release moves just this piece")
	var all_food := game.modal_body.find_child("PlateAll",true,false) as Button
	await press_control(kitchen_view,all_food)
	check(game._plating_revision==revision+1 and top.body.position.is_equal_approx(moved) and top.art.position.is_equal_approx(visible),"repeated plate all leaves a hand arrangement unchanged")
	await capture_pan("after-fast-release")

func exercise_bottle(bottle: RigidBody2D) -> void:
	var plate = game._plating_canvas
	if not require(plate.mode=="sauce" and plate.sauce_id==bottle.get_meta("id"),"select the stocked bottle"): return
	var projection: Transform2D = plate.get_global_transform_with_canvas()
	var balance := float(bottle.get_meta("remaining_ml"))
	var initial_ml := balance
	for i in 3:
		var from: Vector2 = projection*(plate.center()+plate.radius()*Vector2(-.48,-.24+i*.24))
		await pointer(kitchen_view,from,"down")
		await pause(.14)
		for step in 8: await pointer(kitchen_view,from+Vector2(step*23,step*3),"move")
		var after := float(bottle.get_meta("remaining_ml"))
		check(after<balance and plate.drawing,"real squeeze removes sauce")
		balance = after
		if i==0: await right_click(from)
		elif i==1: await pointer(kitchen_view,Vector2(-10,200),"up")
		else: await escape()
		await pause(.18)
		check(not plate.drawing and w.audio.ui_dispense_mode=="" and not plate.get_node("PouringBottle").visible,"cancel hides nozzle and stops sound %d"%i)
		check(is_equal_approx(float(bottle.get_meta("remaining_ml")),balance),"no flow after cancelling %d"%i)
		await pointer(kitchen_view,from,"up")
		if not require(game.modal.visible and game._modal_kind=="plating","cancel keeps the dish open %d"%i): return
	var saved: Array = game.session.presentation.strokes.duplicate(true)
	var ml := 0.0
	for stroke: Dictionary in saved: ml += float(stroke.amount_ml)
	report["sauce"] = {"used_ml":initial_ml-balance,"plated_ml":ml}
	check(ml>0 and absf(initial_ml-balance-ml)<.01,"used bottle amount equals sauce on the plate")
	check(saved.size()==3,"three distinct strokes remain on the plate")
	await capture_pan("after-sauce")
	if await game._photograph_plating():
		var picture := Image.new()
		check(picture.load_png_from_buffer(Marshalls.base64_to_raw(game._photo))==OK,"actual receipt decodes")
		check(picture.save_png(out.path_join("sauce-receipt.png"))==OK,"receipt saved")
	else: check(false,"the shutter captures the current arrangement")
	await escape()
	check(not game.modal.visible,"idle Escape leaves the workbench")
	game._show_plating()
	await pause(.4)
	check(saved==game.session.presentation.strokes,"sauce survives reopening the plate")
	await capture_pan("reopened")

# Real customer-area coordinates remapped through the same 1600x900 viewport.
func board_click() -> void:
	var cabinet := Vector2(905,562.5)
	var destination := Vector2(771.25,726.25)
	var board: Vector2 = w.get_global_transform_with_canvas().affine_inverse()*destination
	var mode := variant_id%5
	report["setup"] = "fridge to board"
	report["mode"] = mode
	await press_control(kitchen_view,room.fridge_entry)
	check(room.station=="fridge","open storage")
	if not require(w.cutting_board.rect().has_point(board),"the recorded click is on the painted board"):return
	for action in ["move","down","up"]: await pointer(kitchen_view,cabinet,action)
	await pause(1.6)
	if not require(is_instance_valid(w._held) and w._held.get_meta("id")=="carrot","take a real whole carrot at the recorded point"):return
	var carrot: RigidBody2D = w._held
	await capture_pan("held")
	if mode in [2,3,4]:
		var above: Vector2 = pan.point(Vector2(810,510))
		await act(above,"move")
		await pause(.35)
		await act(pan.point(Vector2(810,580)),"move")
		await pause(.6)
	if mode == 4:
		await tap(pan.point(Vector2(810,580)))
		await pause(.95)
		if not require(carrot.get_meta("enrolled",false),"intentionally place carrot in pan"):return
		var grip := Vector2(1045,605)
		if not w.food_hit(carrot,w.get_global_transform_with_canvas().affine_inverse()*grip):
			grip = w.get_global_transform_with_canvas()*carrot.position
		if not require(w.food_hit(carrot,w.get_global_transform_with_canvas().affine_inverse()*grip),"visible grip point in pan"):return
		await pointer(kitchen_view,grip,"down")
		destination = Vector2(767.5,722.5)
		board = w.get_global_transform_with_canvas().affine_inverse()*destination
		await pointer(kitchen_view,destination,"move")
		check(w._held==carrot,"actual carrot gripped")
	if mode in [1,3]:
		w.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
		await pause(.55)
		w.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	await capture_pan("before-click")
	var samples: Array = []
	var start_time := Engine.get_physics_frames()
	report["before"] = [str(carrot.position),str(w.held_grip.target)]
	if mode!=4: await pointer(kitchen_view,destination,"down")
	await pointer(kitchen_view,destination,"up")
	if mode==4: await act(pan.point(Vector2(810,582)),"move")
	while Engine.get_physics_frames()-start_time < 330 and is_instance_valid(w._held):
		if samples.size()<40 and Engine.get_physics_frames()-start_time > samples.size()*9:
			samples.append([Engine.get_physics_frames()-start_time,str(carrot.position),str(w.held_grip.target),w._pending_drop,pan.contains(carrot.position),str(pan.local_point(carrot.position)),str(carrot.to_global(w.held_grip.local_anchor)),w._pending_drop_elapsed])
		await physics_frame
	report["samples"] = samples
	report["ticks"] = Engine.get_physics_frames()-start_time
	await pause(.32)
	report["after"] = [str(carrot.position),str(board),carrot.get_meta("on_board",false),carrot.get_meta("enrolled",false)]
	await capture_pan("after-click")
	check(not is_instance_valid(w._held) and carrot.get_meta("on_board",false),"board click completes on board")
	check(carrot.position.distance_to(board)<27,"food stays under board click")
	check(not carrot.get_meta("enrolled",false) and game.session.dish.is_empty(),"no accidental pan entry")
	check(int(report["ticks"])<120,"no two-second fallback drop")

# Measure the same physical portion in each camera. The longest chord of
# its painted footprint ignores rotation and the texture's transparent gutter.
const RimGeometry := preload("res://modules/restaurant/world/pan_geometry.gd")
const FoodSurface := preload("res://modules/restaurant/ui/plating_canvas.gd")

func _measure_food(label: String, body: RigidBody2D, face: Node2D, surface_width: float) -> void:
	if body.has_meta("liquid_state") or body.get_meta("is_container",false):return
	var outline := FoodSurface._piece_outline(body)
	var points: PackedVector2Array = face.transform*outline
	var span := 0.0
	for a in points:
		for b in points:span=maxf(span,a.distance_to(b))
	var size_ratio := span/surface_width
	var id := str(body.get_instance_id())
	if not report.has("portions"):report["portions"]={}
	if not report.portions.has(label):report.portions[label]={}
	report.portions[label][id]={"food":body.get_meta("id",""),"width":surface_width,"span":span,"ratio":size_ratio,"cut":body.get_meta("cut",false)}
	if label in ["03-board","after-click"] and body.get_meta("id")=="carrot" and not body.get_meta("cut",false):
		check(size_ratio>.39 and size_ratio<.67,"whole cupboard carrot fits the board beside the knife")
	if label=="11-near-raw" and body.get_meta("id")=="mushroom" and not body.get_meta("cut",false):
		check(size_ratio>.17 and size_ratio<.43,"the mushroom fits the pan and stays visible")
	if label=="plate-start" and report.portions.has("12-near-cooked"):
		var cooked: Dictionary = report.portions["12-near-cooked"].get(id,{})
		check(not cooked.is_empty(),"the same cooked portion reaches the dish")
		if not cooked.is_empty():
			var comparison:float = size_ratio/cooked.ratio
			_compare_dish_scale(body,comparison)

func capture_pan(filename: String) -> void:
	await super.capture_pan(filename)
	if filename in ["03-board","04-cut","after-click"]:
		for body: RigidBody2D in w._foods.get_children():
			if body.get_meta("on_board",false) and body.has_node("FoodArt"):
				_measure_food(filename,body,body.get_node("FoodArt"),w.cutting_board.rect().size.x)
	elif filename in ["11-near-raw","12-near-cooked"]:
		for record in game.pan_closeup.pieces.values():
			_measure_food(filename,record.body,record.art,2.0*game.pan_closeup.RIM)
	elif filename=="plate-start":
		for record in game._plating_canvas._visuals.values():
			_measure_food(filename,record.body,record.art,game._plating_canvas._ceramic_rect().size.x)

# A focused comparison of the same physical food, without serving it raw.
func board_size() -> void:
	const CASES := ["carrot","tomato","potato","onion","mushroom","carrot",
		"zucchini","eggplant","bell_pepper_yellow","bell_pepper_purple","bell_pepper_gold",
		"bell_pepper_white","bell_pepper_brown","bell_pepper_green","bell_pepper_lavender","mushroom"]
	var id: String = CASES[variant_id%CASES.size()]
	var slice := variant_id in [0,1,3,4,6,7]
	report.setup = "ingredient continuity"
	report.ingredient = id
	var board = game.board_closeup
	await press_control(kitchen_view,game.hud.get_node("LookAtBoard"))
	await pause(.3)
	await press_control(kitchen_view,board.get_node("BoardStock"))
	await pause(.3)
	var slot: Button = game._pantry_grid.get_node_or_null("Pantry_"+id)
	if not require(game.modal.visible and is_instance_valid(slot),"stocked board item "+id):return
	slot.get_parent().get_parent().ensure_control_visible(slot)
	await pause(.12)
	await press_control(kitchen_view,slot)
	await pause(.6)
	if not require(board.visible and board.faces.size()==1,"board holds one real item"):return
	var entry_face: Dictionary = board.faces.values()[0]
	var whole: RigidBody2D = entry_face.body
	_measure_food("board-lens",whole,entry_face.art,w.cutting_board.rect().size.x*board.ZOOM)
	_measure_food("board-world",whole,whole.get_node("FoodArt"),w.cutting_board.rect().size.x)
	var portion: Dictionary = report.portions["board-lens"][str(whole.get_instance_id())]
	var shared: Dictionary = report.portions["board-world"][str(whole.get_instance_id())]
	check(absf(portion.ratio-shared.ratio)<.001,"the board and its lens agree")
	if room.buttons.has(id):
		var texture_size: Vector2 = room.buttons[id].moving_art.size
		var world_paint: Vector2 = whole.get_node("FoodArt").scale*FoodSurface.Sprites.fit(room.buttons[id].art,Vector2.ZERO,Vector2(78,78)).size
		var drawn: Vector2 = world_paint*w.get_global_transform_with_canvas().get_scale().abs()
		report.cabinet = [str(texture_size),str(drawn)]
		check(texture_size.distance_to(drawn)<1,"fridge and board use the same portion of "+id)
	else:
		check(id=="tomato","fridge validation did not skip a shelf item")
	await capture_pan("board-lens")
	var location: Vector2 = board.project(whole.position)
	var mass := whole.mass
	var uid: String = whole.get_meta("batch_uid")
	if slice:
		await pointer(kitchen_view,location-Vector2(0,205),"down")
		for dy: int in [-102,-33,0,31,122,205]:
			await pointer(kitchen_view,location+Vector2(0,dy),"move")
		await pointer(kitchen_view,location+Vector2(0,206),"up")
		await pause(.55)
		if id=="eggplant":
			# The 411 px gesture ends inside this 447 px silhouette.
			if not require(board.faces.size()==1 and board.faces.has(whole.get_instance_id()),"stopping inside the eggplant leaves it intact"):return
			await capture_pan("short-stroke")
			var along := Vector2(0,portion.span*.5+26.0)
			await pointer(kitchen_view,location-along,"down")
			for i in range(1,8):
				await pointer(kitchen_view,location+along*(i*.25-1),"move")
			await pointer(kitchen_view,location+along,"up")
			await pause(.55)
	if not require(board.faces.size()==(2 if slice else 1),"knife splits the actual painted food"):return
	var total := 0.0
	for part in board.faces.values():
		total+=part.body.mass
		_measure_food("prepared",part.body,part.art,w.cutting_board.rect().size.x*board.ZOOM)
	check(absf(total-mass)<.00001,"cut preserves mass")
	await capture_pan("prepared")
	var batch: Array = game.prep.batches()[uid]
	await press_control(kitchen_view,board.get_node("AddPrep"))
	await pause(2.3)
	if not require(game.pan_closeup.visible and game.pan_closeup.pieces.size()==batch.size(),"board batch reaches the pan"):return
	await capture_pan("11-near-raw")
	for body in batch:
		var key := str(body.get_instance_id())
		if not require(report.portions["11-near-raw"].has(key),"original piece in pan"):return
		var in_pan:float = report.portions["11-near-raw"][key].ratio
		var on_board:float = report.portions.prepared[key].ratio
		check(absf(in_pan-on_board)<.04,"pan and board project each piece at comparable scale")
	await press_control(kitchen_view,game.pan_closeup.back)
	await pause(.4)
	await tap(w.plate.center)
	await pause(.38)
	var all_food: Control = game.modal_body.find_child("PlateAll",true,false)
	if not require(is_instance_valid(all_food),"plate the same batch"):return
	await press_control(kitchen_view,all_food)
	await pause(.26)
	await capture_pan("plate-start")
	for body in batch:
		var key := str(body.get_instance_id())
		if not require(report.portions["plate-start"].has(key),"same piece served to plate"):return
		var change:float = report.portions["plate-start"][key].ratio/report.portions["11-near-raw"][key].ratio
		_compare_dish_scale(body,change)
		if variant_id!=5:continue
		var canvas = game._plating_canvas
		var item: Dictionary = canvas._visuals[body.get_instance_id()]
		var first_scale: Vector2 = item.art.scale
		var maximum := 0.0
		for i in 24:
			canvas.rotate_selected(TAU/24)
			for tip in item.outline:
				maximum=maxf(maximum,((item.art.transform*tip-canvas.center())/canvas.radius()).length())
			check(item.art.scale.is_equal_approx(first_scale),"turning never changes the original size")
			if i==5:await capture_pan("turned")
		report.max_rim = maximum
		check(maximum<.97,"an upright whole carrot clears the painted rim")
	await check_dish_switch()

# Switch after plating, when every existing piece must reproject immediately.
func check_dish_switch() -> void:
	var canvas = game._plating_canvas
	var first: Dictionary = {}
	for record in canvas._visuals.values():
		first[record.body.get_instance_id()] = [record.body.position,record.art.scale]
	for label in ["汤碗","平盘"]:
		if not await hit_action(kitchen_view,label):return
		await pause(.18)
		check(game.session.presentation.vessel==("bowl" if label=="汤碗" else "plate"),"vessel selector "+label)
		check(first.size()==canvas._visuals.size(),"all pieces retained on switch")
		for record in canvas._visuals.values():
			var body: RigidBody2D = record.body
			var saved: Array = first[body.get_instance_id()]
			check(body.position.is_equal_approx(saved[0]),"no change to player placement on switch")
			if label=="平盘":
				check(record.art.scale.is_equal_approx(saved[1]),"changing back restores original scale")
			var stage := "switched-bowl" if label=="汤碗" else "switched-plate"
			_measure_food(stage,body,record.art,canvas._ceramic_rect().size.x)
			var key := str(body.get_instance_id())
			_compare_dish_scale(body,report.portions[stage][key].ratio/report.portions["11-near-raw"][key].ratio)
		if label=="汤碗":await capture_pan("switched-bowl")

func _compare_dish_scale(body: RigidBody2D, change: float) -> void:
	var canvas = game._plating_canvas
	var record: Dictionary = canvas._visuals[body.get_instance_id()]
	var expected: float = 2*RimGeometry.PROJECTED_RADIUS.x/w.plate.hit_rect().size.x
	# A long piece can reach the short axis when turned. Only this physical
	# constraint can reduce magnification between skillet and ceramic.
	var reach := 0.0
	for point: Vector2 in record.outline:
		reach = maxf(reach,record.art.transform.basis_xform(point).length())
	var limited := absf(reach-minf(canvas.radius().x,canvas.radius().y)*canvas.PLATE_RIM)<.1
	check(absf(change-expected)<.045 or (limited and change<=expected+.045),"serving uses the real vessel width or its turning clearance")
