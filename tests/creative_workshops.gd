extends SceneTree

const Host = preload("res://scripts/rebuild/final_playable.gd")
const Slugs = preload("res://modules/letter_office/type_slugs.gd")
var host
var errors: Array[String] = []
var out := ""
var english := false
var records_only := false
var letters_only := false
var checks := 0

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-out="):out=arg.trim_prefix("--qa-out=")
		if arg=="--english":english=true
		if arg=="--records-only":records_only=true
		if arg=="--letters-only":letters_only=true
	run.call_deferred()

func check(ok:bool,what:String) -> bool:
	checks+=1
	if not ok:errors.append(what);push_error(what)
	return ok

func wait_for(seconds:float=.20) -> void:
	await create_timer(seconds).timeout

func click_at(at:Vector2) -> void:
	var point:=root.get_final_transform()*at
	var motion:=InputEventMouseMotion.new()
	motion.position=point
	motion.global_position=point
	Input.parse_input_event(motion)
	for pressed:bool in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=point;e.global_position=point;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=pressed
		Input.parse_input_event(e)
		await process_frame
	await wait_for()

func drag_at(start:Vector2,end:Vector2)->void:
	for i in 4:
		var point:=root.get_final_transform()*(start if i<2 else end)
		if i==0 or i==2:
			var e:=InputEventMouseMotion.new()
			e.position=point;e.global_position=point;e.button_mask=MOUSE_BUTTON_MASK_LEFT if i==2 else 0
			Input.parse_input_event(e)
		else:
			var e:=InputEventMouseButton.new()
			e.position=point;e.global_position=point;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=i==1
			e.button_mask=MOUSE_BUTTON_MASK_LEFT if e.pressed else 0
			Input.parse_input_event(e)
		await process_frame

func drag_path(points:Array,frame:="",at_step:=-1)->void:
	for i in points.size():
		var point:Vector2=root.get_final_transform()*points[i]
		var e:=InputEventMouseMotion.new()
		e.position=point;e.global_position=point;e.button_mask=MOUSE_BUTTON_MASK_LEFT if i>0 else 0
		Input.parse_input_event(e);await process_frame
		if i==at_step:await shot(frame)
		if i==0 or i==points.size()-1:
			var b:=InputEventMouseButton.new()
			b.position=point;b.global_position=point;b.button_index=MOUSE_BUTTON_LEFT;b.pressed=i==0;b.button_mask=MOUSE_BUTTON_MASK_LEFT if b.pressed else 0
			Input.parse_input_event(b);await process_frame
	await wait_for(.2)

func drag_hold(first:Vector2,last:Vector2,seconds:float)->void:
	var down:=InputEventMouseButton.new()
	down.position=root.get_final_transform()*first;down.global_position=down.position;down.button_index=MOUSE_BUTTON_LEFT;down.pressed=true
	Input.parse_input_event(down);await process_frame
	var move:=InputEventMouseMotion.new()
	move.position=root.get_final_transform()*last;move.global_position=move.position;move.button_mask=MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(move);await wait_for(seconds)
	var up:=InputEventMouseButton.new()
	up.position=move.position;up.global_position=up.position;up.button_index=MOUSE_BUTTON_LEFT
	Input.parse_input_event(up);await process_frame

func key(code:Key,unicode:int=0) -> void:
	for pressed:bool in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code;event.physical_keycode=code;event.unicode=unicode;event.pressed=pressed
		Input.parse_input_event(event)
		await process_frame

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
	journey.state.day=2
	journey.state.intro_seen=true
	host.preferences.values.language="en" if english else "zh"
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
	if not check(target!=null and ledge!=null and sorting!=null,"chair, window ledge and mail tray exist"):finish();return
	check(not sorting.get_global_rect().intersects(ledge.get_global_rect()),"mail slots and writing ledge remain separate")
	for retired in [Vector2(1090,721),Vector2(1275,689)]:
		await click_at(retired)
		if not check(not is_instance_valid(host.modal),"the foreground writing tools are retired"):finish();return
	await click_at(ledge.get_global_rect().get_center())
	if not check(is_instance_valid(host.modal) and host.modal.name=="CreativeWorkshop","touch the window ledge to sit down"):finish();return
	await click_at(host.modal.exit_button.get_global_rect().get_center())
	await click_at(Vector2(426,635))
	if not check(is_instance_valid(host.modal) and host.modal.name=="CreativeWorkshop","the painted chair opens the same desk"):finish();return
	var desk=host.modal.desk
	await shot("00-seated")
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
		var arrows=desk.modal.get_children().filter(func(x):return x is Button and x.text=="›")
		await click_at(arrows[-1].get_global_rect().get_center()*fit)
		await wait_for()
		sheet=desk.modal.get_child(0)
	if not check(sheet.data.id=="receipt","select the June 17 cafe receipt"):finish();return
	var cut_rect:Rect2=sheet.region_rect(0)
	await click_at((sheet.global_position+cut_rect.get_center())*fit)
	await wait_for()
	check(desk.composer.placed().size()==1,"cut an authored fragment from Mara’s papers")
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
	var usable_wood := Rect2(0,0,1440,760)
	check(usable_wood.encloses(machine.ART_TO_DESK * machine.Desk.MACHINE_SOURCE),"whole machine rests above the front edge of the desk")
	check(usable_wood.encloses(machine.ART_TO_DESK * Rect2(18,400,181,199)),"all four corners of the loose paper are on the desk")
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
	await drag_at(paper,paper-Vector2(0,115));await wait_for(.3)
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
	await click_at(desk.ui.get_node("DeskSeal").get_global_rect().get_center()*fit)
	await wait_for(.65)
	if not check(is_instance_valid(desk.packing),"the desk stamp opens folding and sealing"):finish();return
	await shot("03-fold")
	var packing=desk.packing
	check(packing.paper_style==desk.composer.paper_style,"selected stock carries through folding")
	check(not is_instance_valid(machine) or not machine.is_visible_in_tree(),"the typewriter has left the surface")
	var edge:=Vector2(720,535)
	await drag_at(edge*fit,(edge-Vector2(0,132))*fit)
	await wait_for(.5)
	if not check(packing.stage=="ENVELOPE" and packing.working.HALF_PAPER*2==Vector2(328,232),"one fold keeps the full width and fits the pocket"):finish();return
	await click_at(packing.postage_rect(1).get_center()*fit)
	var w=packing.working
	# Approach from outside the pocket; sliding over the face from the side cannot insert a sheet.
	await drag_path([w.letter_pos*fit,Vector2(470,340)*fit,Vector2(470,550)*fit,Vector2(720,550)*fit])
	check(not w.inserted,"the face of the envelope cannot swallow the sheet")
	check(w.letter_pos.y+w.HALF_PAPER.y<430,"retry leaves the bottom edge above the envelope mouth")
	await drag_path([w.letter_pos*fit,Vector2(720,462)*fit,Vector2(720,548)*fit],"03-half-inserted",1)
	if not check(w.inserted and w.flap==0 and packing.stage=="ENVELOPE","sheet enters between the back and front pocket, flap stays open"):finish();return
	await shot("03-open-pocket")
	await drag_path([Vector2(720,270)*fit,Vector2(720,390)*fit,Vector2(720,525)*fit],"03-half-flap",1);await wait_for(.18)
	if not check(packing.stage=="WAX_SEAL" and w.flap==1,"closing by hand exposes the seam for wax"):finish();return
	await drag_path([w.match_pos*fit,Vector2(112,693)*fit,Vector2(226,694)*fit,w.WICK*fit])
	check(w.candle and w.phase=="PELLETS","strike on the side of the matchbox and light the wick")
	await drag_at(Vector2(310,600)*fit,w.spoon*fit)
	check(w.pellets and w.heat==0,"the cold spoon holds solid wax")
	await drag_at(w.spoon*fit,(w.WICK-Vector2(0,40))*fit);await wait_for(1.2)
	check(w.heat>0 and w.heat<1,"heat builds only above the burning wick")
	await shot("04-wax-in-spoon")
	await wait_for(2.4)
	if not check(w.phase=="POUR","wax is liquid before the pour"):finish();return
	var pouring_position:Vector2=w.SEAM-Vector2(-32,2).rotated(-.46)-Vector2(0,55)
	await drag_at(w.spoon*fit,pouring_position*fit);await wait_for(.28)
	check(w.phase=="POURING" and w.pour_good,"wax falls from the lip onto the closed seam")
	await shot("05-pouring")
	await wait_for(1.1)
	await drag_hold(w.stamp*fit,w.pool*fit,1.15)
	await shot("06-impression")
	await wait_for(2.1)
	if not check(desk.state.sent.size()==1,"one cooled impression files exactly one letter"):finish();return
	check(desk.state.sent[0].typed_body=="Dear Anne\nLove7." and desk.state.sent[0].wax_seal=="sprig" and desk.state.sent[0].stamp=="Lighthouse","filed letter retains its text, postage and wax")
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
	await drag_hold(wax.stamp*fit,wax.pool*fit,1.15)
	await wait_for(2.1)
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

func _exercise_records(journey:RefCounted)->void:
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
	if not check(press.step==4,"move the label to its outlined centre"):finish();return
	await drag_hold(Vector2(813,513),Vector2(813,660),.8)
	await wait_for(4.8)
	if not check(press.step==5,"the press responds to the red handle"):finish();return
	for stage in range(5,11):
		await press.complete_action()
		check(press.step==stage+1,"press or sleeve step "+str(stage))
	var records=studio.library.list_records()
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

