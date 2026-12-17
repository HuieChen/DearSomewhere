extends SceneTree

const Host = preload("res://scripts/rebuild/final_playable.gd")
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

func drag_path(points:Array,frame:="",at_step:=-1,release_at_endpoint:=false)->void:
	for i in points.size():
		var point:Vector2=root.get_final_transform()*points[i]
		var e:=InputEventMouseMotion.new()
		e.position=point;e.global_position=point;e.button_mask=MOUSE_BUTTON_MASK_LEFT if i>0 else 0
		if i>0:e.relative=root.get_final_transform().basis_xform(points[i]-points[i-1])
		if not (release_at_endpoint and i==points.size()-1):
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
	print("WORKSHOP_FRAME ",Engine.get_process_frames()," ",id)
	if out.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(id+".png"))

func finish() -> void:
	print("WORKSHOP_RESULT ",JSON.stringify({"checks":checks,"errors":errors}))
	if errors.is_empty() and is_instance_valid(host):
		host._close_window_after_save.call_deferred()
		return
	quit(1)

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
	var sheet=desk.ui.get_node("PrintedStock")
	var next:Button=desk.ui.get_node("NextMaterial")
	for stock in desk.stocks.size()*3:
		if sheet.data.id=="receipt":break
		await click_at(next.get_global_rect().get_center()*fit)
	if not check(sheet.data.id=="receipt","select the June 17 cafe receipt"):finish();return
	var outline:Array=sheet.path(0)
	var traced:Array=[]
	for i in 4:
		traced.append((sheet.global_position+outline[i])*fit)
		traced.append((sheet.global_position+outline[i].lerp(outline[i+1],.6))*fit)
	traced.append((sheet.global_position+outline[4])*fit)
	check(desk.composer.visible and desk.tape_work.visible and desk.modal==null,"the stock can be cut beside the same letter")
	listen_to_paper(desk.audio)
	await drag_path(traced,"01-stock-incision",3)
	keep_sound("01-cut")
	check(desk.audio.cooldown.has("KNIFE_SLICE"),"the cutting edge sounds while crossing paper")
	await wait_for()
	check(desk.composer.placed().size()==1,"cut an authored fragment from Mara’s papers")
	var clip = desk.composer.fragments[0]
	var source_cut: Dictionary = clip.data.duplicate(true)
	var drawer: Button = desk.ui.get_node("SavedScraps")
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
	check(not is_instance_valid(desk.ui.get_node_or_null("UseTypewriter")),"the collage uses the open desk")
	var tape=desk.tape_work
	var area:Rect2=tape.Tools.AREAS.tape
	var page:Vector2=desk.composer.get_global_transform()*(desk.composer.PAGE.get_center())
	await drag_path([area.get_center()*fit,(page+Vector2(-72,-25))*fit,(page+Vector2(-34,-48))*fit,(page+Vector2(15,-49))*fit,(page+Vector2(46,-28))*fit,(page+Vector2(31,-4))*fit,(page+Vector2(-16,6))*fit,(page+Vector2(-55,-5))*fit,(page+Vector2(-72,-25))*fit])
	if not check(tape.anchored and tape.path.size()>=6,"pull the tape around a real loop"):finish();return
	var loop:PackedVector2Array=tape.path.duplicate()
	check(loop[0].is_equal_approx(loop[-1]),"a deliberate loop closes without a misplaced end")
	var turn:=0.0
	for i in range(1,loop.size()-1):
		turn=maxf(turn,absf((loop[i]-loop[i-1]).angle_to(loop[i+1]-loop[i])))
	check(turn<.72,"the ribbon rounds corners instead of kinking")
	await shot("02-curve")
	check(tape.roll_tip().x<area.get_center().x and loop[0].distance_to(tape.roll_tip())<=loop[loop.size()/2].distance_to(tape.roll_tip()),"the loose tape exits towards the paper without crossing the loop")
	var cut:Vector2=(tape.roll_tip()+tape.path[0])*.5
	await drag_path([tape.Tools.AREAS.knife.get_center()*fit,(cut-Vector2(0,32))*fit,(cut+Vector2(0,35))*fit])
	if not check(not tape.anchored and desk.composer.fragments.size()==1,"cross the taut end with the craft knife"):finish();return
	var strip=desk.composer.fragments[0]
	var stays:bool=strip.data.path.size()==loop.size()
	for i in mini(strip.data.path.size(),loop.size()):
		var v:Array=strip.data.path[i]
		var mounted:Vector2=strip.get_global_transform()*Vector2(v[0],v[1])
		stays=stays and mounted.distance_to(loop[i])<.03 and strip._has_point(Vector2(v[0],v[1]))
	check(stays,"the knife detaches the same centreline, with no jump or change to hit testing")
	check(desk.status.text.is_empty(),"mounted tape has no leftover knife hint")
	await shot("02-letter")
	# A second, straight strip can be torn by hand, then cut into two movable pieces.
	var first:Vector2=page+Vector2(-81,52)
	var last:Vector2=page+Vector2(85,52)
	var beyond:=last+Vector2(41,0)
	await drag_path([area.get_center()*fit,first*fit,(first+Vector2(33,1))*fit,(last-Vector2(11,1))*fit,beyond*fit,last*fit],"02-before-return",4,true)
	check(tape.path.size()==2 and tape.path[-1].distance_to(first)<.5 and tape.path[0].distance_to(last)<.5,"reversing the drag takes up excess tape, even on mouse-up")
	await shot("02-after-return")
	if not check(tape.anchored,"fresh strip stays on the roll"):finish();return
	var pinch:Vector2=(tape.roll_tip()+tape.path[0])*.5
	var perpendicular:Vector2=(tape.path[0]-tape.roll_tip()).normalized().orthogonal()
	await drag_path([pinch*fit,(pinch+perpendicular*46)*fit])
	if not check(not tape.anchored and desk.composer.fragments.size()==2,"a sideways tug tears off a strip by hand"):finish();return
	var mid:Vector2=(first+last)*.5
	await drag_path([tape.Tools.AREAS.knife.get_center()*fit,(mid+Vector2(0,27))*fit,(mid-Vector2(0,15))*fit])
	if not check(desk.composer.fragments.size()==3,"slicing an attached strip leaves two independently movable pieces"):finish();return
	var left=desk.composer.fragments[1]
	var right=desk.composer.fragments[2]
	var tail:Array=left.data.path[-1]
	var head:Array=right.data.path[0]
	check((left.get_global_transform()*Vector2(tail[0],tail[1])).distance_to(right.get_global_transform()*Vector2(head[0],head[1]))<.05,"both cut ends stay together until moved")
	var vintage=desk.Composer.Piece.new()
	var raw:=[[10,9],[34,10],[59,9],[105,9]]
	vintage.setup({"kind":"tape","id":"tape","path":raw},Vector2.ZERO,Vector2(118,20))
	check(vintage.data.path==raw and vintage.tape_line.size()==2 and vintage._has_point(Vector2(57,9)),"old draft keeps its raw samples while its visible line and hits agree")
	vintage.free()
	await shot("02-cut")
	await click_at(host.modal.exit_button.get_global_rect().get_center())
	check(not is_instance_valid(host.modal) and host.post_office_room_index==1,"close returns to the painted desk")
	await click_at(Vector2(426,635))
	desk=host.modal.desk
	check(desk.composer.fragments.size()==3,"the collage stays on the desk after reopening")
	await click_at(desk.ui.get_node("StationeryDrawer").get_global_rect().get_center()*fit)
	await wait_for(.35)
	if not check(desk.modal!=null and desk.modal.name=="EnvelopeDrawer","pull the front drawer to reach the envelope stocks"):finish();return
	await shot("02-envelope-drawer")
	var kraft=desk.modal.find_child("Supply_kraft",true,false)
	var stock_at:Vector2=kraft.get_global_rect().get_center()*fit
	await click_at(stock_at);await wait_for(.25)
	check(desk.modal==null and desk.draft().get("envelope_stock")=="kraft","lift a kraft envelope from its compartment for the current letter")
	await click_at(desk.ui.get_node("StationeryDrawer").get_global_rect().get_center()*fit)
	await wait_for(.33)
	check(is_instance_valid(desk.modal) and desk.modal.name=="EnvelopeDrawer","the drawer opens from its front pull again")
	await key(KEY_ESCAPE)
	await wait_for(.15)
	check(desk.modal==null and desk.draft().get("envelope_stock")=="kraft","putting the drawer away keeps the selected stock")
	await shot("02-outgoing-kraft")
	var writing_stock=desk.ui.get_node("PrintedStock")
	var material:Vector2=writing_stock.global_position+writing_stock.region_rect(0).get_center()
	await click_at(material*fit)
	check(not desk.composer.placed().is_empty(),"an actual paper clipping is on the personal letter")
	await click_at(desk.ui.get_node("DeskSeal").get_global_rect().get_center()*fit)
	await wait_for(.65)
	if not check(is_instance_valid(desk.packing),"the desk stamp opens folding and sealing"):finish();return
	await shot("03-fold")
	var packing=desk.packing
	check(packing.envelope_stock=="kraft","the same envelope reaches the folding and sealing desk")
	check(packing.paper_style==desk.composer.paper_style,"selected stock carries through folding")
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
	# The release can carry the final position before any matching motion event.
	await drag_path([w.letter_pos*fit,Vector2(720,410)*fit,Vector2(965,462)*fit,Vector2(965,548)*fit],"03-half-inserted",2,true)
	check(w.in_pocket and w.letter_pos.x+w.HALF_PAPER.x<=w.POCKET_RIGHT,"pushing sideways inside the mouth meets the paper sidewall")
	if not check(w.inserted and w.flap==0 and packing.stage=="ENVELOPE","sheet enters between the back and front pocket, flap stays open"):finish();return
	await shot("03-open-pocket")
	w.input(w.stamp,true)
	w.input(w.stamp,false)
	check(w.drag=="" and not w.impressed and packing.stage=="ENVELOPE","a tool cannot bypass the flap")
	await drag_path([Vector2(640,284)*fit,Vector2(720,535)*fit])
	check(packing.stage=="ENVELOPE" and w.flap==0,"bare wood beside the triangle cannot close the flap")
	await drag_path([Vector2(720,300)*fit,Vector2(720,410)*fit])
	await wait_for(.24)
	check(w.flap==0 and packing.stage=="ENVELOPE","release above the crease settles open for a retry")
	await drag_path([Vector2(720,270)*fit,Vector2(720,390)*fit,Vector2(720,525)*fit],"03-half-flap",1,true);await wait_for(.18)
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
	await shot("04-molten-wax")
	var pouring_position:Vector2=w.SEAM-w.pour_offset()
	await drag_at(w.spoon*fit,Vector2(1060,618)*fit)
	check(w.phase=="POUR" and not w.pour_committed and w.pellets,"releasing above bare wood keeps the wax in the spoon")
	var saved_spoon=w.get_script().new(packing)
	saved_spoon.restore(w.serialize())
	check(saved_spoon.phase=="POUR" and saved_spoon.spoon==w.spoon and not saved_spoon.pour_committed,"a missed pour survives reloading")
	var retry_label:Label=packing.get_node("FoldingCue")
	check(("spout" if english else "勺口") in retry_label.text,"miss updates the existing cue in place")
	await shot("04-retry")
	await drag_at(w.spoon*fit,pouring_position*fit);await wait_for(.28)
	check(w.phase=="POURING" and w.pour_good,"wax falls from the lip onto the closed seam")
	await shot("05-pouring")
	await wait_for(1.1)
	await drag_at(w.stamp*fit,(w.pool+Vector2(0,-77))*fit)
	check(w.phase=="STAMP" and not w.impressed,"a press on the bare envelope leaves the wax untouched")
	await wait_for(.48)
	check(w.stamp.distance_to(w.STAMP_REST)<1,"the missed stamp returns to its place")
	w.input(w.stamp,true)
	w.mouse_move(w.pool)
	w.tick(.04)
	w.input(w.pool,false)
	check(w.phase=="STAMP" and not w.impressed and w.returning_stamp,"a jolt is not a seal")
	await wait_for(.55)
	packing.key_action(true)
	w.tick(.25)
	check(w.drag=="stamp" and w.press_time>=w.MIN_CONTACT,"keyboard pressure reaches the wax")
	packing.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	packing.key_action(false)
	check(w.phase=="STAMP" and w.drag=="" and not w.impressed,"focus loss never signs a letter")
	await wait_for(.55)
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
	check(desk.state.sent[0].wax_seal=="sprig" and desk.state.sent[0].stamp=="Lighthouse","filed letter retains its postage and wax")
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
	await key(KEY_ENTER)
	check(desk.packing.working.phase=="PELLETS","keyboard lights the candle")
	await key(KEY_ENTER)
	check(desk.packing.working.phase=="MELT","keyboard picks the centre of a solid wax bead")
	await key(KEY_ENTER);await wait_for(3.6)
	check(desk.packing.working.phase=="POUR","keyboard holds the wax above the flame")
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
	check("STILL" in desk.state.rewards and "STILL" in desk.state.kept_words.values(),"the enclosed word can be cut into a future letter")
	check("Exchange" in preload("res://scripts/campaign/heirloom_words.gd").read(journey).words,"taking the actual reply enclosure collects Exchange")
	check(journey.state.heirloom.origins.Exchange=={"day":3,"source":"reply_scrap"},"Exchange records the resident reply, not a sea letter")
	desk.switch_letter("own")
	await wait_for()
	await click_at(desk.ui.get_node("DeskSeaMail").get_global_rect().get_center()*fit)
	await click_at(desk.coast.afloat[0].get_global_rect().get_center()*fit)
	var id:int=desk.coast.reading
	for delay in [.48,.56,.56]:
		await create_timer(delay).timeout
		await click_at(desk.coast.opener.tray.get_node("BottleNext").get_global_rect().get_center()*fit)
	await create_timer(.9).timeout
	await shot("07-sea-letter")
	var shared_button=desk.coast.find_child("SeaScrap0",true,false)
	if not check(is_instance_valid(shared_button),"the sea letter offers a real clipping"):finish();return
	await click_at(shared_button.get_global_rect().get_center()*fit)
	check(desk.active_letter()==str(desk.Letters.sea_letters[id].letter_id) and desk.leaf().layers.size()==1,"keep a fragment on its addressed reply")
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
		var pull:Button=desk.ui.get_node("StationeryDrawer")
		check(pull.get_rect()==desk.Desk.DRAWER_PULL,"the replacement button is on the visible drawer on day %d"%day)
		check(desk.ui.has_node("PrintedStock") and not desk.ui.has_node("UseTypewriter"),"the open folio shares the desk on day %d"%day)
		await click_at(desk.ui.get_node("StationeryDrawer").get_global_rect().get_center()*fit)
		await wait_for(.35)
		if not check(is_instance_valid(desk.modal) and desk.modal.name=="EnvelopeDrawer","front drawer opens on day %d"%day):return
		await shot(prefix+"-drawer")
		var kind:="kraft" if day%2==1 else "cream"
		var supply=desk.modal.find_child("Supply_"+kind,true,false)
		if not check(is_instance_valid(supply),"drawer contains selected stock on day %d"%day):return
		await click_at(supply.get_global_rect().get_center()*fit)
		await wait_for(.25)
		check(desk.modal==null and desk.draft().get("envelope_stock")==kind,"selected envelope reaches the draft on day %d"%day)
		await click_at(host.modal.exit_button.get_global_rect().get_center())
		check(not is_instance_valid(host.modal),"stand up in the post office on day %d"%day)

func _exercise_records(journey:RefCounted)->void:
	# Make unlocks on day three in the heirloom route.
	journey.state.day=3
	host.core.state.minute=13*60
	journey.state.minute=13*60
	host._shop_room("record_store")
	await wait_for(.45)
	var use_camera:=OS.get_cmdline_user_args().has("--record-shutter")
	var photo_path:=""
	var original_hash:=""
	if use_camera:
		var door=host.stage.get_node_or_null("LeaveShop")
		if not check(door!=null and door.is_visible_in_tree(),"shop exit is present before using the camera"):finish();return
		host._camera()
		await wait_for(.4)
		var camera=host.modal
		if not check(is_instance_valid(camera) and camera.name=="FieldCamera","the shop opens its camera"):finish();return
		var previous:String=camera.last_photo_path
		var hidden:=true
		for action:String in ["LeaveShop","ShopConversation","CampaignInteract"]:
			var control=host.stage.get_node_or_null(action)
			if control!=null and control.is_visible_in_tree():hidden=false
		check(hidden,"the full camera frame excludes shop actions, including the edges")
		await shot("camera-view")
		await click_at(camera.shutter.get_global_rect().get_center())
		var deadline:=Time.get_ticks_msec()+7000
		while (camera.capture_busy or camera.last_photo_path==previous) and Time.get_ticks_msec()<deadline:await process_frame
		photo_path=camera.last_photo_path
		if not check(not camera.capture_busy and photo_path!=previous and not photo_path.is_empty() and FileAccess.file_exists(photo_path),"the shutter saves a real in-game photograph"):finish();return
		original_hash=FileAccess.get_sha256(photo_path)
		if not out.is_empty():DirAccess.copy_absolute(ProjectSettings.globalize_path(photo_path),ProjectSettings.globalize_path(out.path_join("camera-exposure.png")))
		camera.request_close()
		await wait_for(.4)
		if not check(not is_instance_valid(host.modal) and door.is_visible_in_tree(),"the camera restores the shop exit and painted turntable"):finish();return
	var music=host.stage.find_child("RecordWorktable",true,false)
	if not check(music!=null,"record player is available during shop hours"):finish();return
	await click_at(music.get_global_rect().get_center())
	if not check(is_instance_valid(host.modal) and host.modal.name=="CreativeWorkshop","painted turntable opens the studio"):finish();return
	var studio=host.modal.desk
	check(host.sound._story_recording!=null and host.sound._story_recording.get_ref()==studio.player,"record preview uses the shared background ducking")
	studio.add_sample()
	studio.track.select(1);studio.samples.select(1);studio.add_sample()
	await shot("record-sound-desk")
	var wav=studio.model.mix()
	if not check(wav!=null and wav.get_length()>0 and studio.model.clips.size()==2,"two recorded sounds mix across two tracks"):finish();return
	await studio.begin_press()
	if not check(is_instance_valid(studio.press),"mix is loaded onto the original pressing table"):finish();return
	var press=studio.press
	check(press.title_input.text.is_empty(),"naming starts with a clean label")
	await click_at(press.next_button.get_global_rect().get_center())
	check(press.step==0 and press.title_input.has_focus(),"a name is required before printing")
	await click_at(press.title_input.get_global_rect().get_center())
	var typed:="Harbour"
	var keys:=[KEY_H,KEY_A,KEY_R,KEY_B,KEY_O,KEY_U,KEY_R]
	for i in keys.size():await key(keys[i],typed.unicode_at(i))
	if not check(press.title_input.text==typed and press.get_meta("album_record").title==typed,"workshop routes keyboard input to the record label"):finish();return
	press.artist_input.text="Anne"
	await press.advance()
	await wait_for(.3)
	if use_camera:
		await click_at(press.picker.choices.get_child(1).get_global_rect().get_center())
		if not check(is_instance_valid(studio.drawer),"open the album at the record printer"):finish();return
		var item=studio.drawer.find_child("CoverPhoto_0",true,false)
		if not check(item!=null and item.get_meta("photo_path")==photo_path,"the most recent photo is the new shop exposure"):finish();return
		var until:=Time.get_ticks_msec()+6000
		while item.get_node("PhotoPrint").image==null and Time.get_ticks_msec()<until:await process_frame
		check(item.get_node("PhotoPrint").image!=null,"the actual exposure has a thumbnail")
		await shot("camera-album")
		await click_at(item.get_global_rect().get_center())
		if not check(press.cover_source=="photo" and press.source_photo_id==photo_path.get_file(),"the chosen exposure reaches the proof"):finish();return
		await shot("camera-proof")
		await click_at(press.picker._tiles[0].get_global_rect().get_center())
		check(press.source_art_id==20000001 and press.picker.whole_art,"day 3 selects the full Composition 8")
		await shot("day-3-proof")
		await click_at(press.picker.choices.get_child(1).get_global_rect().get_center())
		await click_at(studio.drawer.find_child("CoverPhoto_0",true,false).get_global_rect().get_center())
		check(press.cover_source=="photo" and not press.picker.whole_art,"day 3 photo framing restored after artwork")
	await press.advance()
	if not check(press.step==2 and press.cover!=null,"cover frozen and printed with the player's title"):finish();return
	await shot("04-record-press")
	await click_at(press.PRINT_BUTTON.get_center())
	await wait_for(2.4)
	if not check(press.step==3,"press the actual printer button"):finish();return
	await drag_at(press.source_rect().get_center(),press.target_rect().get_center())
	await wait_for(1.45)
	if not check(press.step==4,"move the label to the centre"):finish();return
	await drag_hold(press.lever_knob(),press.lever_knob()+Vector2(0,147),.8)
	await wait_for(4.8)
	if not check(press.step==5,"the press responds to the red handle"):finish();return
	for stage in range(5,11):
		await press.complete_action()
		check(press.step==stage+1,"press or sleeve step "+str(stage))
	var records=studio.library.list_records()
	check("Make" in preload("res://scripts/campaign/heirloom_words.gd").read(journey).words,"pressing and filing an actual record collects Make")
	check(journey.state.heirloom.origins.Make=={"day":3,"source":"pressed_record"},"Make records the pressed disc on shelving")
	if check(records.size()==1,"one record persists on the shelf"):
		check(AudioStreamWAV.load_from_file(records[0].final_audio_path)!=null and FileAccess.file_exists(records[0].cover_path),"saved master and sleeve can be replayed")
		if use_camera:
			check(records[0].cover_source=="photo" and records[0].source_photo_id==photo_path.get_file(),"the sleeve remembers the captured photo")
			check(FileAccess.get_sha256(photo_path)==original_hash,"the press leaves the original photograph untouched")
	await wait_for(.55)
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
	if records_only:
		for day:int in [1,2,4,5]:
			journey.state.day=day
			host.core.state.minute=13*60
			journey.state.minute=13*60
			host._shop_room("record_store")
			await wait_for(.48)
			var player=host.stage.find_child("RecordWorktable",true,false)
			if not check(player!=null,"day %d turntable is present"%day):finish();return
			await click_at(player.get_global_rect().get_center())
			if not check(is_instance_valid(host.modal) and host.modal.name=="CreativeWorkshop","day %d opens the workshop"%day):finish();return
			var shared=host.modal.desk
			check(shared.day==day and shared.model.clips.size()==2,"day %d restores both tapes"%day)
			shared.open_shelf()
			await wait_for(.22)
			var change=shared.drawer.find_child("ReviseSleeve",true,false)
			if not check(change!=null,"day %d can revise a saved jacket"%day):finish();return
			await click_at(change.get_global_rect().get_center())
			if not check(is_instance_valid(shared.press) and shared.press.step==1,"day %d opens the proof"%day):finish();return
			check(shared.press.picker.title_line.text=="Harbour","day %d restores the name on the sleeve"%day)
			if use_camera:
				check(shared.press.cover_source=="photo" and shared.press.source_photo_id==photo_path.get_file() and shared.press.pending_photo!=null,"day %d restores the exposure before editing"%day)
			await click_at(shared.press.picker._tiles[0].get_global_rect().get_center())
			check(shared.press.cover_source=="print" and shared.press.source_art_id==20000001 and shared.press.picker.whole_art,"day %d selects the full Composition 8"%day)
			await shot("day-%d-proof"%day)
			await click_at(host.modal.exit_button.get_global_rect().get_center())
			check(is_instance_valid(shared.drawer) and shared.library.list_records().size()==1,"day %d cancels to shelf without another record"%day)
			await click_at(host.modal.exit_button.get_global_rect().get_center())
			await click_at(host.modal.exit_button.get_global_rect().get_center())
			check(host.view=="record_store" and not is_instance_valid(host.modal),"day %d returns to shop"%day)
	finish()


func exercise_folio(desk,fit:float)->void:
	var sheet=desk.ui.get_node("PrintedStock")
	var title:String=sheet.data.id
	var paper:Rect2=sheet.region_rect(0)
	await click_at((sheet.global_position+paper.get_center())*fit)
	if not check(desk.modal==null and desk.composer.placed().size()==1,"cut in the open folio and keep the draft in view"):return
	await click_at(desk.ui.get_node("RandomMaterial").get_global_rect().get_center()*fit)
	check(sheet.data.id!=title and desk.composer.placed().size()==1,"shuffle the material without replacing the draft")
	await shot("01-open-folio")
	await click_at(desk.ui.get_node("DeskSeal").get_global_rect().get_center()*fit)
	await wait_for(.6)
	check(desk.packing!=null and desk.preview!=null,"the collage can be folded and sealed")
	await shot("04-folding-the-collage")
