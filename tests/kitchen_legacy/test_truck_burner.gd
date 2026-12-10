extends SceneTree
var game
var checks:=0
var failures:Array[String]=[]
var folder:=""
func _initialize():call_deferred("run")
func check(ok:bool,description:String):
	checks+=1
	if not ok:failures.append(description)
func wait_s(seconds:float):await create_timer(seconds).timeout
func snap(name:String)->Image:
	await process_frame;await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	image.save_png(folder+"/"+name+".png")
	return image
func blue_difference(before:Image,after:Image,rect:Rect2)->int:
	var pixel_scale:=Vector2(after.get_size())/Vector2(1600,946)
	var bounds:=Rect2i(rect.position*pixel_scale,rect.size*pixel_scale)
	var count:=0
	for y in range(bounds.position.y,bounds.end.y):
		for x in range(bounds.position.x,bounds.end.x):
			var c:=after.get_pixel(x,y)
			if c.b>c.r*1.15 and c.g>c.r*1.15 and c!=before.get_pixel(x,y):count+=1
	return count
func pour_oil()->RigidBody2D:
	game._take_ingredient(game._definition("oil"))
	var world=game.world
	world._held.position=Vector2(1186,605)
	world._squeezing=true
	print("BURNER_POUR_SETUP ",JSON.stringify({"held":world._held.position,"nozzle":world._nozzle_world_position(),"pan":world.pan.offset,"on_stove":world.pan.on_stove(),"aim":world._aim_at_burner(world._nozzle_world_position()),"heating":world.cooking}))
	var before:float=world._held.get_meta("remaining_ml")
	var portion:RigidBody2D=world._dispense_seasoning(3.0)
	check(is_instance_valid(portion) and portion.get_meta("burner_pour",false),"unclamped oil portion starts at the actual nozzle over the exposed stove")
	check(is_equal_approx(before-float(world._held.get_meta("remaining_ml")),3.0),"the real oil bottle loses exactly the poured volume")
	world._stop_squeezing()
	game._return_to_storage(world._held,true)
	return portion
func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):folder=arg.trim_prefix("--qa-out=")
	root.content_scale_size=Vector2i(1600,946)
	game=preload("res://modules/restaurant/restaurant.tscn").instantiate()
	game.configure({"food_truck":true,"locale":"en" if "--english" in OS.get_cmdline_user_args() else "zh","repository_path":"user://qa/burner/cookbook.json"})
	root.add_child(game);await wait_s(.55)
	var world=game.world
	var burner=world.truck_burner
	check(is_instance_valid(burner) and not burner.lit(),"the gas ring is a fixed, initially unlit stove object")
	check(game.truck_room.window_note.oil_warning.text==( "Keep oil off\nthe flame." if "--english" in OS.get_cmdline_user_args() else "不要往火上浇油。"),"fixed window warning follows the selected language")
	check(game.truck_room.window_note.oil_warning.get_line_count()<=2,"warning fits on the original window paper")
	if DisplayServer.get_name()!="headless":
		for width in [1280,1920,2560]:
			root.size=Vector2i(width,roundi(width*946.0/1600.0))
			game._change_heat("off")
			var off:=await snap("burner-off-"+str(width))
			game._change_heat("low");await wait_s(.1)
			var low:=await snap("burner-low-"+str(width))
			check(blue_difference(off,low,Rect2(1040,697,290,65))>20,"small flame is visibly drawn below the seated pot at "+str(width))
			game._change_heat("high");await wait_s(.1)
			var high:=await snap("burner-high-"+str(width))
			check(blue_difference(off,high,Rect2(1040,697,290,65))>blue_difference(off,low,Rect2(1040,697,290,65)),"high flame is visibly larger at "+str(width))
			await wait_s(.25)
			var later:=await snap("burner-moving-"+str(width))
			check(blue_difference(high,later,Rect2(1040,697,290,65))>0,"flames visibly animate at "+str(width))
	game._change_heat("medium")
	world.pan.runoff.emit_water(12.0,Vector2(1186,695))
	check(burner.lit(),"water in flight does not extinguish the flame early")
	world.pan.runoff.advance(.4)
	check(not burner.lit() and not game.session.heating and burner.water_contact_ml>0,"actual water impact puts the gas out and resets the knob state")
	var inventory:Dictionary=world.pan.runoff.inventory()
	check(absf(float(inventory.received_ml)-float(inventory.surface_ml)-float(inventory.flight_ml)-float(inventory.sink_ml)-float(inventory.drained_ml)-float(inventory.floor_ml)-float(inventory.wiped_ml)-float(inventory.sink_overflow_ml))<.001,"extinguishing does not invent or delete the spilled water")
	game._change_heat("high")
	check(not game.session.heating,"a wet burner cannot instantly relight")
	await wait_s(1.2)
	var first_hiss:int=world.audio._last_effect.get("wet_drop",-1)
	world.pan.runoff.emit_water(2.0,Vector2(1186,695))
	world.pan.runoff.advance(.4)
	check(burner.wet_seconds>2.0,"later actual water impacts keep the extinguished ring wet")
	check(world.audio._last_effect.get("wet_drop",-1)==first_hiss,"cold continuing water cannot replay the hot hiss")
	await wait_s(2.6)
	game._change_heat("medium")
	check(burner.lit(),"turning the knob relights the dried burner")
	# Move the actual rigid pan to the sink, exposing the fixed gas ring.
	# This controlled contact test holds that pose; native pan transport is
	# verified separately through the ordinary hand controls.
	world.pan.set_physics_process(false)
	world.pan.rigid.freeze=true
	world.pan.rigid.position=world.pan.PIVOT+world.pan.sink_offset()
	world.pan.offset=world.pan.sink_offset()
	world.pan._sync_pose()
	game._change_heat("off")
	var cold:=await pour_oil()
	await wait_s(.8)
	check(not burner.charred and not game.achievements.has_charred_truck(),"oil falling onto an unlit stove grants no achievement")
	game._change_heat("high")
	var before_fuel:float=burner.fuel_mass_kg
	var hot:=await pour_oil()
	check(not burner.charred,"pressing pour grants no achievement before the oil arrives")
	var deadline := Time.get_ticks_msec() + 3000
	while not burner.charred and Time.get_ticks_msec() < deadline:
		await physics_frame
	var toast := game.get_node_or_null("CharredTruckAchievement") as CanvasLayer
	var named_title: Label
	if is_instance_valid(toast):
		for label: Label in toast.find_children("*", "Label", true, false):
			if label.text == ("Charcoal-grilled Truck" if "--english" in OS.get_cmdline_user_args() else "碳烤餐车"):
				named_title = label
	check(is_instance_valid(named_title) and named_title.is_visible_in_tree() and game.achievements.has_charred_truck(), "saved achievement presents its localized name over the truck")
	if is_instance_valid(named_title):
		var paper := toast.get_node_or_null("AchievementPaper") as PanelContainer
		var stock := paper.get_theme_stylebox("panel") as StyleBoxTexture
		var kitchen_paper := preload("res://modules/restaurant/ui/paper_panel_style.gd").new()
		check(stock != null and stock.texture == kitchen_paper.texture, "achievement uses the kitchen's painted paper")
		check(stock != null and stock.modulate_color.r > stock.modulate_color.g and stock.modulate_color.g > stock.modulate_color.b, "achievement paper keeps the toasted ochre palette")
		check(paper.find_child("AchievementTab", true, false) != null and paper.find_child("AchievementGrain", true, false) != null, "achievement reuses the kitchen's paper label and fibre")
		check(named_title.get_theme_font("font") == preload("res://modules/restaurant/ui/paper_ink.gd").font() and named_title.get_theme_font_size("font_size") >= 60, "large title uses the kitchen's handwriting")
		check(toast.get_child_count() == 1 and paper.mouse_filter == Control.MOUSE_FILTER_IGNORE, "paper leaves the room visible and passes input")
		if DisplayServer.get_name() != "headless":
			await wait_s(.28)
			for viewport: Vector2i in [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1920, 1080)]:
				root.size = viewport
				var frame := await snap("achievement-%dx%d" % [viewport.x, viewport.y])
				var paper_rect := paper.get_global_rect()
				var ink_width := named_title.get_theme_font("font").get_string_size(named_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, named_title.get_theme_font_size("font_size")).x
				check(root.get_visible_rect().encloses(paper_rect) and paper_rect.get_center().distance_to(Vector2(800,473)) < 2.0, "paper is centred and fully visible at " + str(viewport))
				check(paper_rect.encloses(named_title.get_global_rect()) and ink_width + 60.0 < named_title.size.x, "localized title has breathing room on the paper at " + str(viewport))
				print("ACHIEVEMENT_FRAME ", named_title.text, " requested=", viewport, " captured=", frame.get_size())
	await wait_s(.8)
	check(burner.charred and burner.smoke>0,"oil actually reaching the lit ring chars and smokes the truck")
	check(is_equal_approx(burner.fuel_mass_kg-before_fuel,.00273),"burner fuel retains the exact mass of the 3 ml oil portion")
	check(game.achievements.has_charred_truck() and not game.achievements.pending,"achievement is stored before its success banner")
	check(game.achievements.unlock_charred_truck()==0,"repeat unlocking is idempotent")
	var reopened=preload("res://modules/restaurant/storage/kitchen_achievements.gd").new(game.achievements.path)
	check(reopened.has_charred_truck(),"achievement survives a fresh store instance")
	if DisplayServer.get_name()!="headless":
		game._take_ingredient(game._definition("oil"))
		var held:RigidBody2D=world._held
		held.position=Vector2(850,430)
		held.rotation=0.0
		world._sync_held_foreground()
		world.process_mode=Node.PROCESS_MODE_DISABLED
		var monochrome:=await snap("charcoal-grilled-truck")
		var chroma:=0.0
		# Sample coloured original areas on both sides of the smoke, excluding UI.
		for uv:Vector2 in [Vector2(.08,.30),Vector2(.53,.34),Vector2(.95,.44),Vector2(.42,.60)]:
			var c:=monochrome.get_pixelv(Vector2i(uv*Vector2(monochrome.get_size())))
			chroma=maxf(chroma,maxf(c.r,maxf(c.g,c.b))-minf(c.r,minf(c.g,c.b)))
		check(chroma>.06,"the charred truck keeps a toasted ochre colour, chroma="+str(chroma))
		var hand_chroma:=0.0
		var scale:=Vector2(monochrome.get_size())/Vector2(1600,946)
		for y in range(int(360*scale.y),int(500*scale.y),2):
			for x in range(int(780*scale.x),int(920*scale.x),2):
				var c:=monochrome.get_pixel(x,y)
				hand_chroma=maxf(hand_chroma,maxf(c.r,maxf(c.g,c.b))-minf(c.r,minf(c.g,c.b)))
		check(world._held_foreground.visible and hand_chroma>.06,"the held oil proxy takes the same toasted ochre treatment, chroma="+str(hand_chroma))
		world.process_mode=Node.PROCESS_MODE_INHERIT
		game._return_to_storage(held,true)
	game._interact("trash")
	check(burner.charred,"cleanup cannot silently clear an enabled gas knob")
	game._change_heat("off")
	game._interact("trash")
	check(not burner.charred and burner.smoke==0 and game.achievements.has_charred_truck(),"heat off and cleanup restore colour without removing the earned achievement")
	game._show_notes()
	var earned:Label=game.modal.find_child("CharredTruckNotebookRecord",true,false)
	check(earned!=null and earned.text==("Unlocked: Charcoal-grilled Truck" if "--english" in OS.get_cmdline_user_args() else "已解锁：碳烤餐车"),"the earned achievement is readable later in the real kitchen notebook, in the selected language")
	game._close_modal()
	var failed=preload("res://modules/restaurant/storage/kitchen_achievements.gd").new("user://qa/burner/write-failure.json")
	DirAccess.make_dir_recursive_absolute(failed.path+".tmp")
	check(failed.unlock_charred_truck()==-1 and failed.pending and not failed.has_charred_truck(),"blocked save keeps achievement pending and reports no false success")
	DirAccess.remove_absolute(failed.path+".tmp")
	check(failed.unlock_charred_truck()==1 and not failed.pending,"the same pending achievement saves on retry")
	var paper_deadline := Time.get_ticks_msec() + 5400
	while is_instance_valid(toast) and Time.get_ticks_msec() < paper_deadline:
		await process_frame
	check(not is_instance_valid(toast), "paper fades out and leaves the kitchen")
	reopened=null
	failed=null
	world.audio.shutdown()
	var retirement_deadline:=Time.get_ticks_msec()+1000
	while world.audio.has_pending_playbacks() and Time.get_ticks_msec()<retirement_deadline:await process_frame
	game.queue_free();await process_frame;await process_frame
	for failure in failures:push_error(failure)
	print("%s: authored burner, water, oil, achievement, %d checks / %d failures"%["PASS" if failures.is_empty() else "FAIL",checks,failures.size()])
	quit(0 if failures.is_empty() else 1)
