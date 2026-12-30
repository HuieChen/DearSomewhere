extends "res://tests/creative_workshops.gd"

# Staged days and isolated simulated window input. Player saves and device
# controls are off limits. Run once per language with a real renderer.
func snap(id:String)->void:
	await wait_for(.54)
	print(id," ",host.modal.name if is_instance_valid(host.modal) else host.view)
	await shot(id)
func clear_sheet()->void:
	var label:=str(host.modal.name) if is_instance_valid(host.modal) else "closed"
	await key(KEY_ESCAPE)
	await wait_for(.35)
	if is_instance_valid(host.modal):
		await wait_for(.4)
	if not check(not is_instance_valid(host.modal),"escape restores the game from "+label):
		host._close()
	await process_frame
func run()->void:
	if DisplayServer.get_name()=="headless" or out.is_empty() or not OS.get_user_data_dir().contains("workshop-qa") or AudioServer.get_driver_name()!="Dummy" or not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):
		quit(2)
		return
	root.unfocusable=true
	root.mode=Window.MODE_WINDOWED
	await process_frame
	root.position=Vector2i(-11000,-11000)
	root.size=Vector2i(960,540) if OS.get_cmdline_user_args().has("--small") else Vector2i(1600,900)
	await process_frame
	await process_frame
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	host=Host.new()
	host.allow_display_changes=false
	root.add_child(host)
	host.preferences.values.language="en" if english else "zh"
	host.core.new_game()
	var j=host.campaign.journey
	check(j.new_journey(),"new game")
	j.state.intro_seen=true
	j.state.day=2
	j.state.selected="offer"
	j.state.evidence.notebook="外婆的笔记本"
	for id in ["grandmother","mayor"]:
		j.state.events[id].done=true
		j.state.events[id].step=j.event(id).steps.size()
	j.state.events.offer.collected=true
	j.state.events.offer.step=1
	j.state.events.offer.work["1"]={"heard_referrals":["Maya","Mossner"]}
	j.state.attic["1"]=[0]
	j.state.briefings={"1":true,"2":true}
	for item:Dictionary in j.catalog.events:
		if item.id=="offer" or item.day>1:continue
		j.state.journal.append({"id":item.id,"day":item.day,"title":item.title,"text":""})
	host._post_office_room(0)
	await wait_for(.85)
	await snap("room")
	for day in [1,3,4,5]:
		j.state.day=day
		host._pause()
		await wait_for(.45)
		var sheet:Control=host.modal.get_node("PaperSheet")
		var stamp:Control=sheet.get_node("PostcardPrint")
		check(stamp.mouse_filter==Control.MOUSE_FILTER_IGNORE,"D%d print is passive"%day)
		for row in 3:
			var link:Control=sheet.get_node("SheetAction_%d"%row)
			check(link.position.x>250 and link.get_rect().end.x<=sheet.size.x and link.get_rect().end.y<sheet.size.y-20,"D%d row %d in its column"%[day,row])
		if not english:await shot("round_%d"%day)
		await key(KEY_ESCAPE)
		await wait_for(.36)
		check(not is_instance_valid(host.modal),"D%d keyboard return"%day)
	j.state.day=2
	host._pause()
	await snap("pause")
	check(host.modal.has_node("PaperSheet/PostcardPrint"),"pause postcard")
	await click_at(host.modal.get_node("PaperSheet/SheetAction_1").get_global_rect().get_center())
	await wait_for(.54)
	check(host.modal.find_child("Setting_reduced_motion",true,false)!=null,"pause opens settings")
	await key(KEY_ESCAPE)
	await wait_for(.5)
	check(host.modal.has_node("PaperSheet/PostcardPrint"),"back from settings")
	await clear_sheet()
	host.campaign.show_tasks()
	await snap("tasks")
	check(host.modal.find_child("OpenMailRecords",true,false)!=null,"mail records link")
	await clear_sheet()
	host._bag()
	await snap("bag")
	await clear_sheet()
	host._bag_photos_visible=true
	host._bag()
	await snap("photos")
	check(host.modal.find_child("AlbumCloth",true,false)!=null,"empty album")
	await click_at(host.modal.find_child("BackToBag",true,false).get_global_rect().get_center())
	check(not host._bag_photos_visible,"album returns to bag")
	await clear_sheet()
	host._bag_photos_visible=false
	host._map()
	await snap("map")
	check(host.modal.find_child("NoteEdges",true,false)!=null,"heard note on map")
	await clear_sheet()
	host.campaign.show_mail_records()
	await snap("journal")
	check(host.modal.find_child("SewnMargin",true,false)!=null,"journal binding")
	var swap:=host.modal.find_child("MorningChat",true,false) as Button
	if check(swap!=null,"morning line"):
		await click_at(swap.get_global_rect().get_center())
		await click_at(host.modal.find_child("NotesType",true,false).get_global_rect().get_center())
		await snap("reading")
	await clear_sheet()
	host._book()
	await snap("book")
	await clear_sheet()
	host._settings_page(false)
	await snap("settings")
	var caption:Control=host.modal.find_child("SettingLabel_reduced_motion",true,false)
	print("Reduced motion ",caption.get_rect())
	check(caption.get_rect().end.y<=770,"all label ink backed by the blue stationery")
	await clear_sheet()
	j.state.location="lookout"
	host.core.state.location="lookout"
	host._world("lookout")
	await wait_for(1.1)
	host._open_telescope()
	await wait_for(1.35)
	if check(is_instance_valid(host._observation),"lookout telescope"):
		var mount:Control=host._observation.find_child("TrackSky",true,false)
		await click_at(mount.get_global_rect().get_center())
		await snap("sky")
		check(host._observation.fixed_mount,"hold sky")
		await click_at(host._observation.find_child("FindStarChart",true,false).get_global_rect().get_center())
		await snap("catalogue")
		check(host._observation.find_child("StarChartSelection",true,false)!=null,"sky list")
		var scope:Control=host._observation
		var chooser:Control=scope.find_child("StarChartPage",true,false)
		var forward:Control=scope.find_child("NextStarChart",true,false)
		check(not mount.is_visible_in_tree(),"no hidden active finder keys")
		check(not chooser.get_global_rect().intersects(forward.get_global_rect()),"page picker and next key separate")
		await click_at(forward.get_global_rect().get_center())
		check(scope.catalog_page==1,"chart moves forward")
		await click_at(scope.find_child("PreviousStarChart",true,false).get_global_rect().get_center())
		check(scope.catalog_page==0,"chart moves back")
		await click_at(scope.find_child("FoldStarChart",true,false).get_global_rect().get_center())
		check(mount.is_visible_in_tree(),"back from star chart")
		await click_at(scope.find_child("ExplainNebula",true,false).get_global_rect().get_center())
		await snap("credit")
		check(not mount.is_visible_in_tree() and scope.find_child("NebulaProvenance",true,false)!=null,"credit sheet takes focus")
		await key(KEY_ESCAPE)
		await wait_for(.3)
		check(mount.is_visible_in_tree(),"escape restores controls")
		await click_at(scope.find_child("HideObservationUI",true,false).get_global_rect().get_center())
		check(not mount.is_visible_in_tree() and scope.ui_hidden,"unobstructed observation")
		await key(KEY_ESCAPE)
		await wait_for(.3)
		check(mount.is_visible_in_tree() and not scope.ui_hidden,"finder restores its keys")
		await click_at(scope.find_child("FindStarChart",true,false).get_global_rect().get_center())
		await key(KEY_C)
		await wait_for(.55)
		check(not mount.is_visible_in_tree() and not scope.object_title.is_visible_in_tree() and not is_instance_valid(scope.selector) and is_instance_valid(host.modal),"camera over chart has no overlay")
		await key(KEY_ESCAPE)
		await wait_for(.45)
		check(mount.is_visible_in_tree() and scope.object_title.is_visible_in_tree() and not is_instance_valid(host.modal),"camera returns to the unobstructed finder")
		await key(KEY_ESCAPE)
		await wait_for(.55)
	check(host.view=="world","return to town")
	if host.view=="world":
		host._camera()
		await wait_for(.45)
		var shutter:=host.find_child("CameraShutter",true,false) as Button
		if check(shutter!=null,"shutter"):
			await click_at(shutter.get_global_rect().get_center())
			await wait_for(1.5)
			await clear_sheet()
			host._bag_photos_visible=true
			host._bag()
			await wait_for(.6)
			await snap("prints")
			var photo:Control=host.modal.find_child("PhotoPrint",true,false)
			if check(is_instance_valid(photo),"new print"):
				var button:Control=photo.get_parent()
				check(button.get_global_rect().encloses(photo.get_global_rect()),"whole print is clickable")
				check(photo.get_global_rect().size.x>300,"first landscape print uses the spread")
				var favorite:Control=host.modal.find_child("PhotoFavoriteFilter",true,false)
				await click_at(favorite.get_global_rect().get_center())
				check(host.modal.find_child("EmptyPhotoPocket",true,false)!=null,"favorites empty state")
				favorite=host.modal.find_child("PhotoFavoriteFilter",true,false)
				await click_at(favorite.get_global_rect().get_center())
				check(host.modal.find_child("PhotoPrint",true,false)!=null,"clear filter restores print")
			await clear_sheet()
			check(not is_instance_valid(host.modal),"close album")
	finish()
