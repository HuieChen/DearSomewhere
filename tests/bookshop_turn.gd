extends SceneTree
## Rendered reader input in an isolated profile. Pass -- --qa-out=<folder> [--english].
const Desk=preload("res://scripts/bookshop/desk.gd")
var desk:Desk
var out:=""
var checks:=0
var errors:Array[String]=[]
var turns:=0
var book:=""
var binding:=""
var rtl:=false
var anchors:Array[Dictionary]=[]
var cursor:=Vector2.ZERO

func _initialize()->void:
	for arg:String in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
	if not OS.get_user_data_dir().replace("\\","/").contains("/isolated/") or out.is_empty() or DisplayServer.get_name()=="headless":
		push_error("Use an isolated APPDATA, a graphical display and --qa-out=<folder>")
		quit(2)
		return
	if DirAccess.make_dir_recursive_absolute(out)!=OK:
		push_error("Cannot create "+out)
		quit(2)
		return
	run.call_deferred()

func check(ok:bool,label:String)->bool:
	checks+=1
	if not ok:
		errors.append(binding+" "+label)
		push_error(errors.back())
	return ok

func capture(label:String)->void:
	await RenderingServer.frame_post_draw
	var path:=out.path_join(binding+"-"+label+".png")
	check(root.get_texture().get_image().save_png(path)==OK,"capture "+path)
	print("TURN_FRAME ",path," ",Engine.get_process_frames())

func settle()->void:
	# Engine time may run faster than the reader's wall-clock input guard.
	var start:=Time.get_ticks_msec()
	await create_timer(.45).timeout
	while Time.get_ticks_msec()-start<=130 or Time.get_ticks_msec()<=desk.next_turn:
		if Time.get_ticks_msec()-start>2500:
			check(false,"page turn did not unlock")
			return
		await process_frame

func move(point:Vector2,held:=false)->void:
	var e:=InputEventMouseMotion.new()
	e.position=point
	e.global_position=point
	e.relative=point-cursor
	e.button_mask=MOUSE_BUTTON_MASK_LEFT if held else 0
	cursor=point
	root.push_input(e,true)

func button(down:bool,index:MouseButton=MOUSE_BUTTON_LEFT,canceled:=false)->void:
	var e:=InputEventMouseButton.new()
	e.position=cursor
	e.global_position=cursor
	e.button_index=index
	e.pressed=down
	e.canceled=canceled
	e.button_mask=MOUSE_BUTTON_MASK_LEFT if down and index==MOUSE_BUTTON_LEFT else 0
	root.push_input(e,true)

func key(code:Key)->void:
	for down:bool in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=code
		e.physical_keycode=code
		e.pressed=down
		root.push_input(e,true)
		await process_frame

func press_control(id:String)->bool:
	var target:=desk.canvas.get_node_or_null(id) as Button
	if not check(is_instance_valid(target) and target.is_visible_in_tree() and not target.disabled,"visible "+id):return false
	move(target.get_global_rect().get_center())
	button(true)
	await process_frame
	return true

func matches(value:Variant,expected:Dictionary)->bool:
	# A disk round trip converts numeric offsets to floats. Compare every field.
	return value is Dictionary and JSON.parse_string(JSON.stringify(value))==JSON.parse_string(JSON.stringify(expected))

func at_page(p:int,count:int,label:String,held:=false)->bool:
	if not check(desk.route.screen=="reader" and desk.route.get("id")==book and desk.route.get("p")==p,label+" spread "+str(p)):return false
	var expected:=anchors[p]
	check(matches(desk.route.anchor,expected) and matches(desk.lib.data.anchors.get(binding),expected),label+" current and remembered anchor")
	check(turns==count,label+" journal_turn count "+str(count)+" got "+str(turns))
	if held:return true
	check(desk.drag.is_empty() and desk.turning==null,label+" clear after release")
	var saved:=Desk.Library.new(desk.lib.path)
	check(not saved.blocked and not saved.recovered and saved.data.last==book and matches(saved.data.anchors.get(binding),expected),label+" saved anchor")
	for id:String in ["Prev","Next"]:
		var target:=desk.canvas.get_node_or_null(id) as Button
		var available:=p>0 if id=="Prev" else p+1<anchors.size()
		check(is_instance_valid(target)==available,label+" boundary "+id)
		if target:check((target.get_global_rect().get_center().x<desk.size.x*.5)==((id=="Next")==rtl),label+" physical side "+id)
	if rtl:
		var leaf:=p*2
		var recto:=desk.canvas.get_node_or_null("Imprint"+str(leaf)) as TextureRect
		check(is_instance_valid(recto) and recto.texture!=null and recto.get_global_rect().get_center().x>desk.size.x*.5,label+" first scanned leaf on right")
		var verso:=desk.canvas.get_node_or_null("Imprint"+str(leaf+1)) as TextureRect
		if leaf+1<Desk.Editions.edition(binding).length:
			check(is_instance_valid(verso) and verso.texture!=null and verso.get_global_rect().get_center().x<desk.size.x*.5,label+" second scanned leaf on left")
		else:check(verso==null,label+" no extra scanned leaf")
	else:
		for part:Dictionary in desk.route.pages[p].parts:
			var text:=desk.canvas.get_node_or_null("Paragraph"+str(part.index)) as RichTextLabel
			check(is_instance_valid(text) and text.is_visible_in_tree() and text.get_parsed_text()==part.text,label+" paragraph "+str(part.index))
	return true

func drag_page(label:String,p:int,delta:int,distances:Array,commit:bool,frames:=false)->bool:
	var before:=turns
	var signature:=FileAccess.get_sha256(desk.lib.path)
	if not await press_control("Next" if delta>0 else "Prev"):return false
	var start:=cursor
	var direction:=delta if rtl else -delta
	var frame:=0
	for distance:int in distances:
		var from:=cursor
		var to:=start+Vector2(direction*distance,-minf(distance*.15,90.))
		var steps:=ceili(from.distance_to(to)/40.)
		for i in steps:
			move(from.lerp(to,float(i+1)/steps),true)
			await process_frame
		if not at_page(p,before,label+" held "+str(distance),true):return false
		if distance>=180 and not desk.lib.data.settings.get("reduce",false):
			check(is_instance_valid(desk.turning),label+" sheet follows pointer")
		if frames:await capture(label+"-%02d-%04d"%[frame,distance])
		frame+=1
	check(FileAccess.get_sha256(desk.lib.path)==signature,label+" no write while held")
	if label=="escape":await key(KEY_ESCAPE)
	if label=="focus":desk.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	button(false,MOUSE_BUTTON_LEFT,label=="canceled")
	await settle()
	if not commit:check(FileAccess.get_sha256(desk.lib.path)==signature,label+" no write on cancel")
	if frames:await capture(label+"-released")
	return at_page(p+delta if commit else p,before+int(commit),label)

func advance(label:String,p:int,change:bool,code:Key=KEY_NONE)->bool:
	var before:=turns
	if code!=KEY_NONE:await key(code)
	elif label.begins_with("wheel"):
		var index:=MOUSE_BUTTON_WHEEL_DOWN if label=="wheel-down" else MOUSE_BUTTON_WHEEL_UP
		move(Vector2(1150,470))
		button(true,index)
		button(false,index)
	else:
		if not await press_control(label):return false
		button(false)
	if desk.lib.data.settings.get("reduce",false):check(desk.turning==null,label+" reduced motion")
	await settle()
	return at_page(p,before+int(change),label)

func exercise(id:String,english:bool)->void:
	book=id
	rtl=id=="040"
	desk.en=english
	binding=desk.edition_key(id)
	if not check(desk.can_read(id),"available"):return
	if rtl:
		var info:=Desk.Editions.edition(binding)
		if not check(binding=="040-zh" and info.has("folio") and info.rtl,"RTL facsimile"):return
	desk.inspect(id)
	await process_frame
	if not await press_control("ReadTab"):return
	button(false)
	await settle()
	if not check(desk.route.screen=="reader" and desk.route.pages.size()>=3,"open reader"):return
	anchors.clear()
	for spread:Dictionary in desk.route.pages:anchors.append(spread.anchor.duplicate())
	if not at_page(0,turns,"open"):return
	await capture("open")
	if not await advance("before-first",0,false,KEY_PAGEUP):return
	if not await drag_page("short",0,1,[42],false):return
	if not await drag_page("return",0,1,[350,680,350,0],false,true):return
	for cause:String in ["escape","focus","canceled"]:
		if not await drag_page(cause,0,1,[350,680],false):return
	if not rtl:
		check(not desk.lib.data.seen.get("turn",false) and desk.canvas.get_node("Next").text.contains("Next" if english else "翻页"),"cancel keeps the first corner hint")
	if not await drag_page("forward",0,1,[180,350,680,930],true,true):return
	check(desk.lib.data.seen.get("turn",false),"the first full turn teaches the control")
	if not await drag_page("reverse",1,-1,[180,350,680,930],true,true):return
	check(desk.canvas.get_node("Next").text.length()==1,"returning to the first page does not repeat the prompt")
	if not await drag_page("release",0,1,[180,350,680],true):return
	if not await advance("wheel-down",2,true):return
	if not await advance("wheel-up",1,true):return
	if not await advance("page-up",0,true,KEY_PAGEUP):return
	if not await advance("page-down",1,true,KEY_PAGEDOWN):return
	if not await advance("Prev",0,true):return
	if not await advance("Next",1,true):return
	if not await advance("direction-back",0,true,KEY_RIGHT if rtl else KEY_LEFT):return
	if not await advance("direction-forward",1,true,KEY_LEFT if rtl else KEY_RIGHT):return
	desk.lib.data.settings.reduce=true
	desk.canvas.get_node("Next").grab_focus()
	if not await advance("enter",2,true,KEY_ENTER):return
	if desk.canvas.has_node("Next"):
		check(root.gui_get_focus_owner()==desk.canvas.get_node("Next"),"reduced motion keeps the keyboard on Next")
	else:
		check(root.gui_get_focus_owner()==desk.canvas,"at the last page Enter cannot close the book")
	if not await advance("Prev",1,true):return
	desk.lib.data.settings.reduce=false
	await key(KEY_ESCAPE)
	if not check(desk.route.screen=="inspect","return to cover"):return
	desk.lib=Desk.Library.new(desk.lib.path)
	desk.lib.data.settings.reduce=false
	if not await press_control("ReadTab"):return
	button(false)
	await settle()
	if not at_page(1,turns,"resume"):return
	await capture("resume")
	if rtl:
		# The last spread of this 65-leaf volume has only one printed side.
		var rail:Rect2=desk.canvas.get_node("ReadProgress").get_global_rect()
		var before:=turns
		move(Vector2(rail.end.x-4,rail.get_center().y))
		button(true)
		button(false)
		await settle()
		if not at_page(anchors.size()-1,before+1,"last spread"):return
		await capture("last")
		if not await advance("after-last",anchors.size()-1,false,KEY_PAGEDOWN):return
		if not await drag_page("back-from-last",anchors.size()-1,-1,[350,930],true,true):return
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)

func inspect_facing_leaf()->void:
	desk.en=false
	desk.inspect("040")
	await process_frame
	if not await press_control("ReadTab"):return
	button(false)
	await settle()
	if not await press_control("Leaf1"):return
	button(false)
	await settle()
	check(desk.route.get("focused_leaf")==1,"magnify facing page")
	await key(KEY_ESCAPE)
	await settle()
	check(desk.route.p==0 and not desk.lib.data.seen.get("turn",false),"magnification is not a turn")
	check(desk.canvas.get_node("Next").text.begins_with("◀  翻页"),"left corner still teaches the first turn")
	if not await press_control("Leaf1"):return
	button(false)
	await settle()
	desk.canvas.get_node("Next").grab_focus()
	for leaf in [2,3]:
		await key(KEY_ENTER)
		await settle()
		check(desk.route.get("focused_leaf")==leaf and root.gui_get_focus_owner()==desk.canvas.get_node_or_null("Next"),"keep Enter focused on leaf "+str(leaf))
	check(Desk.Library.new(desk.lib.path).data.seen.get("turn",false),"single leaf navigation saves the learned hint")
	for step in 3:await key(KEY_ESCAPE)

func run()->void:
	root.unfocusable=true
	root.content_scale_size=Vector2i(1600,900)
	root.size=Vector2i(960,540) if "--english" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	desk=Desk.new()
	desk.lib=Desk.Library.new("user://turn-"+Desk.Library.uid()+".json")
	desk.cue.connect(func(kind:String):
		if kind=="journal_turn":turns+=1)
	root.add_child(desk)
	desk.size=Vector2(1600,900)
	await inspect_facing_leaf()
	desk.lib=Desk.Library.new("user://turn-"+Desk.Library.uid()+".json")
	await exercise("S06","--english" in OS.get_cmdline_user_args())
	if desk.route.screen==desk.initial:await exercise("040",false)
	else:check(false,"did not return to counter")
	desk.queue_free()
	await process_frame
	print("TURN_RESULT ",checks," failures=",errors)
	quit(0 if errors.is_empty() else 1)
