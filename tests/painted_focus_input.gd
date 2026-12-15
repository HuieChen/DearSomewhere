extends SceneTree
## Exercise the live office door, then a release-activated control using
## the same feedback component. Keep the QA hold away from scene triggers.
var out := OS.get_environment("SHOP_QA_DIR")
var lang := OS.get_environment("SHOP_QA_LANG")
var issues:Array[String] = []
var checks := 0

func _initialize()->void:
	var patch:=OS.get_environment("SHOP_QA_PATCH")
	if out.is_empty() or lang not in ["zh","en"] or not "--final-save=user://qa/shops.json" in OS.get_cmdline_user_args():
		quit(2)
		return
	if not patch.is_empty() and not ProjectSettings.load_resource_pack(patch,true):
		quit(3)
		return
	create_timer(38.).timeout.connect(func():quit(8))
	run.call_deferred()

func check(ok:bool,what:String)->void:
	checks+=1
	if not ok: issues.append(what)

func point(p:Vector2,action:String)->void:
	var event:InputEventMouse
	if action in ["down","up"]:
		var b:=InputEventMouseButton.new()
		b.button_index=MOUSE_BUTTON_LEFT
		b.pressed=action=="down"
		event=b
	else:event=InputEventMouseMotion.new()
	event.position=p
	event.global_position=p
	event.button_mask=MOUSE_BUTTON_MASK_LEFT if action in ["down","drag"] else 0
	root.push_input(event,true)
	await create_timer(.21).timeout

func run()->void:
	change_scene_to_file("res://scenes/final_slice.tscn")
	await scene_changed
	var host=current_scene
	host.allow_display_changes=false
	root.size=Vector2i(960,540) if lang=="en" else Vector2i(1280,720)
	host.preferences.values.language=lang
	host.core.new_game()
	host.campaign.journey.new_journey()
	host.campaign.journey.state.intro_seen=true
	for day in range(1,6):
		host.campaign.journey.state.day=day
		host._post_office_room(0)
		await create_timer(.4).timeout
		var door:Button=host.stage.get_node("PostOfficeExit")
		var cue=door.get_node("InteractionAccent")
		await point(door.get_global_rect().get_center(),"move")
		check(cue.amount>.95,"hover "+str(day))
		if day==1:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out+"/door.png")
		var edge:Rect2=door.get_global_rect()
		print("DOOR_BOUNDS ",edge)
		await point(Vector2(edge.end.x+96.0,edge.get_center().y),"move")
		check(cue.amount<.01,"leave "+str(day))
		door.grab_focus()
		await create_timer(.2).timeout
		check(cue.amount>.95,"focus "+str(day))
		door.release_focus()
		await create_timer(.18).timeout
		check(cue.amount<.01,"defocus "+str(day))
	var button:=Button.new()
	button.position=Vector2(620,360)
	button.size=Vector2(260,140)
	button.set_meta("feedback_light",Rect2(15,15,200,110))
	host.add_child(button)
	await process_frame
	var cue=button.get_node("InteractionAccent")
	var p:=button.get_global_rect().get_center()
	var away:=p+Vector2(254,0)
	await point(p,"move")
	await point(p,"down")
	check(cue.held and absf(cue.amount-.62)<.02,"pressed")
	await point(away,"drag")
	check(cue.amount<.01,"drag away")
	await point(p,"drag")
	check(cue.amount>.55,"drag back")
	await point(p,"up")
	await point(away,"move")
	check(not cue.held and cue.amount<.01,"click does not strand the highlight")
	var key:=InputEventKey.new()
	key.keycode=KEY_SHIFT
	key.pressed=true
	root.push_input(key,true)
	await create_timer(.2).timeout
	check(button.has_focus() and cue.amount>.95,"keyboard takes over")
	await point(away+Vector2(2,1),"move")
	check(cue.amount<.01,"pointer takes over")
	await point(p,"move")
	await point(p,"down")
	root.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	check(not cue.held and cue.amount==0.0,"lost window focus")
	await point(away,"up")
	print("PAINTED_FOCUS ",lang," ",checks," ",issues)
	quit(0 if issues.is_empty() else 1)
