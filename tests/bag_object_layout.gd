extends SceneTree
const Host=preload("res://scripts/rebuild/final_playable.gd")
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
			check(bag.get_global_rect().encloses(selected.get_global_rect()),locale+" item stays inside bag "+str(width))
			check(art.get_global_rect().size.x>=200.0,locale+" keepsake keeps its readable design size "+str(width))
			check(game.modal.find_children("SelectedItemArtwork","Control",true,false).size()==1,locale+" only one selected object is drawn")
			var close:Control=game.modal.find_child("CloseBag",true,false)
			check(not close.get_global_rect().intersects(selected.get_global_rect()),locale+" close and object never overlap")
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join(locale+"_single_"+str(width)+".png"))
			await key(KEY_ESCAPE);await create_timer(.25).timeout
			check(not is_instance_valid(game.modal),locale+" Escape returns to scene")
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
	var last:Button=game._bag_slots.back();last.grab_focus()
	await create_timer(.3).timeout
	var scroll:ScrollContainer=game.modal.find_child("BagItemScroll",true,false)
	check(scroll.scroll_vertical>0 and scroll.get_global_rect().encloses(last.get_global_rect()),"keyboard reaches the final row without clipping")
	check(game._bag_selected_index==22,"focus selects the actual final object")
	await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(out.path_join("many_scrolled.png"))
	await key(KEY_ENTER);await create_timer(.3).timeout
	check(game.modal.get("gallery_only")==true,"one Enter opens the focused physical photo")
	game.sound.shutdown();await create_timer(.6).timeout;game.queue_free();await process_frame;await process_frame
	FileAccess.open(out.path_join("receipt.json"),FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures},"  "))
	print("BAG_OBJECT_LAYOUT ",checks," checks / ",failures.size()," failures")
	quit(0 if failures.is_empty() else 1)
