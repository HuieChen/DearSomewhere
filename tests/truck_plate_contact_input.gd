extends "res://tests/truck_counter_service_input.gd"
## Enter the real truck, take orders, cook and serve via the embedded viewport.
## The optional recording and the motion matrix are separate sample probes.
const Touch = preload("res://modules/restaurant/ui/plate_contact.gd")
var measured := false

func wait_stage(flow,stage:String,limit:=3.0) -> bool:
	if stage=="plate" and is_instance_valid(flow.game._plating_canvas):
		var entering = flow.game._plating_canvas
		if not entering._landings.is_empty():
			await process_frame
			var excursion := 0.0
			for id in entering._landings:
				var position: Vector2 = entering._visuals[id].art.position
				excursion = maxf(excursion,position.distance_to(entering._landings[id].rest))
			print("LANDING ",tag," active=",entering._landings.size()," excursion=",excursion)
			await snap("touchdown")
	if not await super.wait_stage(flow,stage,limit): return false
	if stage != "plate": return true
	var game = flow.game
	var plate = game._plating_canvas
	var w = game.world
	if not verify(is_instance_valid(plate) and not plate._visuals.is_empty(),"actual order reached plating"): return false
	var voice: AudioStreamPlayer = w.audio.effects.plate_contact
	verify(voice.stream != null,"contact voice used on actual plate")
	await create_timer(.14).timeout
	verify(plate._landings.is_empty(),"all visible pieces settled")
	var onion_cuts := 0
	var visible_cuts := 0
	for piece in plate._visuals.values():
		var rest: Vector2 = plate.center() + (piece.body.position - w.plate.center) / Vector2(100,20) * plate.radius()
		verify(piece.art.position.distance_to(plate._fit_piece(piece,rest))<.1,"resting paint and body agree")
		if piece.body.get_meta("id","")=="onion" and piece.art.has_method("volume_surfaces"):
			onion_cuts += 1
			if plate._face_visibility(piece,plate._paint_bounds(piece)) > .01: visible_cuts += 1
	if onion_cuts==2:
		print("CUT_FACES ",tag," visible=",visible_cuts," of ",onion_cuts)
		verify(visible_cuts>0, "the onion halves do not both hide their cut sides")
	if not measured:
		measured = true
		check_materials(game,w)
	return true

func check_materials(game,w) -> void:
	var item := RigidBody2D.new()
	item.mass = .14
	var movements := {}
	for id in ["carrot","lettuce","tomato","tofu","mushroom","pork","noodles","egg"]:
		item.set_meta("definition",game._definition(id))
		item.set_meta("thermal",{"egg_opened":id=="egg","softness":.7 if id=="noodles" else .0})
		var touch := Touch.for_food(item,false)
		verify(w.audio.banks.has(touch.bank),id+" has a recorded contact")
		touch.age = .05
		movements[id] = str(Touch.offset(touch))
		verify(Touch.for_food(item,true).bank=="stir_water",id+" in broth displaces liquid")
	print("TOUCH_50MS ", movements)
	verify(movements.carrot != movements.lettuce and movements.tofu != movements.tomato and movements.mushroom != movements.pork, "firm bounce, light drape and soft landings differ")
	item.set_meta("definition",game._definition("carrot"))
	item.set_meta("thermal",{"softness":.67})
	verify(Touch.for_food(item,false).family=="soft_produce","cooked carrot has lost its hard bounce")
	item.set_meta("surface_sauce",{"volume_ml":2.0})
	verify(Touch.for_food(item,false).bank=="stir_sauce","coating overrides a dry landing")
	item.free()

func check_quick_dressing(view:Control) -> void:
	var game = view.kitchen
	var w = game.world
	var plate = game._plating_canvas
	var voice: AudioStreamPlayer = w.audio.effects.plate_contact
	var projection: Transform2D = plate.get_global_transform_with_canvas()
	# Pick by visible ink, move and back out through the real right button.
	var grabbed := false
	for record in plate._visuals.values():
		var pos: Vector2 = projection * record.art.position
		turner_pointer(view,pos,"down")
		await process_frame
		if plate.dragging:
			var held = plate.selected
			var original: Vector2 = held.position
			var saved: Vector2 = plate._visuals[held.get_instance_id()].art.position
			turner_pointer(view,pos+Vector2(-43,42),"hover")
			await process_frame
			verify(plate._lifted and held.position==original, "drag moves paint, never the saved serving")
			await snap("lift")
			var cancel := InputEventMouseButton.new()
			cancel.button_index=MOUSE_BUTTON_RIGHT
			cancel.pressed=true
			cancel.position=view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()*pos
			cancel.global_position=cancel.position
			root.push_input(cancel,true)
			await process_frame
			cancel.pressed=false
			root.push_input(cancel,true)
			turner_pointer(view,pos,"up")
			await process_frame
			verify(not plate.dragging and held.position.is_equal_approx(original) and plate._visuals[held.get_instance_id()].art.position.distance_to(saved)<.1,"cancel plus late release restores the serving")
			# Drop and take the same piece back before the landing finishes.
			var toward_middle: Vector2 = (plate.center() - saved).normalized()
			if toward_middle == Vector2.ZERO: toward_middle = Vector2.RIGHT
			var target: Vector2 = projection * (saved + toward_middle * 28.0)
			turner_pointer(view,pos,"down")
			turner_pointer(view,target,"up")
			var id: int = held.get_instance_id()
			verify(plate._landings.has(id) and not held.position.is_equal_approx(original),"a quick reposition commits once and lands")
			await process_frame
			var shown: Vector2 = plate._visuals[id].art.position
			var updated: Vector2 = held.position
			turner_pointer(view,projection*shown,"down")
			verify(plate.dragging and plate.selected == held and not plate._landings.has(id),"regrab at the visible pose interrupts settling")
			await process_frame
			verify(plate._visuals[id].art.position.distance_to(shown)<.1,"no landing moves the next grip")
			turner_pointer(view,projection*shown,"up")
			await process_frame
			verify(held.position.is_equal_approx(updated),"a click on the landing does not move the committed serving")
			grabbed=true
			break
		turner_pointer(view,pos,"up")
	verify(grabbed,"visible food was reachable")
	voice.stream = null
	await super.check_quick_dressing(view)
	if not verify(voice.stream!=null and w.audio.ui_dispense_mode=="","one tap gives a recorded drop and no loop"): return
	var bottle = game._plating_bottle(plate.sauce_id)
	var p: Vector2 = projection * plate.center()
	var end: Vector2 = projection * (plate.center()+plate.radius()*Vector2(.54,.22))
	turner_pointer(view,p,"down")
	await create_timer(.21).timeout
	var nozzle: Sprite2D = plate.get_node("PouringBottle")
	verify(nozzle.visible and (projection * nozzle.position).distance_to(p)<1.0 and absf(nozzle.rotation-plate._bottle_angle)>.01, "tilt follows pressure around the visible nozzle")
	var used := float(bottle.get_meta("remaining_ml"))
	turner_pointer(view,end,"up")
	await process_frame
	var stroke: Dictionary = game.session.presentation.strokes[-1]
	verify(absf(stroke.points[-1][0]-.54)<.01 and absf(stroke.points[-1][1]-.22)<.01,"release between frames reaches the nozzle")
	verify(is_equal_approx(used,float(bottle.get_meta("remaining_ml"))),"the final segment costs no additional squeeze")
	turner_pointer(view,p,"down")
	await create_timer(.14).timeout
	for i in 34:
		turner_pointer(view,projection*(plate.center()+plate.radius()*Vector2(-.65+.04*i,.39)),"hover")
		await process_frame
	turner_pointer(view,end,"up")
	await process_frame
	var total := 0.0
	var ink := 0.0
	for line in game.session.presentation.strokes:
		total += float(line.amount_ml)
		var line_ink := 0.0
		for deposit in line.deposits: line_ink += float(deposit)
		ink += line_ink
		verify(absf(line_ink-float(line.amount_ml))<.001,"each stroke accounts for its share of a joint")
		verify(line.points.size()==line.deposits.size() and line.points.size()<=24,"bounded measured stroke")
	verify(absf(total-ink)<.001,"a long stroke does not paint the join twice")
	verify(game.session.presentation.strokes.size()>=5,"long drag crossed a stroke boundary")
	await snap("contact-finish")
	if "--mix" in OS.get_cmdline_user_args(): await record_contacts(game,w)
	var prior: bool = w.audio.muted
	w.audio.muted = true
	w.audio.play_plate_contact("drop",1.0,-13.0)
	verify(not voice.playing,"mute cancels a plate contact and prevents new sounds")
	w.audio.muted = prior

func record_contacts(game,w) -> void:
	var voice: AudioStreamPlayer = w.audio.effects.plate_contact
	var old_bus := voice.bus
	var index := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(index,"QAPlate")
	AudioServer.set_bus_send(index,old_bus)
	var take := AudioEffectRecord.new()
	AudioServer.add_bus_effect(index,take)
	voice.bus = &"QAPlate"
	take.set_recording_active(true)
	await create_timer(.14).timeout
	for id in ["carrot","lettuce","tofu","mushroom","tomato","noodles"]:
		var portion := RigidBody2D.new()
		portion.set_meta("definition",game._definition(id))
		if id == "noodles": portion.set_meta("softness",.6)
		portion.mass = .12
		var contact := Touch.for_food(portion,false)
		portion.free()
		w.audio.play_plate_contact(contact.bank,contact.pitch,contact.db)
		await create_timer(.46).timeout
	for bank in ["powder","squeeze","pour_oil"]:
		w.audio.play_plate_contact(bank,1.08,-15)
		await create_timer(.46).timeout
	take.set_recording_active(false)
	var clip := take.get_recording()
	verify(clip != null and clip.get_length()>3.5 and clip.save_to_wav(out.path_join("plates.wav"))==OK,"recorded isolated plate voice")
	voice.bus = old_bus
	AudioServer.remove_bus(index)
