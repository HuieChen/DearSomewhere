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
func tap(id:String)->void:
	var control:Button=desk.row.get_node_or_null(id)
	check(is_instance_valid(control) and control.is_visible_in_tree() and not control.disabled,id)
	if is_instance_valid(control):control.pressed.emit()
	await process_frame
func snap(title:String)->void:
	await process_frame
	await RenderingServer.frame_post_draw
	var heading:Label=desk.row.find_child("PackingHeading",true,false)
	check(heading!=null and heading.get_global_rect().end.y<100 and heading.get_line_count()==1,"heading inside the paper "+title)
	var img:=root.get_texture().get_image()
	check(img.save_png(out.path_join(title+".png"))==OK,title)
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
			var pick:=desk.row.find_child("Inspect_*",false,false)
			check(is_instance_valid(pick),"inspectable "+code)
			if is_instance_valid(pick):
				await tap(str(pick.name))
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
				var solved:=await preload("res://tests/sharing_gestures.gd").solve(desk.table,id)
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
			await tap("SharingReset")
			await tap("SharingUndo")
			check(desk.table.ready_to_seal(),"undo "+id)
			await tap("SharingReady")
			check(desk.view=="home" and letter.state.sharing_week.done.has(id),"ready "+id)
		await tap("Pack"+str(jobs[0]))
		await tap("SharingReset")
		await tap("SharingUndo")
		check(desk.w.done.has(jobs[0]),"undo restores a finished package")
		await tap("CloseSharing")
		await tap("SharingDispatch")
		await snap("confirmation%d"%day)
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
	await tap("SealSharingParcel")
	check(letter.state.sharing_week.ledger.has("5") and not Week.receive(letter.state.sharing_week,5),"next post only")
	check(not Week.credited(letter.state.sharing_week).has("C04"),"no retrospective credit")
	check(game.recorded.size()>=9,"sounds emitted")
	print("SHARING_DESK ",passed,"/",errors)
	game.queue_free()
	await process_frame
	quit(int(errors>0))

