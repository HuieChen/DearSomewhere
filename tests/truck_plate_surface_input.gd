extends SceneTree

const Restaurant = preload("res://modules/restaurant/restaurant.tscn")
const Appearance = preload("res://modules/restaurant/assets/cooking_appearance.gd")
var out := ""
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--qa-out="): out = argument.trim_prefix("--qa-out=")
	if out.is_empty(): quit(2); return
	run.call_deferred()

func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures.append(label); printerr(label)

func image(name: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))

func pointer(canvas: Control, local: Vector2, kind: String) -> void:
	var point: Vector2 = canvas.get_global_transform_with_canvas()*local
	var event: InputEventMouse
	if kind == "move":
		event = InputEventMouseMotion.new()
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
	else:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_RIGHT if kind=="cancel" else MOUSE_BUTTON_LEFT
		button.pressed = kind != "up"
		event = button
	event.position = point
	event.global_position = point
	root.push_input(event,true)
	await process_frame

func burner(game: Node) -> void:
	var k: Node = game.world.audio
	var knob: Control = game._stove_knob
	var levels: Array[float] = []
	var ignition: Array[float] = []
	var record_voices := "--record-burner" in OS.get_cmdline_user_args()
	var recorder := AudioEffectRecord.new()
	var bus := AudioServer.bus_count
	if record_voices:
		AudioServer.add_bus()
		AudioServer.set_bus_name(bus, "QA Burner")
		AudioServer.add_bus_effect(bus, recorder)
		game._route_audio(k, "QA Burner")
	for setting in ["low", "medium", "high"]:
		await turn_stove(knob, "off")
		await create_timer(.33).timeout
		if record_voices:
			recorder.set_recording_active(true)
			await create_timer(.045).timeout
		await turn_stove(knob, setting)
		var click: AudioStreamPlayer = k.effects.ignite
		print("TABLE burner ",setting," state=",game.world.cooking," active=",game.world.controls_enabled,
			" focus=",k.focused, " window=",root.has_focus()," modal=",game._modal_kind,
			" click=",click.get_playback_position())
		verify(click.playing and click.stream != null, setting+" lights with a recorded click")
		ignition.append(click.pitch_scale)
		await create_timer(.23).timeout
		var flame: AudioStreamPlayer = k.loops.flame
		verify(flame.playing and not k.loops.sizzle.playing, setting+" empty skillet has flame without sizzle")
		levels.append(flame.volume_db)
		if record_voices:
			var until := Time.get_ticks_msec() + 1100
			while Time.get_ticks_msec() < until: await process_frame
			recorder.set_recording_active(false)
			var sample := recorder.get_recording()
			verify(sample != null and sample.get_length() >= 1.0
				and sample.save_to_wav(out.path_join("stove-"+setting)) == OK, setting+" runtime audio capture")
	await turn_stove(knob, "low")
	await create_timer(.23).timeout
	verify(k.loops.flame.playing and not k.effects.ignite.playing, "changing a lit burner does not re-ignite")
	verify(levels[0]+4.0 < levels[1] and levels[1]+4.0 < levels[2], "audible flame steps are separated")
	verify(ignition[0]>ignition[1] and ignition[1]>ignition[2], "three different ignition takes")
	k.muted = true
	verify(k.active_loop_count()==0, "mute stops the real flame")
	await turn_stove(knob, "off")
	k.muted = false
	await create_timer(.35).timeout
	verify(not k.loops.flame.playing, "off stays quiet after unmuting")
	if record_voices:
		game._route_audio(k,"Master")
		AudioServer.remove_bus(bus)

func turn_stove(knob: Control, setting: String) -> void:
	var slot: int = knob.LEVELS.find(setting)
	var position: Vector2 = knob.CENTER + Vector2.UP.rotated(knob.DETENTS[slot])*23.0
	await pointer(knob,position,"down")
	await pointer(knob,position,"up")

func finish_plate(game: Node, canvas: Control) -> void:
	var at: Vector2 = canvas.center()
	var well: Vector2 = canvas.radius()
	var salt: RigidBody2D = game._plating_bottle("salt")
	var pepper: RigidBody2D = game._plating_bottle("pepper")
	var ketchup: RigidBody2D = game._plating_bottle("ketchup")
	if not is_instance_valid(salt) or not is_instance_valid(pepper) or not is_instance_valid(ketchup):
		verify(false,"all physical bottles remain on counter")
		return
	canvas.mode = "sauce"
	canvas.sauce_id = "ketchup"
	var prior: int = game.session.presentation.get("strokes", []).size()
	var start: float = ketchup.get_meta("remaining_ml")
	var dot := at+well*Vector2(-.68,-.32)
	await pointer(canvas,dot,"down")
	await pointer(canvas,dot,"up")
	var strokes: Array = game.session.presentation.get("strokes", [])
	if strokes.is_empty(): verify(false,"a short tap leaves one drop");return
	verify(strokes.size()==prior+1 and strokes[prior].points.size()==1 and not strokes[prior].under_food and
		is_equal_approx(start-float(ketchup.get_meta("remaining_ml")),float(strokes[prior].amount_ml)), "a tap deposits one visible and accounted drop")
	var ribbon_start := at+well*Vector2(-.62,.43)
	await pointer(canvas,ribbon_start,"down")
	await create_timer(.18).timeout
	for i in range(1,13):
		await pointer(canvas,at+well*Vector2(-.62+i*.09,.43-.13*sin(i*.85)),"move")
		await create_timer(.06).timeout
	await pointer(canvas,at+well*Vector2(.47,.48),"up")
	verify(strokes.size()==prior+2 and strokes[prior+1].points.size()>=10, "continuous nozzle produces a curved ribbon")
	verify(float(strokes[prior+1].deposits.max())>float(strokes[prior+1].deposits.min()), "staying at one spot leaves a thicker bead")
	canvas.sauce_id = "salt"
	await pointer(canvas,at+well*Vector2(.22,-.33),"down")
	await create_timer(.65).timeout
	await pointer(canvas,at+well*Vector2(.22,-.33),"up")
	canvas.sauce_id = "pepper"
	await pointer(canvas,at+well*Vector2(.58,-.16),"down")
	await create_timer(.58).timeout
	await pointer(canvas,at+well*Vector2(.58,-.16),"up")
	verify(strokes.size()==prior+4 and strokes[prior+2].kind=="powder" and strokes[prior+3].kind=="powder","two real spices deposit grains")
	verify(game.session.garnishes.size()==3 and game.session.plate().ingredients.size()==game.session.dish.size()+3,"optional seasonings carry through to the meal")
	var before_cancel: float = pepper.get_meta("remaining_ml")
	await pointer(canvas,at+well*Vector2(.44,.55),"down")
	await pointer(canvas,at+well*Vector2(.44,.55),"cancel")
	await pointer(canvas,at+well*Vector2(.44,.55),"up")
	verify(strokes.size()==prior+4 and is_equal_approx(before_cancel,float(pepper.get_meta("remaining_ml"))),"cancel before contact adds no spice")
	canvas.mode = "move"

func run() -> void:
	root.size = Vector2i(960,540) if "--english" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	root.content_scale_size = Vector2i(1600,900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.grab_focus()
	var english := "--english" in OS.get_cmdline_user_args()
	var game = Restaurant.instantiate()
	game.configure({"food_truck":true,"locale":"en" if english else "zh","repository_path":"user://qa/dish-table.json","letters_path":"user://qa/dish-letters.json"})
	root.add_child(game)
	await create_timer(.35).timeout
	print("TABLE visible kitchen")
	var world: Node2D = game.world
	if "--record-burner" in OS.get_cmdline_user_args():
		await burner(game)
	var food: Array[RigidBody2D] = []
	for id in ["carrot","mushroom"]:
		var definition: Dictionary=game._definition(id)
		verify(world.spawn_ingredient(definition),"take "+id)
		var item: RigidBody2D = world._held
		if not is_instance_valid(item): quit(1); return
		food.append(item)
		world.drop_into_pan()
		await create_timer(1.10).timeout
	verify(game.session.dish.size()==2,"both originals in the pan")
	for item in food:
		verify(world.pan.contains_food(item) and item.get_meta("enrolled",false),"food touches its real pan support")
		verify(Appearance.juice_amount(item.get_meta("definition"),world.reactions.ensure_state(item))<.05,"raw food has no cooked juice film")
	game.pan_closeup.enter()
	await create_timer(.26).timeout
	await image("raw-pan")
	game._change_heat("medium")
	var seconds := 0.0
	while seconds < 46.0 and not food.all(func(piece): return float(world.reactions.ensure_state(piece).cooked)>=.99):
		await create_timer(.5).timeout
		seconds += .5
	for item in food:
		var state: Dictionary = world.reactions.ensure_state(item)
		verify(state.cooked>=.99 and Appearance.juice_amount(item.get_meta("definition"),state)>.05,"cooked outline and juice state")
	await image("cooked-pan")
	game.pan_closeup.leave(true)
	game._change_heat("off")
	for seasoning in ["ketchup","salt","pepper"]:
		game._take_ingredient(game._definition(seasoning))
		if is_instance_valid(world._held): world.drop_held(false)
		await create_timer(.12).timeout
	game._show_plating()
	var canvas: Control = game._plating_canvas
	await create_timer(.24).timeout
	canvas.mode = "sauce"
	canvas.sauce_id = "ketchup"
	var base_sauce: Vector2 = canvas.center()+canvas.radius()*Vector2(-.30,-.28)
	await pointer(canvas,base_sauce,"down")
	await create_timer(.40).timeout
	await pointer(canvas,base_sauce,"up")
	var base_marks: Array = game.session.presentation.get("strokes", [])
	verify(base_marks.size()==1 and base_marks[0].under_food,"sauce placed first is a base layer")
	game._plate_bodies(food)
	await image("dish-table")
	verify(canvas._ceramic_rect().size.x>704 and canvas._visuals.size()==food.size(),"large plate keeps both visible pieces")
	for tab: Button in game.modal_body.find_children("*","Button",true,false):
		if not tab.is_visible_in_tree(): continue
		verify(tab.get_global_rect().end.y<900,"control is inside the stage: "+tab.text)
		if tab.text.is_empty(): continue
		var text_width := tab.get_theme_font("font").get_string_size(tab.text,HORIZONTAL_ALIGNMENT_LEFT,-1,tab.get_theme_font_size("font_size")).x
		verify(text_width <= tab.size.x-tab.get_theme_stylebox("normal").get_minimum_size().x+1,"label fits: "+tab.text)
	var first: Dictionary = canvas._visuals[food[0].get_instance_id()]
	var pressed: Vector2 = first.art.position
	var original: Vector2 = food[0].position
	var edge: Vector2 = canvas.center()+Vector2(-.96,-.77)*canvas.radius()
	await pointer(canvas,pressed,"down")
	if canvas.selected!=food[0]:
		# A whole painted root can have transparent pixels at its origin.
		await pointer(canvas,pressed,"up")
		var region: PackedVector2Array = first.outline
		pressed = first.art.transform * ((region[0]+region[1]+region[2])/3.0)
		await pointer(canvas,pressed,"down")
	verify(canvas.dragging and canvas.selected==food[0],"take the visible piece")
	await pointer(canvas,edge,"move")
	verify(food[0].position.is_equal_approx(original),"preview has not moved the real body")
	await pointer(canvas,edge,"cancel")
	await pointer(canvas,edge,"up")
	verify(not canvas.dragging and food[0].position.is_equal_approx(original),"cancel keeps the body on the original spot")
	await pointer(canvas,pressed,"down")
	await pointer(canvas,edge,"move")
	await pointer(canvas,edge,"up")
	await create_timer(.25).timeout
	verify(food[0].freeze and not food[0].position.is_equal_approx(original),"release leaves a stable arrangement")
	for tip: Vector2 in first.outline:
		verify(((first.art.transform*tip-canvas.center())/canvas.radius()).length()<=.98,"cooked outline is inside the rim")
	await finish_plate(game,canvas)
	await image("finished-plate")
	if game.session.presentation.get("strokes", []).size()!=5: verify(false,"finished plate retained before the shutter")
	if await game._photograph_plating():
		var photo := Image.new()
		verify(photo.load_png_from_buffer(Marshalls.base64_to_raw(game._photo))==OK and photo.get_size()==Vector2i(640,357),"same arrangement can be photographed")
		photo.save_png(out.path_join("dish-photo.png"))
	else: verify(false,"plating shutter completes")
	var spice_before_wipe: float = game._plating_bottle("pepper").get_meta("remaining_ml")
	canvas.clear_sauce()
	verify(game.session.garnishes.is_empty() and not game.session.presentation.has("strokes") and
		game.session.plating_waste_ml>0.0 and spice_before_wipe==game._plating_bottle("pepper").get_meta("remaining_ml"),"wiping removes flavor and surface marks without refilling a bottle")
	game.world.audio.stop_all()
	print("TABLE checks=",checks," failures=",failures)
	game.queue_free()
	await process_frame
	quit(int(not failures.is_empty()))
