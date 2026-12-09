extends SceneTree

const Host = preload("res://scripts/rebuild/final_playable.gd")
const Slugs = preload("res://modules/letter_office/type_slugs.gd")
var host
var errors: Array[String] = []
var out := ""
var english := false
var records_only := false
var letters_only := false
var workshop_day:=0
var stationery_days := false
var checks := 0

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
		if arg.begins_with("--workshop-day="):workshop_day=clampi(arg.trim_prefix("--workshop-day=").to_int(),1,5)
		if arg=="--english":english=true
		if arg=="--records-only":records_only=true
		if arg=="--letters-only":letters_only=true
		if arg=="--stationery-days":stationery_days=true
	run.call_deferred()

func check(ok:bool,what:String) -> bool:
	checks+=1
	if not ok:errors.append(what);push_error(what)
	return ok

func wait_for(seconds:float=.20) -> void:
	await create_timer(seconds).timeout

# Deliver each recorded contact before the next frame so window input accumulation
# cannot merge an approach from the side with the movement over the pocket.
func send_input(event:InputEvent)->void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func click_at(at:Vector2) -> void:
	var point:=root.get_final_transform()*at
	var motion:=InputEventMouseMotion.new()
	motion.position=point
	motion.global_position=point
	send_input(motion)
	# Let the embedded viewport resolve the hovered control before pressing it.
	await process_frame
	for pressed:bool in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=point;e.global_position=point;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=pressed
		send_input(e)
		await process_frame
	await wait_for()

func drag_at(start:Vector2,end:Vector2)->void:
	for i in 4:
		var point:=root.get_final_transform()*(start if i<2 else end)
		if i==0 or i==2:
			var e:=InputEventMouseMotion.new()
			e.position=point;e.global_position=point;e.button_mask=MOUSE_BUTTON_MASK_LEFT if i==2 else 0
			send_input(e)
		else:
			var e:=InputEventMouseButton.new()
			e.position=point;e.global_position=point;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=i==1
			e.button_mask=MOUSE_BUTTON_MASK_LEFT if e.pressed else 0
			send_input(e)
		await process_frame

func drag_path(points:Array,frame:="",at_step:=-1)->void:
	for i in points.size():
		var point:Vector2=root.get_final_transform()*points[i]
		var e:=InputEventMouseMotion.new()
		e.position=point;e.global_position=point;e.button_mask=MOUSE_BUTTON_MASK_LEFT if i>0 else 0
		if i>0:e.relative=root.get_final_transform().basis_xform(points[i]-points[i-1])
		send_input(e);await process_frame
		if i==at_step:await shot(frame)
		if i==0 or i==points.size()-1:
			var b:=InputEventMouseButton.new()
			b.position=point;b.global_position=point;b.button_index=MOUSE_BUTTON_LEFT;b.pressed=i==0;b.button_mask=MOUSE_BUTTON_MASK_LEFT if b.pressed else 0
			send_input(b);await process_frame
	await wait_for(.2)

func drag_hold(first:Vector2,last:Vector2,seconds:float)->void:
	var down:=InputEventMouseButton.new()
	down.position=root.get_final_transform()*first;down.global_position=down.position;down.button_index=MOUSE_BUTTON_LEFT;down.pressed=true
	send_input(down);await process_frame
	var move:=InputEventMouseMotion.new()
	move.position=root.get_final_transform()*last;move.global_position=move.position;move.button_mask=MOUSE_BUTTON_MASK_LEFT
	send_input(move);await wait_for(seconds)
	var up:=InputEventMouseButton.new()
	up.position=move.position;up.global_position=up.position;up.button_index=MOUSE_BUTTON_LEFT
	send_input(up);await process_frame

func key(code:Key,unicode:int=0) -> void:
	for pressed:bool in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code;event.physical_keycode=code;event.unicode=unicode;event.pressed=pressed
		send_input(event)
		await process_frame

var recorder:AudioEffectRecord
var record_bus:=-1

func listen_to_paper(mixer)->void:
	if out.is_empty():return
	record_bus=AudioServer.get_bus_index(mixer._effects_bus())
	if not check(record_bus>=0,"the writing desk has a working effects bus"):return
	recorder=AudioEffectRecord.new()
	AudioServer.add_bus_effect(record_bus,recorder)
	recorder.set_recording_active(true)

func keep_sound(id:String)->void:
	if not recorder:return
	recorder.set_recording_active(false)
	var sample:=recorder.get_recording()
	AudioServer.remove_bus_effect(record_bus,AudioServer.get_bus_effect_count(record_bus)-1)
	recorder=null
	var audible:=false
	if sample:
		var pcm:=sample.data
		for i in range(0,pcm.size()-1,8):
			if absi(pcm.decode_s16(i))>128:audible=true;break
		sample.save_to_wav(out.path_join(id+".wav"))
	check(audible,id+" reaches the mixed sound-effects bus")

func shot(id:String) -> void:
	if out.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(id+".png"))

func finish() -> void:
	print("WORKSHOP_RESULT ",JSON.stringify({"checks":checks,"errors":errors}))
	if is_instance_valid(host):host.queue_free()
	await process_frame
	await process_frame
	quit(0 if errors.is_empty() else 1)

func run() -> void:
	if not OS.get_user_data_dir().contains("workshop-qa"):
		push_error("Use an isolated workshop-qa APPDATA directory.");quit(2);return
	if not out.is_empty():DirAccess.make_dir_recursive_absolute(out)
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size=Vector2i(960,540) if english else Vector2i(1280,720)
	host=Host.new()
	host.allow_display_changes=false
	root.add_child(host)
	var journey=host.campaign.journey
	journey.new_journey()
	journey.state.day=workshop_day if workshop_day else 2
	journey.state.intro_seen=true
	host.preferences.values.language="en" if english else "zh"
	if stationery_days:
		await exercise_stationery_days(journey)
		finish()
		return
	if records_only:
		await _exercise_records(journey)
		return
	host._post_office_room(1)
	await wait_for(.6)
	await shot("00-right-room")
	var target=host.stage.find_child("WindowWritingChair",true,false)
	var ledge=host.stage.find_child("WindowWritingDesk",true,false)
	var sorting=host.stage.find_child("OpenPostalDesk",true,false)
	var fit:=1600.0/1440.0
	if not check(target!=null and ledge!=null and sorting!=null,"chair, roll-top cabinet and mail tray exist"):finish();return
	check(not sorting.get_global_rect().intersects(ledge.get_global_rect()),"mail slots and roll-top cabinet remain separate")
	for retired in [Vector2(1090,721),Vector2(1275,689)]:
		await click_at(retired)
		if not check(not is_instance_valid(host.modal),"the foreground writing tools are retired"):finish();return
	await click_at(Vector2(774,561))
	if not check(not is_instance_valid(host.modal),"the former window ledge leaves the player standing"):finish();return
	await click_at(ledge.get_global_rect().get_center())
	if not check(is_instance_valid(host.modal) and host.modal.name=="CreativeWorkshop","touch the roll-top cabinet to sit down"):finish();return
	await click_at(host.modal.exit_button.get_global_rect().get_center())
	await click_at(Vector2(426,635))
	if not check(is_instance_valid(host.modal) and host.modal.name=="CreativeWorkshop","the painted chair opens the same desk"):finish();return
	var desk=host.modal.desk
	await shot("00-seated")
	if OS.get_environment("DEAR_FOLIO_ONLY")=="1" or workshop_day:
		await exercise_folio(desk,fit)
		if workshop_day and is_instance_valid(desk.packing):
			check(desk.day==workshop_day,"the shared writing desk is mounted for day "+str(workshop_day))
			var edge:=Vector2(660,533)*fit
			await drag_path([edge,edge-Vector2(0,79)*fit,edge-Vector2(0,195)*fit],"05-fold-in-hand",2)
			await wait_for(.4)
			check(desk.packing.stage=="ENVELOPE","the collage folds into an insertable letter on day "+str(workshop_day))
		finish()
		return
	await click_at(desk.ui.get_node("ResidentLetters").get_global_rect().get_center()*fit)
	if not check(desk.modal!=null and desk.modal.name=="Correspondence","resident commissions opened on the desk"):finish();return
	var body=desk.modal.find_child("LetterBody",true,false)
	check(body.size.x<=536 and body.position.y+body.get_line_count()*body.get_line_height()<440,"commission text fits the printed note")
	await shot("00-commission")
	await click_at(desk.modal.find_child("TakeLetter",true,false).get_global_rect().get_center()*fit)
	check(desk.active_letter()=="Mara","pick up Mara’s commission")
	await click_at(desk.ui.get_node("DeskSeal").get_global_rect().get_center()*fit)
	if not check(desk.modal!=null and desk.packing==null,"the resident asks for the memory before sealing"):finish();return
	await key(KEY_ESCAPE);await wait_for()
	await click_at(desk.ui.get_node("PaperStockDrawer").get_global_rect().get_center()*fit)
	var sheet=desk.modal.get_child(0)
	for stock in desk.stocks.size():
		if sheet.data.id=="receipt":break
		var arrows=desk.modal.get_children().filter(func(x):return x is Button and x.get_meta("navigation_mark","")=="▶")
		await click_at(arrows[-1].get_global_rect().get_center()*fit)
		await wait_for()
		sheet=desk.modal.get_child(0)
	if not check(sheet.data.id=="receipt","select the June 17 cafe receipt"):finish();return
	var cut_rect:Rect2=sheet.region_rect(0)
	var outline:Array=sheet.path(0)
	var traced:Array=[]
	for i in 4:
		traced.append((sheet.global_position+outline[i])*fit)
		traced.append((sheet.global_position+outline[i].lerp(outline[i+1],.6))*fit)
	traced.append((sheet.global_position+outline[4])*fit)
	check(not desk.composer.visible and not desk.tape_work.visible,"only the source stock and scrap tray occupy the cutting surface")
	listen_to_paper(desk.audio)
	await drag_path(traced,"01-stock-incision",3)
	keep_sound("01-cut")
	check(desk.audio.cooldown.has("KNIFE_SLICE"),"the cutting edge sounds while crossing paper")
	await wait_for()
	check(desk.composer.placed().size()==1,"cut an authored fragment from Mara’s papers")
	var clip = desk.composer.fragments[0]
	var source_cut: Dictionary = clip.data.duplicate(true)
	var drawer: Button = desk.ui.get_node("PaperStockDrawer")
	var paper_at: Vector2 = clip.get_global_transform() * (clip.size * .5)
	await drag_path([paper_at * fit, paper_at.lerp(drawer.get_global_rect().get_center(),.5) * fit, drawer.get_global_rect().get_center()*fit])
	var kept: Array = desk.draft().get("scrap_drawer", [])
	if not check(kept.size()==1 and desk.composer.fragments.is_empty(),"put the actual clipping away"):finish();return
	check(kept[0].data==source_cut,"store the original clipping and its source")
	await click_at(drawer.get_global_rect().get_center()*fit)
	var saved_drawer: Variant = JSON.parse_string(FileAccess.get_file_as_string(desk.SAVE))
	check(saved_drawer.draft.scrap_drawer.size()==1 and saved_drawer.draft.pieces.is_empty(),"drawer ownership survives saving")
	var pocket: Button = desk.modal.find_child("KeptScrap0",true,false)
	if not check(pocket!=null,"the original cut is visible in its compartment"):finish();return
	await shot("clipping-in-drawer")
	var p0: Vector2 = pocket.get_global_rect().get_center()*fit
	await drag_path([p0,p0-Vector2(25,0),Vector2(40,75),Vector2(40,75)])
	check(desk.modal!=null and desk.draft().scrap_drawer.size()==1,"a missed drop leaves the clipping in the drawer")
	var other_cell: Vector2 = (desk.SCRAP_TRAY.position+Vector2(269,140))*fit
	await drag_path([p0,p0+Vector2(26,0),other_cell,other_cell])
	if not check(desk.draft().scrap_drawer.size()==1 and desk.draft().scrap_drawer[0].cell==3,"choose the lower right pocket even when the others are empty"):finish();return
	pocket=desk.modal.find_child("KeptScrap0",true,false)
	p0=pocket.get_global_rect().get_center()*fit
	await shot("clipping-sorted")
	var stock_sheet=desk.modal.get_child(0)
	var next_cut:Rect2=stock_sheet.region_rect(1)
	await click_at((stock_sheet.global_position+next_cut.get_center())*fit)
	if not check(desk.composer.fragments.size()==1,"cut a different clipping for the other pocket"):finish();return
	var next_piece=desk.composer.fragments[0]
	var next_at:Vector2=next_piece.get_global_transform()*(next_piece.size*.5)*fit
	var drawer_at:=drawer.get_global_rect().get_center()*fit
	await drag_path([next_at,next_at.lerp(drawer_at,.5),drawer_at])
	await click_at(drawer_at)
	var second:Button=desk.modal.find_child("KeptScrap1",true,false)
	if not check(second!=null,"two physical cuts appear in distinct pockets"):finish();return
	var second_at:=second.get_global_rect().get_center()*fit
	await drag_path([second_at,second_at+Vector2(20,0),other_cell,other_cell])
	check(desk.draft().scrap_drawer[0].cell==0 and desk.draft().scrap_drawer[1].cell==3,"two clippings exchange pockets")
	second=desk.modal.find_child("KeptScrap1",true,false)
	await click_at(second.get_global_rect().get_center()*fit)
	desk.return_cut()
	await click_at(drawer_at)
	pocket=desk.modal.find_child("KeptScrap0",true,false)
	p0=pocket.get_global_rect().get_center()*fit
	var dest: Vector2 = desk.composer.get_global_transform() * desk.Composer.PAGE.get_center() * fit
	await drag_path([p0,p0-Vector2(30,0),p0.lerp(dest,.4),dest,dest])
	if not check(desk.modal==null and desk.composer.placed().size()==1,"lift the clipping from the drawer and lay it on the sheet"):finish();return
	check(desk.draft().scrap_drawer.is_empty() and desk.composer.fragments[0].data==source_cut,"the sheet now owns exactly the same original")
	await shot("clipping-on-letter")
	# Walk back to the personal sheet; both unfinished letters survive switching.
	desk.request_index=3
	await click_at(desk.ui.get_node("ResidentLetters").get_global_rect().get_center()*fit)
	await click_at(desk.modal.find_child("TakeLetter",true,false).get_global_rect().get_center()*fit)
	if not check(desk.active_letter()=="own" and desk.composer.fragments.is_empty(),"personal and commissioned sheets stay separate"):finish();return
	await click_at(desk.ui.get_node("UseTypewriter").get_global_rect().get_center()*fit)
	var machine=desk.find_child("OfficeTypewriter",true,false)
	if not check(machine!=null,"a sheet is in the carriage"):finish();return
	check(Slugs.append("",Slugs.ALPHABET)==Slugs.ALPHABET,"all 52 supplied slugs including both cases")
	check(Slugs.append("","A9!你é\nB b")=="A\nB b","unsupported marks stay off the page")
	check(Slugs.lines("a".repeat(25)).size()==2,"automatic line feed")
	var switch_at:Vector2=machine.selector.get_global_rect().get_center()*fit
	await click_at(switch_at)
	check(not machine.pixel,"the mechanical selector switches to regular type")
	await click_at(switch_at)
	check(machine.pixel,"the same selector returns to the supplied pixel slugs")
	await key(KEY_A,97)
	check(not machine.loaded and machine.letters.is_empty(),"empty platen cannot type")
	var usable_wood := Rect2(0,0,1440,670)
	check(usable_wood.encloses(machine.ART_TO_DESK * machine.Desk.MACHINE_SOURCE),"whole machine rests above the front edge of the desk")
	check(usable_wood.encloses(machine.ART_TO_DESK * machine.STOCK_ART),"all four corners of the loose paper are on the desk")
	var feed_start:Vector2=(machine.ART_TO_DESK * machine.STOCK.get_center())*fit
	var slot:Vector2=(machine.ART_TO_DESK * machine.SLOT.get_center())*fit
	await drag_path([feed_start,Vector2(900,760),Vector2(900,760)],"00-exposed-wood",1);await wait_for(.3)
	check(not machine.loaded,"a sheet dropped away from the platen returns to the stack")
	await drag_at(feed_start,slot);await wait_for(.35)
	if not check(machine.loaded,"drag the actual desk paper into the painted roller"):finish();return
	# Type through the root window like the player; no direct call to strike.
	await click_at((machine.ART_TO_DESK * machine.KEY_CENTRES[0])*fit)
	check(machine.letters=="q","press the printed Q key at its new position")
	await key(KEY_BACKSPACE)
	for c in "Dear Anne":
		await key(int(c.to_upper().unicode_at(0)) as Key,c.unicode_at(0))
		if not check(is_instance_valid(machine),"machine remains at the roller after "+c):finish();return
	await key(KEY_9,57);await key(KEY_ENTER,13)
	for c in "Love":await key(int(c.to_upper().unicode_at(0)) as Key,c.unicode_at(0))
	if not check(is_instance_valid(machine),"sheet still mounted after Enter"):finish();return
	check(machine.letters=="Dear Anne\nLove","keyboard reaches the sheet, excludes digits and feeds a new row")
	await key(KEY_F2);await key(KEY_7,55);await key(KEY_PERIOD,46)
	check(machine.letters.ends_with("7.") and machine.marks.ends_with("00"),"regular ribbon prints digits and punctuation")
	await shot("01-typewriter")
	var paper:Vector2=(machine.ART_TO_DESK * machine.sheet_area().get_center())*fit
	var along:Vector2=Vector2.RIGHT.rotated(machine.ANGLE)*155
	await drag_at(paper,paper+along)
	check(is_instance_valid(machine) and machine.loaded and machine.sheet_pull<1,"a sideways pull along the roller cannot eject the sheet")
	await drag_path([paper,paper-Vector2(0,48),paper-Vector2(0,111)],"01-pulling-sheet",1)
	await wait_for(.3)
	if not check(desk.composer.typed_body=="Dear Anne\nLove7." and desk.composer.typed_styles.ends_with("00"),"the physical sheet carries both styles into the collage"):finish();return
	var tape=desk.tape_work
	var area:Rect2=tape.Tools.AREAS.tape
	var page:Vector2=desk.composer.get_global_transform()*(desk.composer.PAGE.get_center())
	await drag_path([area.get_center()*fit,(page+Vector2(-72,-25))*fit,(page+Vector2(-34,-48))*fit,(page+Vector2(15,-49))*fit,(page+Vector2(46,-28))*fit,(page+Vector2(31,-4))*fit,(page+Vector2(-16,6))*fit,(page+Vector2(-55,-5))*fit,(page+Vector2(-72,-25))*fit])
	if not check(tape.anchored and tape.path.size()>=6,"pull the tape around a real loop"):finish();return
	var cut:Vector2=(tape.roll_tip()+tape.path[0])*.5
	await drag_path([tape.Tools.AREAS.knife.get_center()*fit,(cut-Vector2(0,32))*fit,(cut+Vector2(0,35))*fit])
	if not check(not tape.anchored and desk.composer.fragments.size()==1,"cross the taut end with the craft knife"):finish();return
	await shot("02-letter")
	# A second, straight strip can be torn by hand, then cut into two movable pieces.
	var first:Vector2=page+Vector2(-81,52)
	var last:Vector2=page+Vector2(85,52)
	await drag_path([area.get_center()*fit,first*fit,last*fit])
	if not check(tape.anchored,"fresh strip stays on the roll"):finish();return
	var pinch:Vector2=(tape.roll_tip()+tape.path[0])*.5
	var perpendicular:Vector2=(tape.path[0]-tape.roll_tip()).normalized().orthogonal()
	await drag_path([pinch*fit,(pinch+perpendicular*46)*fit])
	if not check(not tape.anchored and desk.composer.fragments.size()==2,"a sideways tug tears off a strip by hand"):finish();return
	var mid:Vector2=(first+last)*.5
	await drag_path([tape.Tools.AREAS.knife.get_center()*fit,(mid+Vector2(0,27))*fit,(mid-Vector2(0,15))*fit])
	if not check(desk.composer.fragments.size()==3,"slicing an attached strip leaves two independently movable pieces"):finish();return
	await click_at(host.modal.exit_button.get_global_rect().get_center())
	check(not is_instance_valid(host.modal) and host.post_office_room_index==1,"close returns to the painted desk")
	await click_at(Vector2(426,635))
	desk=host.modal.desk
	await click_at(desk.ui.get_node("UseTypewriter").get_global_rect().get_center()*fit)
	machine=desk.find_child("OfficeTypewriter",true,false)
	check(not machine.loaded and desk.composer.typed_body.ends_with("Love7."),"the ejected letter stays on the desk after reopening")
	await key(KEY_ESCAPE)
	await wait_for()
	check(desk.modal==null and host.modal!=null,"Escape returns the player to their collage")
	await click_at(desk.ui.get_node("StationeryDrawer").get_global_rect().get_center()*fit)
	await wait_for(.35)
	if not check(desk.modal!=null and desk.modal.name=="EnvelopeDrawer","pull the front drawer to reach the envelope stocks"):finish();return
	await shot("02-envelope-drawer")
	var kraft=desk.modal.find_child("Supply_kraft",true,false)
	var stock_at:Vector2=kraft.get_global_rect().get_center()*fit
	await drag_path([stock_at,stock_at+Vector2(0,-60),stock_at+Vector2(0,-160)],"02-take-envelope",1)
	check(desk.modal==null and desk.draft().get("envelope_stock")=="kraft","lift a kraft envelope from its compartment for the current letter")
	await click_at(desk.ui.get_node("EnvelopeSlot").get_global_rect().get_center()*fit)
	await wait_for(.33)
	check(is_instance_valid(desk.modal) and desk.modal.name=="EnvelopeDrawer","the exposed envelope in the rear pigeonhole leads to the same stocks")
	await key(KEY_ESCAPE)
	await wait_for(.15)
	check(desk.modal==null and desk.draft().get("envelope_stock")=="kraft","putting the drawer away keeps the selected stock")
	await shot("02-outgoing-kraft")
	await click_at(desk.ui.get_node("DeskSeal").get_global_rect().get_center()*fit)
	await wait_for(.65)
	if not check(is_instance_valid(desk.packing),"the desk stamp opens folding and sealing"):finish();return
	await shot("03-fold")
	var packing=desk.packing
	check(packing.envelope_stock=="kraft","the same envelope reaches the folding and sealing desk")
	check(packing.paper_style==desk.composer.paper_style,"selected stock carries through folding")
	check(not is_instance_valid(machine) or not machine.is_visible_in_tree(),"the typewriter has left the surface")
	var edge:=Vector2(720,535)
	var near_left:=edge-Vector2(95,0)
	await drag_path([near_left*fit,(near_left-Vector2(0,31))*fit])
	await wait_for(.35)
	check(packing.stage=="FOLDING" and is_zero_approx(packing.fold_visual),"releasing a short lift lays the same sheet flat")
	listen_to_paper(desk.audio)
	await drag_path([near_left*fit,(near_left-Vector2(0,83))*fit,(near_left-Vector2(0,175))*fit,(near_left-Vector2(0,275))*fit],"03-finger-fold",3)
	await wait_for(.5)
	if not check(packing.stage=="ENVELOPE" and packing.working.HALF_PAPER*2==Vector2(328,232),"one fold keeps the full width and fits the pocket"):finish();return
	keep_sound("03-fold")
	check(desk.audio.cooldown.has("FOLD_LIFT") and desk.audio.cooldown.has("PAPER_FOLD"),"lifting and landing trigger their own paper sounds")
	await click_at(packing.postage_rect(1).get_center()*fit)
	var w=packing.working
	# Approach from outside the pocket; sliding over the face from the side cannot insert a sheet.
	await drag_path([w.letter_pos*fit,Vector2(470,340)*fit,Vector2(470,550)*fit,Vector2(720,550)*fit])
	check(not w.inserted,"the face of the envelope cannot swallow the sheet")
	check(w.letter_pos.y+w.HALF_PAPER.y<430,"retry leaves the bottom edge above the envelope mouth")
	await drag_path([w.letter_pos*fit,Vector2(720,410)*fit,Vector2(965,462)*fit,Vector2(965,548)*fit],"03-half-inserted",2)
	check(w.in_pocket and w.letter_pos.x+w.HALF_PAPER.x<=w.POCKET_RIGHT,"pushing sideways inside the mouth meets the paper sidewall")
	if not check(w.inserted and w.flap==0 and packing.stage=="ENVELOPE","sheet enters between the back and front pocket, flap stays open"):finish();return
	await shot("03-open-pocket")
	await drag_path([Vector2(640,284)*fit,Vector2(720,535)*fit])
	check(packing.stage=="ENVELOPE" and w.flap==0,"bare wood beside the triangle cannot close the flap")
	await drag_path([Vector2(720,300)*fit,Vector2(720,410)*fit])
	await wait_for(.24)
	check(w.flap==0 and packing.stage=="ENVELOPE","release above the crease settles open for a retry")
	await drag_path([Vector2(720,270)*fit,Vector2(720,390)*fit,Vector2(720,525)*fit],"03-half-flap",1);await wait_for(.18)
	if not check(packing.stage=="WAX_SEAL" and w.flap==1,"closing by hand exposes the seam for wax"):finish();return
	await drag_path([w.match_pos*fit,(w.BOX.position+Vector2(3,6))*fit,(w.BOX.end-Vector2(3,10))*fit,w.WICK*fit])
	check(w.candle and w.phase=="PELLETS","strike on the side of the matchbox and light the wick")
	var first_fire:Image
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		first_fire=root.get_texture().get_image()
	await shot("04-flame-a")
	await wait_for(.31)
	await shot("04-flame-b")
	if first_fire:
		var second_fire:=root.get_texture().get_image()
		# The rendered texture excludes the window's letterbox bars.
		var pixels_per_unit:=Vector2(first_fire.get_size())/Vector2(host.modal.room_view.size_2d_override)
		var display_scale:=Transform2D(0,pixels_per_unit,0,Vector2.ZERO)
		var fire:=Rect2i(display_scale*Rect2(w.WICK-Vector2(33,73),Vector2(66,70)))
		var holder:=Rect2i(display_scale*Rect2(w.WICK+Vector2(-35,14),Vector2(95,108)))
		check(first_fire.get_region(fire).get_data()!=second_fire.get_region(fire).get_data(),"the painted flame changes between rendered frames")
		check(first_fire.get_region(holder).get_data()==second_fire.get_region(holder).get_data(),"the candle and brass holder stay planted while the flame moves")
	check(w.BOX.end.y<672,"the striking strip stays on the wooden top")
	check(w.SPOON_SIZE.is_equal_approx(w.Tools.AREAS.spoon.size*w.KIT_ZOOM) and w.SEAL_SIZE.is_equal_approx(w.Tools.AREAS.seal.size*w.KIT_ZOOM),"spoon and stamp take the same close-up scale as the envelope")
	await drag_at(w.BEAD_PILE*fit,w.spoon*fit)
	check(w.pellets and w.heat==0,"the cold spoon holds solid wax")
	await drag_at(w.spoon*fit,(w.WICK-Vector2(0,40))*fit);await wait_for(1.2)
	check(w.heat>0 and w.heat<1,"heat builds only above the burning wick")
	await shot("04-wax-in-spoon")
	await wait_for(2.4)
	if not check(w.phase=="POUR","wax is liquid before the pour"):finish();return
	var pouring_position:Vector2=w.SEAM-w.pour_offset()
	await drag_at(w.spoon*fit,pouring_position*fit);await wait_for(.28)
	check(w.phase=="POURING" and w.pour_good,"wax falls from the lip onto the closed seam")
	await shot("05-pouring")
	await wait_for(1.1)
	await drag_at(w.stamp*fit,(w.pool+Vector2(0,-77))*fit)
	check(w.phase=="STAMP" and not w.impressed,"a press on the bare envelope leaves the wax untouched")
	await wait_for(.48)
	check(w.stamp.distance_to(w.STAMP_REST)<1,"the missed stamp returns to its place")
	var contact:Vector2=w.pool+Vector2(5,-2)
	await drag_hold(w.stamp*fit,contact*fit,1.15)
	await wait_for(.10)
	check(w.phase=="COOL" and absf(w.stamp.x-w.stamp_contact.x)<1 and w.stamp.y<w.stamp_contact.y,"the stamp lifts clear before it travels sideways")
	await shot("06-impression")
	check(w.stamp_contact.distance_to(contact)<2 and w.impression_depth==1.0 and w.impression_good,"a settled die leaves a deep impression at the point of contact")
	check(desk.audio.cooldown.has("STAMP_PRESS"),"pressing the die plays the contact recording")
	var old_save:Dictionary=w.serialize()
	old_save.erase("impression_depth")
	old_save.erase("stamp_contact")
	var older=w.get_script().new(packing)
	older.restore(old_save)
	check(older.stamp_contact==older.pool and older.impression_depth==1,"existing cooled seals recover the original centered impression")
	await wait_for(.85)
	await shot("06-cooled-seal")
	await wait_for(2.1)
	if not check(desk.state.sent.size()==1,"one cooled impression files exactly one letter"):finish();return
	check(desk.state.sent[0].envelope_stock=="kraft","filing keeps the selected envelope with the finished letter")
	check(desk.state.sent[0].typed_body=="Dear Anne\nLove7." and desk.state.sent[0].wax_seal=="sprig" and desk.state.sent[0].stamp=="Lighthouse","filed letter retains its text, postage and wax")
	check(Vector2(desk.state.sent[0].wax_contact[0],desk.state.sent[0].wax_contact[1]).distance_to(contact)<2 and desk.state.sent[0].wax_depth==1,"filing preserves the actual die placement and depth")
	# Reopen the commissioned draft after filing the personal sheet.
	desk.request_index=0
	await click_at(desk.ui.get_node("ResidentLetters").get_global_rect().get_center()*fit)
	await click_at(desk.modal.find_child("TakeLetter",true,false).get_global_rect().get_center()*fit)
	check(desk.active_letter()=="Mara" and desk.composer.fragments.size()==1,"Mara’s unfinished letter survives another mailing and a return visit")
	for who in desk.Source.CASES:
		var c:Dictionary=desk.Source.CASES[who]
		var tag:String=c.required.keys()[0]
		var good:Dictionary={tag:3}
		var bad:Dictionary=good.duplicate()
		bad[c.avoided.keys()[0]]=4
		check(desk.Source.validate([{"id":"one","tags":good}],c.required,c.avoided).passed and not desk.Source.validate([{"id":"one","tags":bad}],c.required,c.avoided).passed,"the original request and boundary for "+str(who))
	await click_at(desk.ui.get_node("DeskSeal").get_global_rect().get_center()*fit)
	await wait_for(.55)
	if not check(is_instance_valid(desk.packing),"Mara approves the June 17 clipping and her sheet can be folded"):finish();return
	await key(KEY_ENTER);await wait_for(.45)
	await key(KEY_ENTER);await key(KEY_ENTER);await wait_for(.32)
	await key(KEY_ENTER);await key(KEY_ENTER);await key(KEY_ENTER);await wait_for(3.6)
	await key(KEY_ENTER);await wait_for(1.5)
	if not check(is_instance_valid(desk.packing) and desk.packing.working.phase=="STAMP","keyboard feeds, closes, melts and pours on the commissioned envelope"):finish();return
	var wax=desk.packing.working
	var wax_edge:Vector2=wax.pool+Vector2(24,5)
	await drag_hold(wax.stamp*fit,wax_edge*fit,.17)
	check(wax.phase=="COOL" and not wax.impression_good and wax.impression_depth<.75 and wax.stamp_contact.distance_to(wax_edge)<2,"a brief off-center touch leaves a shallow partial imprint on that side")
	await wait_for(.86)
	await shot("06-edge-seal")
	await wait_for(1.25)
	if not check(desk.state.sent.size()==2 and desk.filed("Mara").day==2,"the accepted commission is filed once with its posting day"):finish();return
	await click_at(desk.ui.get_node("ResidentLetters").get_global_rect().get_center()*fit)
	check(desk.modal.find_child("TakeLetter",true,false)==null,"a reply is not available before the next round")
	await key(KEY_ESCAPE);await wait_for()
	await click_at(host.modal.exit_button.get_global_rect().get_center())
	journey.state.day=3
	await click_at(Vector2(426,635))
	desk=host.modal.desk
	await click_at(desk.ui.get_node("ResidentLetters").get_global_rect().get_center()*fit)
	var reply=desk.modal.find_child("TakeLetter",true,false)
	if not check(is_instance_valid(reply),"the resident’s reply has arrived on day three"):finish();return
	await click_at(reply.get_global_rect().get_center()*fit)
	check("STILL" in desk.state.rewards and desk.stocks[-1].cuts[0].word=="STILL","the enclosed word can be cut into a future letter")
	check("Exchange" in preload("res://scripts/campaign/heirloom_words.gd").read(journey).words,"taking the actual reply enclosure collects Exchange")
	desk.request_index=4
	await click_at(desk.ui.get_node("ResidentLetters").get_global_rect().get_center()*fit)
	await shot("07-sea-letter")
	var shared_button=desk.modal.find_child("SeaScrap0",true,false)
	if not check(is_instance_valid(shared_button),"the sea letter offers a real clipping"):finish();return
	await click_at(shared_button.get_global_rect().get_center()*fit)
	check(desk.active_letter()==str(desk.Letters.sea_letters[0].letter_id) and desk.composer.fragments.size()==1,"keep a fragment on its addressed reply")
	await click_at(host.modal.exit_button.get_global_rect().get_center())
	if letters_only:finish();return
	await _exercise_records(journey)

func exercise_stationery_days(journey:RefCounted) -> void:
	var fit:=1600.0/1440.0
	for day in range(1,6):
		journey.state.day=day
		host._post_office_room(1)
		await wait_for(.6)
		await click_at(Vector2(426,635))
		if not check(is_instance_valid(host.modal) and host.modal.name=="CreativeWorkshop","chair opens on day %d"%day):return
		var desk=host.modal.desk
		check(desk.day==day,"desk follows the actual round on day %d"%day)
		var prefix := "day-%d" % day
		await shot(prefix+"-chair")
		for i in desk.Desk.SLOT_FACES.size():
			var slot: Button=desk.ui.get_node(["ScrapSlot","EnvelopeSlot","IncomingSlot"][i])
			check(slot.get_rect()==desk.Desk.SLOT_FACES[i],"painted slot matches its input on day %d"%day)
		await click_at(desk.ui.get_node("StationeryDrawer").get_global_rect().get_center()*fit)
		await wait_for(.35)
		if not check(is_instance_valid(desk.modal) and desk.modal.name=="EnvelopeDrawer","front drawer opens on day %d"%day):return
		await shot(prefix+"-drawer")
		var kind:="kraft" if day%2==1 else "cream"
		var supply=desk.modal.find_child("Supply_"+kind,true,false)
		if not check(is_instance_valid(supply),"drawer contains selected stock on day %d"%day):return
		await click_at(supply.get_global_rect().get_center()*fit)
		check(desk.modal==null and desk.draft().get("envelope_stock")==kind,"selected envelope reaches the draft on day %d"%day)
		await click_at(desk.ui.get_node("UseTypewriter").get_global_rect().get_center()*fit)
		if not check(is_instance_valid(desk.find_child("OfficeTypewriter",true,false)),"typewriter opens on day %d"%day):return
		await key(KEY_ESCAPE)
		await wait_for()
		if not check(is_instance_valid(host.modal) and desk.modal==null,"return from the machine to the desk on day %d"%day):return
		await click_at(host.modal.exit_button.get_global_rect().get_center())
		check(not is_instance_valid(host.modal),"stand up in the post office on day %d"%day)

func _exercise_records(journey:RefCounted)->void:
	# Make unlocks on day three in the heirloom route.
	journey.state.day=3
	host.core.state.minute=13*60
	journey.state.minute=13*60
	host._shop_room("record_store")
	await wait_for(.45)
	var music=host.stage.find_child("RecordWorktable",true,false)
	if not check(music!=null,"record player is available during shop hours"):finish();return
	await click_at(music.get_global_rect().get_center())
	if not check(is_instance_valid(host.modal) and host.modal.name=="CreativeWorkshop","painted turntable opens the studio"):finish();return
	var studio=host.modal.desk
	studio.add_sample()
	studio.track.select(1);studio.samples.select(1);studio.add_sample()
	await shot("record-sound-desk")
	var wav=studio.model.mix()
	if not check(wav!=null and wav.get_length()>0 and studio.model.clips.size()==2,"two recorded sounds mix across two tracks"):finish();return
	await studio.begin_press()
	if not check(is_instance_valid(studio.press),"mix is loaded onto the original pressing table"):finish();return
	var press=studio.press
	press.title_input.text="Harbour";press.artist_input.text="Anne"
	await press.advance()
	await wait_for(.3)
	await press.advance()
	if not check(press.step==2 and press.cover!=null,"cover frozen and printed with the player's title"):finish();return
	await shot("04-record-press")
	await click_at(press.PRINT_BUTTON.get_center())
	await wait_for(2.4)
	if not check(press.step==3,"press the actual printer button"):finish();return
	await drag_at(press.source_rect().get_center(),press.target_rect().get_center())
	await wait_for(1.45)
	if not check(press.step==4,"move the label to the centre"):finish();return
	await drag_hold(Vector2(813,513),Vector2(813,660),.8)
	await wait_for(4.8)
	if not check(press.step==5,"the press responds to the red handle"):finish();return
	for stage in range(5,11):
		await press.complete_action()
		check(press.step==stage+1,"press or sleeve step "+str(stage))
	var records=studio.library.list_records()
	check("Make" in preload("res://scripts/campaign/heirloom_words.gd").read(journey).words,"pressing and filing an actual record collects Make")
	if check(records.size()==1,"one record persists on the shelf"):
		check(AudioStreamWAV.load_from_file(records[0].final_audio_path)!=null and FileAccess.file_exists(records[0].cover_path),"saved master and sleeve can be replayed")
	await shot("05-record-shelf")
	await press.advance()
	studio.open_shelf()
	var sleeve:Button
	for control in studio.drawer.find_children("*","Button",true,false):
		if str(control.tooltip_text).begins_with("Harbour"):
			sleeve=control
			break
	if check(sleeve!=null and sleeve.get_node("RecordCover").texture!=null and not studio.mixer.visible,"the record shelf shows the real cover in the room without the mixing sheet"):
		await shot("record-sleeve-library")
		await click_at(sleeve.get_global_rect().get_center())
		check(studio.player.stream!=null and studio.player.playing,"clicking the saved cover starts playback")
		await click_at(sleeve.get_global_rect().get_center())
		check(not studio.player.playing,"click the same sleeve to stop playback")
	await click_at(host.modal.exit_button.get_global_rect().get_center())
	check(not is_instance_valid(studio.drawer) and studio.mixer.visible and is_instance_valid(host.modal),"close returns from the shelf to the sound desk")
	await click_at(host.modal.exit_button.get_global_rect().get_center())
	check(host.view=="record_store" and not is_instance_valid(host.modal),"returns to the record shop")
	finish()


func exercise_folio(desk,fit:float)->void:
	await click_at(desk.ui.get_node("MaterialFolio").get_global_rect().get_center()*fit)
	var studio=desk.find_child("MaterialWorkbench",true,false)
	if not check(studio!=null and studio.ready_done,"the cloth folio opens from the chair"):return
	check(studio.materials.size()==678,"all authored material records are available")
	if OS.get_environment("DEAR_FOLIO_CATALOG")=="1":
		var missing:Array[int]=[]
		for start in range(0,studio.materials.size(),12):
			var textures:Array[Texture2D]=[]
			for id in range(start,mini(start+12,studio.materials.size())):textures.append(studio.get_material_texture(id))
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			for i in textures.size():
				var im:=textures[i].get_image()
				if im==null or not im.get_used_rect().has_area():missing.append(start+i)
		check(missing.is_empty(),"render each of the 678 source materials — missing "+str(missing))

	var groups:Dictionary={}
	for material:Dictionary in studio.materials:
		groups[material.kind]=int(groups.get(material.kind,0))+1
	check(groups.size()==9 and groups.get("letter")==52,"all nine categories and the alphabet are present")
	await shot("01-open-folio")
	await click_at(studio.desk.shelf.get_node("BookNext").get_global_rect().get_center())
	await wait_for(.8)
	check(studio.drawer_page==1,"turning the real leaf exposes the next materials")
	var cards=studio.desk.shelf.find_children("Material_*","Button",true,false)
	if not check(cards.size()==2,"the next two original tickets lie in the folio"):return
	var selected_id:int=cards[0].material_id
	await drag_at(cards[0].get_global_rect().get_center(),studio.LETTER.get_center())
	await wait_for(.35)
	if not check(studio.pieces_root.get_child_count()==1,"drag a paper letter from the book to the actual draft"):return
	check(studio.pieces_root.get_child(0).source_id==selected_id,"the placed piece keeps its catalog identity")
	await click_at(studio.desk.get_node("Object_tools").get_global_rect().get_center())
	await wait_for(.35)
	check(studio.tools_open,"open the wooden tool case beside the paper")
	var brush
	for item in studio.desk.kit.get_children():
		if item is Button and item.tool_id=="brush":brush=item
	if not check(brush!=null,"brush is present in the original tool case"):return
	await click_at(brush.get_global_rect().get_center())
	var swatches:Array=[]
	for item in studio.desk.kit.get_children():
		if item is Button and item.show_pigment:swatches.append(item)
	if not check(swatches.size()==8,"all original eight pigment wells are reachable"):return
	await click_at(swatches[2].get_global_rect().get_center())
	await drag_at(Vector2(620,425),Vector2(715,473))
	await wait_for(.4)
	check(studio.paint.load_amount<1 and studio.paint.load_amount>0,"brush uses pigment on contact")
	if not check(studio.pieces_root.get_child_count()==2,"the brush leaves a separate editable paint layer"):return
	await shot("02-pigment")
	# The scissors and glue must operate on the same paper that survived the drag.
	var first=studio.desk.shelf.find_children("Material_*","Button",true,false)[0]
	await click_at(first.get_global_rect().get_center());await wait_for(.8)
	if not check(studio.source_preview_id>=0,"clicking a ticket opens its real printed face"):return
	var cutter
	for item in studio.desk.kit.get_children():
		if item is Button and item.tool_id=="free":cutter=item
	await click_at(cutter.get_global_rect().get_center())
	var crop:Rect2=studio.sources[studio.source_preview_id]
	var center:=crop.get_center()
	await drag_path([center+Vector2(-35,-24),center+Vector2(-8,-34),center+Vector2(26,-27),center+Vector2(38,7),center+Vector2(5,30),center+Vector2(-30,20),center+Vector2(-36,-17)],"02-knife-contact",4)
	if not check(studio.pieces_root.get_child_count()==3,"the knife cuts the drawn contour out of the ticket"):return
	var cut=studio.pieces_root.get_child(2)
	check(cut.polygon.size()>4 and cut.source_id==selected_id,"the cut keeps its source and hand-drawn outline")
	check(not studio.has_leaf_at(selected_id,Vector2(.5,.5)) and studio.leaf_texture(selected_id).get_image().get_pixel(150,120).a<.1,"the cut leaves a matching hole in the source")
	var glue
	for item in studio.desk.kit.get_children():
		if item is Button and item.tool_id=="glue":glue=item
	await click_at(glue.get_global_rect().get_center())
	var mark:Vector2=cut.position
	listen_to_paper(desk.audio)
	await drag_path([mark-Vector2(15,0),mark,mark+Vector2(17,3),mark+Vector2(7,11)],"02-glue-contact",2)
	keep_sound("02-paste")
	check(desk.audio.cooldown.has("GLUE_BRUSH") and cut.is_glued,"brushing the clipping and pressing it flat produce physical feedback")
	check(cut.glue_marks.size()>0,"glue contacts the actual cutout")
	await shot("02-cut-paper")
	await key(KEY_ESCAPE);await wait_for(.6)
	if not check(not is_instance_valid(desk.modal) and desk.composer.studio_texture!=null,"return with the edited letter on the same desk"):return
	var saved:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(desk.SAVE))
	check(saved.draft.studio.pieces.size()==3 and not str(saved.draft.studio_png).is_empty(),"save keeps editable pieces and the visible sheet")
	await shot("03-on-letter")
	await click_at(desk.ui.get_node("StationeryDrawer").get_global_rect().get_center()*fit)
	await wait_for(.35)
	var tool_slot=desk.modal.find_child("Supply_tools",true,false)
	if not check(tool_slot!=null,"the tool compartment is reachable beside the two envelopes"):return
	await click_at(tool_slot.get_global_rect().get_center()*fit)
	studio=desk.find_child("MaterialWorkbench",true,false)
	if not check(studio!=null and studio.tools_open and studio.pieces_root.get_child_count()==3,"the drawer reopens the same editable pieces"):return
	check(studio.pieces_root.get_child(0).source_id==selected_id,"material identity survives reopening")
	check(not studio.has_leaf_at(selected_id,Vector2(.5,.5)),"the source keeps its cut after returning to the desk")
	var saved_fold={"stage":"FOLDING","fold":0.35}
	desk.draft().folding=saved_fold.duplicate()
	await click_at(host.modal.exit_button.get_global_rect().get_center())
	check(not is_instance_valid(desk.modal) and desk.draft().get("folding")==saved_fold,"one close click on an unchanged drawer preserves the unfinished fold")
	await click_at(desk.ui.get_node("DeskSeal").get_global_rect().get_center()*fit)
	await wait_for(.5)
	if not check(desk.packing!=null and desk.preview!=null,"a collage with no typed words can be folded and sealed"):return
	await shot("04-folding-the-collage")
