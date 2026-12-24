extends SceneTree
const Host=preload("res://scripts/rebuild/final_playable.gd")
const Bag=preload("res://scripts/ui/bag_item_view.gd")
var game:Control
var checks:=0
var failures:Array[String]=[]
var out:=""
func _initialize():
	for arg:String in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
	if out.is_empty() or not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):quit(2);return
	run.call_deferred()
func check(ok:bool,message:String):
	checks+=1
	if not ok:failures.append(message);printerr(message)
func key(code:Key):
	for pressed:bool in [true,false]:
		var event:=InputEventKey.new();event.keycode=code;event.pressed=pressed;root.push_input(event,true)
		await process_frame
func click(control:Control)->void:
	var point := control.get_global_transform_with_canvas() * (control.size * .5)
	var move := InputEventMouseMotion.new()
	move.position = point
	move.global_position = point
	root.push_input(move,true)
	await process_frame
	for down: bool in [true,false]:
		var press := InputEventMouseButton.new()
		press.position = point
		press.global_position = point
		press.pressed = down
		press.button_index = MOUSE_BUTTON_LEFT
		root.push_input(press,true)
		await process_frame

func verify_center(node_name:String,label:String)->void:
	var art := game.modal.find_child(node_name,true,false) as Control if is_instance_valid(game.modal) else null
	check(art!=null,label+" opens the expected surface")
	if art==null:return
	var bounds:=Rect2(Vector2.ZERO,art.size)
	if node_name=="OpenedBackpackArtwork":
		bounds=Rect2(Bag.BAG_VISIBLE_ART.position-Bag.BAG_ART.position,Bag.BAG_VISIBLE_ART.size)
	var drawn := art.get_global_transform_with_canvas() * bounds
	var view := root.get_visible_rect()
	check(drawn.get_center().distance_to(view.get_center())<2,label+" center matches the rendered viewport")
	check(view.grow(-18).encloses(drawn),label+" keeps the entire surface inside the viewport")

func verify_daily_routes()->void:
	var journey = game.campaign.journey
	journey.state.evidence["notebook"]="Grandma’s notebook"
	for locale: String in ["zh","en"]:
		game.preferences.values.language=locale
		for day:int in range(1,6):
			journey.state.day=day
			game._post_office_room(day%2)
			root.size=Vector2i(1280,720) if day%2==1 else Vector2i(1440,900)
			var label := "%s day %d" % [locale,day]
			await create_timer(.38).timeout
			if day%2==1:await click(game.stage.find_child("OpenBag",true,false))
			else:await key(KEY_B)
			await create_timer(.23).timeout
			verify_center("OpenedBackpackArtwork",label+" from "+("HUD" if day%2==1 else "B"))
			root.size = Vector2i(1560,760)
			await process_frame
			verify_center("OpenedBackpackArtwork",label+" after resize")
			await key(KEY_M)
			await create_timer(.23).timeout
			await key(KEY_B)
			await create_timer(.30).timeout
			verify_center("OpenedBackpackArtwork",label+" after returning from the map")
			if day==1 or day==5:
				await key(KEY_J)
				await create_timer(.24).timeout
				check(is_instance_valid(game.modal) and game.modal.name=="GrandmaNotebook",label+" opens the carried notebook")
				await key(KEY_ESCAPE)
				await create_timer(.28).timeout
				verify_center("OpenedBackpackArtwork",label+" after putting away the notebook")
			if DisplayServer.get_name()!="headless" and day in [1,5]:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(out.path_join("%s_day_%d.png"%[locale,day]))
			if is_instance_valid(game.modal):
				var close:=game.modal.find_child("CloseBag",true,false) as Control
				if close:await click(close)
			await create_timer(.26).timeout
			check(not is_instance_valid(game.modal),label+" closes by pointer and can be opened again")
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_size=Vector2i(1920,1080)
	game.scale=Vector2(1.2,1.2)
	await key(KEY_B)
	await create_timer(.3).timeout
	verify_center("OpenedBackpackArtwork","fixed-resolution viewport")
	await key(KEY_ESCAPE)
	await create_timer(.3).timeout
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size=Vector2i(1600,900)
	game.scale=Vector2.ONE
func run():
	root.unfocusable=true;root.content_scale_size=Vector2i(1600,900);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	game=Host.new();game.allow_display_changes=false;root.add_child(game);game.size=Vector2(1600,900)
	game.core.new_game();game.campaign.journey.new_journey();game.campaign.journey.state.intro_seen=true
	game._post_office_room()
	for locale:String in ["zh","en"]:
		game.preferences.values.language=locale
		for width:int in [1280,1920,2560]:
			root.size=Vector2i(width,width*9/16)
			game._bag("",false,true)
			await create_timer(.3).timeout
			check(game._bag_entries.size()==1 and game._bag_slots.size()==1 and game._bag_entries[0].id=="campaign:childhood_photo",locale+" only the childhood photo is in the bag before handover "+str(width))
			var bag:Control=game.modal.find_child("OpenedBackpackArtwork",true,false)
			var selected:Control=game._bag_slots[game._bag_selected_index]
			var art:Control=game.modal.find_child("SelectedItemArtwork",true,false)
			check(game.modal.find_child("BagItemScroll",true,false).scroll_vertical==0,locale+" the single item does not need scrolling")
			check(bag.get_global_rect().encloses(selected.get_global_rect()),locale+" item stays inside bag "+str(width))
			check(art.get_global_rect().size.x>=200.0,locale+" keepsake keeps its readable design size "+str(width))
			check(game.modal.find_children("SelectedItemArtwork","Control",true,false).size()==1,locale+" only one selected object is drawn")
			var close:Control=game.modal.find_child("CloseBag",true,false)
			check(not close.get_global_rect().intersects(selected.get_global_rect()),locale+" close and object never overlap")
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join(locale+"_single_"+str(width)+".png"))
			await key(KEY_ESCAPE);await create_timer(.25).timeout
			check(not is_instance_valid(game.modal),locale+" Escape returns to scene")
	await verify_daily_routes()
	game.campaign.journey.state.day=1
	# Day-end directions live in the task sheet, including when the satchel is empty.
	var journey=game.campaign.journey
	for entry:Dictionary in journey.catalog.events:
		if int(entry.day)==int(journey.state.day):
			journey.state.events[entry.id].done=true
	journey.state.evidence.clear()
	journey.state.selected=""
	check(journey.day_complete(),"the postal round is actually finished")
	for locale:String in ["zh","en"]:
		game.preferences.values.language=locale
		for has_item:bool in [false,true]:
			if has_item:journey.state.evidence["notebook"]="Grandma’s notebook"
			else:journey.state.evidence.clear()
			game._bag("",false,true)
			await create_timer(.3).timeout
			var footer: Array = game.modal.find_children("*","Label",true,false).filter(func(label:Label):return "Rest upstairs" in label.text or "邮局二楼休息" in label.text)
			check(footer.is_empty(),locale+" no day-end footer in the bag")
			check((game._bag_entries.size()>0)==has_item,locale+" checks both empty and occupied bag")
			if not has_item:
				check(absf(game._bag_title_label.get_rect().get_center().y-516)<2,locale+" empty state is centered in the lining")
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join(locale+("_day_end_occupied.png" if has_item else "_day_end_empty.png")))
			await key(KEY_ESCAPE);await create_timer(.25).timeout
	# Many carried photos require real scrolling; focus must reveal the last.
	game.campaign.journey.state={}
	game._post_office_room()
	var directory:String=game._photo_directory();DirAccess.make_dir_recursive_absolute(directory)
	for index:int in 23:
		var pixels:=Image.create(160,90,false,Image.FORMAT_RGB8);pixels.fill(Color.from_hsv(index/23.0,.25,.85))
		pixels.save_png(directory.path_join("DearSomewhere_layout_%02d.png"%index))
	root.size=Vector2i(1280,720)
	game._bag_photos_visible=false;game._bag()
	await create_timer(.3).timeout
	check(game._bag_slots.size()==23,"every carried photo has one object hit area")
	check(game._bag_entries[0].label.ends_with("01") and game._bag_entries[22].label.ends_with("23"),"untitled prints can be told apart")
	var number:Label=game.modal.find_child("BagRowNumber",true,false)
	var prev:Button=game.modal.find_child("PreviousBagRow",true,false)
	var following:Button=game.modal.find_child("NextBagRow",true,false)
	check(number.text=="1 / 8" and prev.disabled and not following.disabled,"first row has no false previous action")
	await key(KEY_PAGEDOWN)
	await create_timer(.18).timeout
	check(game._bag_selected_index==3 and number.text=="2 / 8","PageDown moves focus by one row")
	var wheel:=InputEventMouseButton.new()
	wheel.position=Vector2(3,4)
	wheel.global_position=wheel.position
	wheel.pressed=true
	wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN
	root.push_input(wheel,true)
	await process_frame
	wheel.pressed=false
	root.push_input(wheel,true)
	check(number.text=="2 / 8","outside wheel cannot select a different item")
	wheel.position=game._bag_slots[4].get_global_rect().get_center()
	wheel.global_position=wheel.position
	wheel.pressed=true
	root.push_input(wheel,true)
	await process_frame
	wheel.pressed=false
	root.push_input(wheel,true)
	await create_timer(.16).timeout
	check(game._bag_selected_index==6 and number.text=="3 / 8","wheel advances one row without splitting the artwork")
	var pressed_arrows:=[0]
	prev.pressed.connect(func():pressed_arrows[0]+=1)
	await click(prev)
	await create_timer(.2).timeout
	check(pressed_arrows[0]==1,"one click reaches the paper arrow")
	check(number.text=="2 / 8","paper arrow restores the previous row, got "+number.text)
	await key(KEY_PAGEUP)
	await create_timer(.18).timeout
	check(game._bag_slots[0].has_focus() and prev.disabled,"return to the first object")
	var first:Button=game._bag_slots[1]
	check(not first.has_node("InteractionAccent"),"a bag object never gets the shared corner frame")
	var art:Control=first.artwork
	var hitbox:=first.get_global_rect()
	await RenderingServer.frame_post_draw
	var rest:Vector2=first._rest
	var move:=InputEventMouseMotion.new()
	move.position=root.get_final_transform()*first.get_global_rect().get_center()
	move.global_position=move.position
	Input.parse_input_event(move);await create_timer(.34).timeout
	check(art.position.y<rest.y and art.scale.is_equal_approx(Vector2.ONE) and hitbox.is_equal_approx(first.get_global_rect()),"hover lifts only the illustration")
	move=InputEventMouseMotion.new();move.position=Vector2(5,5);move.global_position=move.position
	Input.parse_input_event(move);await create_timer(.30).timeout
	check(art.position.is_equal_approx(rest) and art.scale.is_equal_approx(Vector2.ONE),"the illustration settles when the pointer leaves")
	var last:Button=game._bag_slots.back()
	var third:Button=game._bag_slots[20]
	third.grab_focus()
	await process_frame
	await key(KEY_PAGEDOWN)
	check(last.has_focus(),"short last row selects its nearest photo")
	await key(KEY_PAGEUP)
	check(third.has_focus(),"paging back past a short row restores the original column")
	last.grab_focus()
	await create_timer(.3).timeout
	var scroll:ScrollContainer=game.modal.find_child("BagItemScroll",true,false)
	# Compare the actual screen edges: a scaled, scrolled grid can accumulate
	# subpixel transform error even when its last row sits exactly on the clip.
	var visible_area:=root.get_final_transform()*scroll.get_global_rect()
	var final_item:=root.get_final_transform()*last.get_global_rect()
	var clip_pixels:=Rect2(visible_area.position.round(),Vector2.ZERO).expand(visible_area.end.round())
	var item_pixels:=Rect2(final_item.position.round(),Vector2.ZERO).expand(final_item.end.round())
	check(scroll.scroll_vertical>0 and clip_pixels.encloses(item_pixels),"keyboard reaches the final row without clipping")
	var tail:Rect2=game._bag_slots[21].get_global_rect().merge(last.get_global_rect())
	check(absf(tail.get_center().x-scroll.get_global_rect().get_center().x)<2,"two prints share the middle of the bag")
	check(game._bag_selected_index==22,"focus selects the actual final object")
	check(number.text=="8 / 8" and following.disabled and not prev.disabled,"partial final row is reachable")
	await key(KEY_PAGEDOWN)
	check(game._bag_slots[22].has_focus(),"last page never wraps or loses the selected photo")
	await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(out.path_join("many_scrolled.png"))
	await key(KEY_ENTER);await create_timer(.3).timeout
	check(game.modal.get("gallery_only")==true,"one Enter opens the focused physical photo")
	var photo_id:String=game._bag_entries[22].id
	await key(KEY_ESCAPE)
	await create_timer(.35).timeout
	verify_center("OpenedBackpackArtwork","return from a camera photo")
	check(game._bag_entries[game._bag_selected_index].id==photo_id,"return keeps the selected photo")
	game._close()
	game._bag_photos_visible=true
	game._bag()
	await create_timer(.30).timeout
	verify_center("BagPhotoGallery","photo gallery")
	await click(game.modal.find_child("BackToBag",true,false))
	await create_timer(.28).timeout
	verify_center("OpenedBackpackArtwork","return from the photo gallery")
	game.sound.shutdown();await create_timer(.6).timeout;game.queue_free();await process_frame;await process_frame
	FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures},"  "))
	print("BAG_OBJECT_LAYOUT ",checks," checks / ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)
