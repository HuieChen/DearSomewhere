extends SceneTree
## Exercise the real desk, its paper actions, receipts and redraws on an isolated save.
const Desk=preload("res://scripts/sharing/desk.gd")
const State=preload("res://scripts/campaign/five_day_state.gd")
const Week=preload("res://scripts/sharing/week.gd")
class Counter extends Control:
	var campaign:Dictionary
	var core={"state":{"minute":730}}
	var preferences={"values":{"language":"zh"}}
	var sound
	var recorded:Array=[]
	func play(cue:String)->void:
		recorded.append(cue)

var out:=""
var errors:=0
var passed:=0
var desk:Desk
var game:Counter
var letter:State
func _initialize()->void:
	_run.call_deferred()
func check(value:bool,key:String)->void:
	if not value:
		errors+=1
		print("DESK_FAIL ",key)
	else:passed+=1
func _check_packing_slot(id:String)->void:
	# Read the primary immediately, before any other routine can write it again.
	var loaded:=State.new()
	loaded.path=letter.path
	var ok:=loaded.load_journey() and not loaded.recovered_backup
	check(ok,"primary slot after closing "+id)
	if not ok:return
	var week:Dictionary=loaded.state.sharing_week
	check(week.done.has(id) and not week.ledger.has(str(desk.day)),"completed without sending "+id)
	var expected:Variant=JSON.parse_string(JSON.stringify(desk.w.drafts[id]))
	check(week.drafts.get(id)==expected,"exact arrangement on disk "+id)
	check(letter.state.sharing_week.done.has(id) and int(loaded.state.day)==desk.day,"in-memory journey matches "+id)

func tap(id:String)->void:
	var control:Button=desk.row.get_node_or_null(id)
	check(is_instance_valid(control) and control.is_visible_in_tree() and not control.disabled,id)
	if is_instance_valid(control):control.pressed.emit()
	if id=="SharingReady":
		desk._finish()
		if desk.key=="P02":
			check(desk.checkpoint_for_quit(),"close joins the in-flight save")
			_check_packing_slot("P02")
		var deadline:=Time.get_ticks_msec()+3000
		while desk.sealing and Time.get_ticks_msec()<deadline:await process_frame
		check(not desk.sealing,"finish settled")
	await process_frame
func snap(title:String)->void:
	await process_frame
	await RenderingServer.frame_post_draw
	var heading:Label=desk.row.find_child("ParcelSelected" if desk.view=="packing" and desk.key in Week.Boxes.BOXES else "PackingHeading",true,false)
	check(heading!=null and heading.get_global_rect().end.y<100 and heading.get_line_count()==1,"heading inside the paper "+title)
	var img:=root.get_texture().get_image()
	check(img.save_png(out.path_join(title+".png"))==OK,title)

func _check_fries(parent:Node)->void:
	var box:=parent.find_child("Carton",true,false) as TextureRect
	var fries:=parent.find_child("Fries",true,false) as Control
	check(box!=null and fries!=null and fries.is_visible_in_tree(),"the serving includes the fries and carton")
	if box:
		var art:=box.texture as AtlasTexture
		check(art!=null and art.atlas==Desk.Art.Comic.STASH and art.region==Rect2(262,8,244,239),"original red carton")

func _check_layer(box:Dictionary,index:int,cm:float)->void:
	var tray:=desk.row.get_node("DispatchBox") as Control
	var items:=tray.get_node("Contents") as Control
	var layer:Array=box.layers[index]
	check(tray.has_node("GiftTissue") and tray.has_node("BoxFrontWall"),"lined carton with a front lip")
	check(items.size.is_equal_approx(Vector2(box.width,box.depth)*cm),"same ruler on every layer")
	check(tray.position.x>=40 and tray.get_rect().end.x<=870 and tray.position.y-37>94 and tray.get_rect().end.y+14<728,"carton clears controls")
	check(desk.row.get_node("BoxLabel").text.contains("%d × %d × %d cm"%[box.width,box.depth,box.height]),"dimensions on the tag")
	var tabs:=tray.find_children("LayerTab*","Button",false,false)
	check(not desk.row.has_node("LayerIndex") and not desk.row.has_node("NextLayer") and not desk.row.has_node("PreviousLayer"),"no layer pager")
	check(tabs.size()==(0 if box.layers.size()==1 else box.layers.size()),"bookmarks only on stacked trays")
	for n in tabs.size():
		var tab:=tabs[n] as Button
		var label:String=str(n+1) if desk.english else ["一","二","三"][n]
		check(tab.text==label and tab.button_pressed==(index==n) and tab.get_node("Mark").visible==(index==n),"layer bookmark "+label)
		check(tab.get_rect().position.x>=items.get_rect().end.x and tray.position.x+tab.get_rect().end.x<desk.row.get_node("DispatchList").position.x,"bookmark clear of items and list")
		check(tab.position.y>=0 and tab.get_rect().end.y<=tray.size.y,"bookmark on box edge")
	check(items.find_children("Packed*","TextureRect",false,false).size()==layer.size(),"only one layer is visible")
	for i in layer.size():
		var piece:Dictionary=layer[i]
		var pic:=items.get_node_or_null("Packed%d_%s"%[i,piece.id]) as TextureRect
		check(pic!=null and pic.is_visible_in_tree(),"packed "+piece.id)
		if not pic:continue
		var rect:Rect2=piece.rect
		var axes:=pic.size if piece.turn==0 else Vector2(pic.size.y,pic.size.x)
		check((pic.position+pic.pivot_offset).is_equal_approx(rect.get_center()*cm) and axes.is_equal_approx(rect.size*cm),"footprint "+piece.id)
		check(Vector2.RIGHT.rotated(pic.rotation).is_equal_approx(Vector2.RIGHT.rotated(deg_to_rad(piece.angle))),"orientation "+piece.id)
		if piece.id=="fries":
			_check_fries(pic)
			await snap("packed-fries")
		else:check(pic.texture!=null,"art "+piece.id)

func _review(day:int)->void:
	var before:=desk.w.duplicate(true)
	var boxes:=Desk.Dispatch.plan(desk.w,day)
	var manifest:=desk.row.get_node("DispatchList/Manifest") as RichTextLabel
	var bar:=manifest.get_v_scroll_bar()
	var scrolls:=bar.max_value>bar.page+1.0
	check(manifest.scroll_active and manifest.clip_contents,"scrollable list")
	if scrolls:
		await tap("DispatchList/NotesDown")
		check(bar.value>0,"scroll past the first page")
	var offset:=bar.value
	check(not boxes.is_empty() and desk.row.has_node("DispatchBox"),"actual packed parcels on day %d"%day)
	if boxes.is_empty() or not desk.row.has_node("DispatchBox"):return
	var cm:float=desk.row.get_node("DispatchBox/Contents").size.x/boxes[0].width
	var largest:=Vector2.ZERO
	for parcel:Dictionary in boxes:largest=largest.max(Vector2(parcel.width,parcel.depth))
	check(is_equal_approx(cm,minf(800.0/largest.x,544.0/largest.y)),"use the full preview area")
	check(desk.row.has_node("NextBox")== (boxes.size()>1) and desk.row.has_node("PreviousBox")== (boxes.size()>1),"only multiple boxes have arrows")
	var total:=0
	for b in boxes.size():
		if b>0:await tap("NextBox")
		var box:Dictionary=boxes[b]
		total+=Desk._box_count(box)
		if boxes.size()>1:check(desk.row.get_node("BoxLabel").text.begins_with("%d / %d "%[b+1,boxes.size()]),"displayed box")
		var first:=0
		while first+1<box.layers.size() and box.layers[first].is_empty():first+=1
		await _check_layer(box,first,cm)
		if day==3 and b==1:await snap("next-box")
		if box.layers.size()>1:
			# Jump straight to the last layer, then return to the first.
			for n in range(box.layers.size()-1,-1,-1):
				if n==first:continue
				await tap("DispatchBox/LayerTab%d"%(n+1))
				await _check_layer(box,n,cm)
				if day==3 and b==0 and n==1:await snap("record-layer")
			await tap("DispatchBox/LayerTab%d"%(first+1))
			var page:=desk.row.get_node("DispatchBox/Contents")
			await tap("DispatchBox/LayerTab%d"%(first+1))
			check(page==desk.row.get_node("DispatchBox/Contents") and desk.row.get_node("DispatchBox/LayerTab%d"%(first+1)).button_pressed,"retapping leaves the same layer selected")
	if boxes.size()>1:
		await tap("NextBox")
		await tap("PreviousBox")
		check(desk.row.get_node("BoxLabel").text.begins_with("%d / %d "%[boxes.size(),boxes.size()]),"previous box wraps")
	check(total==[0,14,22,15,19,1][day],"count contents once without packaging")
	check(is_equal_approx(bar.value,offset),"looking in other boxes keeps the list position")
	if scrolls:await tap("DispatchList/NotesUp")
	check(desk.w==before and not desk.w.ledger.has(str(day)),"looking never seals or rearranges")

# Show each insert in the actual desk, including its action bar. Switching
# views must not repack, move other layers, or write a second draft.
func _check_visible_layers()->void:
	var board:Control=desk.table
	var gestures=preload("res://tests/sharing_gestures.gd")
	var pose:Dictionary=board.snapshot().duplicate(true)
	var deadline:=Time.get_ticks_msec()+2500
	while desk.queued and Time.get_ticks_msec()<deadline:
		await process_frame
	var digest:=FileAccess.get_sha256(letter.path)
	check(not desk.queued and not digest.is_empty() and not is_instance_valid(desk.error),"placement committed before switching inserts")
	for slot:String in ["a","a2","a3"]:
		var tab:=board.find_child("PackingLayer_"+slot,true,false) as Button
		if not check_tab(tab,slot):return
		var point:Vector2=tab.get_global_transform_with_canvas()*(tab.size*0.5)
		await gestures._gesture(self,point,point)
		check(tab.get_meta("selected",false) and board.ready_to_seal(),"current layer stays ready "+slot)
		check(not desk.queued and board.snapshot()==pose and FileAccess.get_sha256(letter.path)==digest,"no extra changes on layer "+slot)
		for id:String in Week.Boxes.MANIFEST.P03:
			var piece:=board.find_child("Parcel_"+id,true,false) as Control
			check(is_instance_valid(piece) and piece.is_visible_in_tree()==(pose.items[id].parent==slot),"only the active layer "+slot+" "+id)
		await snap("P03-"+slot)

func check_tab(tab:Button,slot:String)->bool:
	var present:=is_instance_valid(tab) and tab.is_visible_in_tree() and not tab.disabled
	check(present,"usable side tab "+slot)
	return present

func _run()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
	if not out.is_absolute_path() or out.contains("://") or AudioServer.get_driver_name()!="Dummy" or FileAccess.file_exists(out.path_join("desk.json")):
		quit(2)
		return
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1280,720)
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	letter=State.new()
	letter.path=out.path_join("desk.json")
	check(letter.new_journey(),"open")
	game=Counter.new()
	root.add_child(game)
	game.sound=game
	game.size=Vector2(1600,900)
	game.campaign={"journey":letter}
	if "--lang=en" in OS.get_cmdline_user_args():game.preferences.values.language="en"
	# This fixture starts after the first signed delivery.
	letter.state.events.mayor.step=letter.event("mayor").steps.size()
	letter.state.events.mayor.done=true
	for day in range(1,5):
		letter.state.day=day
		letter.state["briefings"]={str(day):true}
		desk=Desk.new()
		Desk.UI.place(desk,game,Rect2(0,0,1600,900))
		desk.setup(game,"office","")
		await snap("day%d"%day)
		await tap("SharingDeposits")
		for i in Week.groups(day).size():
			var code:=desk.key
			if code in ["G03","G05","G07","G08","G10","G18"]:await snap(code)
			var pick:=desk.row.find_child("Inspect_*",false,false)
			check(is_instance_valid(pick),"inspectable "+code)
			if is_instance_valid(pick):
				await tap(str(pick.name))
				if code=="G10":
					_check_fries(desk.row.get_node("Closeup"))
					await snap("fries")
				if desk.row.has_node("FlipItem"):
					await tap("FlipItem")
					if code=="G04":await snap("badge-back")
				await tap("ReturnToNote")
				check(desk.key==code and desk.view=="deposits","back to same card "+code)
			await tap("NextDonation")
		await tap("BackToTray")
		var jobs:Array=Week.TASKS[day].duplicate()
		if day==4:jobs.append("P06b")
		for id:String in jobs:
			await tap("Pack"+id)
			await snap(id)
			if "--qa-sharing-help" in OS.get_cmdline_user_args():
				await tap("SharingHelp")
			else:
				var solved:=await preload("res://tests/sharing_gestures.gd").solve(desk.table,id,desk.english or id=="P03")
				check(solved,"real controls "+id)
				check(not is_instance_valid(desk.error),"no save failure after "+id)
				if not solved or is_instance_valid(desk.error):
					print("DESK_STATE ",id," valid=",Week.valid(desk.w,day)," unlocked=",Week.unlocked(letter.state)," pose=",desk.table.snapshot())
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png(out.path_join("blocked-"+id+".png"))
					game.queue_free()
					await process_frame
					quit(1)
					return
				if id=="P03":await _check_visible_layers()
			await tap("SharingReset")
			await tap("SharingUndo")
			check(desk.table.ready_to_seal(),"undo "+id)
			if id=="P03":
				var slot:=letter.path
				var prior:=FileAccess.get_sha256(slot)
				letter.path=slot.path_join("blocked.json")
				await tap("SharingReady")
				check(desk.view=="packing" and is_instance_valid(desk.error) and not letter.state.sharing_week.done.has(id),"failed finish keeps the box and withholds the receipt")
				check(not desk.checkpoint_for_quit() and FileAccess.get_sha256(slot)==prior,"blocked finish cannot change the primary file")
				letter.path=slot
				if is_instance_valid(desk.error):desk.error.get_node("SharingRetry").pressed.emit()
				await process_frame
				_check_packing_slot("P03")
			else:
				await tap("SharingReady")
			check(desk.view=="home" and letter.state.sharing_week.done.has(id),"ready "+id)
		await tap("Pack"+str(jobs[0]))
		await tap("SharingReset")
		await tap("SharingUndo")
		check(desk.w.done.has(jobs[0]),"undo restores a finished package")
		await tap("CloseSharing")
		await tap("SharingDispatch")
		await snap("confirmation%d"%day)
		await _review(day)
		await tap("SealSharingParcel")
		check(Week.receive(letter.state.sharing_week,day),"received %d"%day)
		check(letter.save(),"saved %d"%day)
		game.remove_child(desk)
		desk.queue_free()
		await process_frame
	letter.state.day=5
	letter.state["briefings"]={"5":true}
	desk=Desk.new()
	Desk.UI.place(desk,game,Rect2(0,0,1600,900))
	desk.setup(game,"office","")
	await snap("day5")
	var saved:Dictionary=letter.state.sharing_week.duplicate(true)
	var missed:Dictionary=saved.ledger["1"].duplicate(true)
	missed.delivered_at=0
	check(desk._receipt_state(missed)==("Unconfirmed" if desk.english else "等候签收"),"unconfirmed is not a return")
	for obj:Dictionary in missed.items:obj.returned=true
	check(desk._receipt_state(missed)==("Returned" if desk.english else "退回邮局"),"every item in this batch returned")
	for lot:Dictionary in letter.state.sharing_week.ledger.values():lot.returned=true
	check(letter.sharing_waiting() and not letter.open_sharing_reply(),"no letter for a return")
	desk.w=letter.state.sharing_week.duplicate(true)
	desk._home()
	check(desk.view=="receipts","missing stamps show the waybill first")
	await snap("slips")
	await tap("RetryDelivery")
	check(not letter.sharing_waiting() and letter.state.sharing_week.reply.is_empty(),"handover does not read the reply")
	check(letter.state.sharing_week==saved,"same items and receipts")
	desk._home()
	check(not desk.row.has_node("SharingDispatch"),"nothing to leave yet")
	await tap("SharingWrite")
	desk.typing.text="Anne\n".repeat(30).strip_edges()
	await tap("EncloseNote")
	await tap("SharingDispatch")
	await process_frame
	check(desk.row.has_node("DispatchTray") and not desk.row.has_node("DispatchBox"),"note alone needs no carton")
	await tap("DispatchList/NotesDown")
	check(desk.row.get_node("DispatchList/Manifest").get_v_scroll_bar().value>0,"long note scrolls")
	await tap("ReviewDispatch")
	await tap("SharingWrite")
	desk.typing.text=""
	await tap("SimpleNote")
	check(desk.typing.text==Week.Letters.data.samples[1][int(desk.english)],"card-only note makes no promise")
	await tap("KeepDraft")
	await tap("SharingExtras")
	await tap("KeepOrSendGift")
	check(letter.state.sharing_week.bag.has("C04"),"collect one spare")
	await tap("KeepOrSendGift")
	await tap("KeepGift")
	await tap("SharingDispatch")
	await snap("confirmation5")
	await _review(5)
	await tap("SealSharingParcel")
	check(letter.state.sharing_week.ledger.has("5") and not Week.receive(letter.state.sharing_week,5),"next post only")
	check(not Week.credited(letter.state.sharing_week).has("C04"),"no retrospective credit")
	check(game.recorded.size()>=9,"sounds emitted")
	print("SHARING_DESK ",passed,"/",errors)
	game.queue_free()
	await process_frame
	quit(int(errors>0))

