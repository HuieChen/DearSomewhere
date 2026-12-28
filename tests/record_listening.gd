extends "res://tests/creative_workshops.gd"

func run()->void:
	if not OS.get_user_data_dir().contains("workshop-qa"):
		quit(2)
		return
	if not out.is_empty():DirAccess.make_dir_recursive_absolute(out)
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size=Vector2i(960,540) if english else Vector2i(1280,720)
	host=Host.new()
	host.allow_display_changes=false
	root.add_child(host)
	host.preferences.values.language="en" if english else "zh"
	var journey=host.campaign.journey
	journey.new_journey()
	journey.state.intro_seen=true
	for day in [3,1,2,4,5]:
		journey.state.day=day
		host.core.state.minute=780
		journey.state.minute=780
		host._shop_room("record_store")
		await wait_for(.6)
		if day==3:await shot("room")
		check(host.stage.has_node("RecordWorktable"),"maker remains on day %d"%day)
		check(host.stage.has_node("PlayOldRecording")== (day>=2),"story record gate day %d"%day)
		await click_at(Vector2(189,799) if day%2 else Vector2(175,702))
		var desk=host.modal
		if not check(is_instance_valid(desk) and desk.name=="ShopListeningDesk","open player day %d"%day):
			finish()
			return
		check_cards(desk,"enter day %d"%day)
		if day==3:
			await shot("desk")
			check(desk.guide.get_line_count()==1,"intro fits above time")
			await exercise_deck(desk)
		else:
			await click_at(Vector2(204,848))
			await wait_for(.6)
			check(desk.player.playing,"play day %d"%day)
		if day%2:await key(KEY_ESCAPE)
		else:await click_at(Vector2(1525,72))
		await wait_for(.3)
		check(not is_instance_valid(host.modal) and not is_instance_valid(desk),"closed day %d"%day)
	finish()

func check_cards(desk,where:String)->void:
	var active:=0
	var aligned:=true
	var plain_removed:=true
	var visible:=true
	for i in desk.tabs.size():
		var tab:Button=desk.tabs[i]
		var chosen:=bool(tab.get_meta("chosen",false))
		if chosen:active+=1
		aligned=aligned and chosen==(desk.GENRES.keys()[i]==desk.genre)
		plain_removed=plain_removed and tab.get_theme_stylebox("normal") is StyleBoxEmpty and tab.get_theme_color("font_color").a==0
		visible=visible and tab.is_visible_in_tree() and tab.size==Vector2(164,54) and not tab.draw.get_connections().is_empty()
		for prev in i:
			visible=visible and not tab.get_rect().intersects(desk.tabs[prev].get_rect())
	check(desk.has_node("ShelfLip") and visible and plain_removed,where+" printed cards replace plain buttons without overlapping")
	check(active==1 and aligned,where+" only the selected genre lifts its record")

func exercise_deck(desk)->void:
	check(desk.catalogue.size()==500 and desk.tabs.size()==16,"full catalogue")
	# Timed lamp cues are indexed by the actual pressing, never by the
	# shelf currently visible while browsing. Validate every signature.
	var meter=desk.light
	var sample=desk.Album.new()
	var whole:PackedVector2Array=desk.deck.label_uv.duplicate()
	for n in desk.catalogue.size():
		meter.select(n,desk.catalogue[n])
		check(meter.intervals>0 and absf(.08*(meter.trace.size()-meter.STRIDE*meter.intervals)-desk.catalogue[n].seconds)<.32,"matched light strip %d"%n)
		desk.deck.serial=n+1
		check(desk._picture(n)!=null and desk.jackets.size()<=24,"art and cache %d"%n)
		desk._print(sample,n)
		var has_scan:bool=desk.catalogue[n].has("scan")
		desk.deck.mount_label(sample.picture if has_scan else null,sample.crop)
		if n==254:
			var rim:PackedVector2Array=desk.deck.label_uv
			var bounds:Vector2=sample.picture.get_size()
			var spindle:Vector2=(rim[0]+rim[36])*.5*bounds
			check(sample.crop==Rect2(203,274,562,562) and spindle.distance_to(Vector2(484,555))<.1,"Victor 35195 is centred on its own spindle")
			var radius_ok:=true
			for uv in rim:
				if absf((uv*bounds).distance_to(spindle)-269.76)>.1:radius_ok=false
			check(radius_ok,"the complete rim stays inside the printed label")
		else:
			check(not sample.crop.has_area() and desk.deck.label_uv==whole,"full original, no inherited crop %d"%(n+1))
		if n%10==0:await process_frame
		if check(desk._load_track(),"load %d"%n):
			check(absf(desk.catalogue[n].seconds-desk.player.stream.get_length())<.15,"duration %d"%n)
	sample.free()
	meter.select(4,desk.catalogue[5])
	check(meter.trace.is_empty() and meter.intervals==0,"mismatched recording cannot borrow another light")
	meter.follow(7.0,true,.04)
	check(meter.pulse==0.0,"mismatched recording has no synthetic beats")
	meter.follow(0,false,.09)
	var temperatures:Array[float]=[]
	for id in [4,5,88]:
		meter.select(id,desk.catalogue[id])
		var dim:=1.0
		var peak:=0.0
		var last:float=0
		for frame in 480:
			meter.follow(frame/60.0,true,1.0/60)
			if frame>60:
				peak=maxf(peak,meter.pulse);dim=minf(dim,meter.pulse)
				if absf(last-meter.warmth)>.025:check(false,"abrupt colour change")
			last=meter.warmth
		check(peak-dim>.1,"highlights follow accents %d"%id)
		temperatures.append(last)
		for frame in 36:meter.follow(0,false,1.0/60)
		check(meter.shade==Color.WHITE and meter.pulse==0.0 and meter.level==0.0,"rest after %d"%id)
	check(temperatures[0]-temperatures[1]>.45 and temperatures[2]<.25,"two jazz sides differ, quieter aria stays cool")
	# Let one piece travel from pianissimo through two changes of pace.
	# Time steps here sample the image logic only. The sleeve and needle
	# are exercised below against the real playback position.
	meter.select(82,desk.catalogue[82])
	var dusk:Color=Color.WHITE
	var bright:Color=Color.WHITE
	var peak_step:=0.0
	var earlier:Color=Color.WHITE
	var repaints:=0
	for frame in 4800:
		meter.follow(frame/60.0,true,1.0/60)
		if not meter.refresh_window(1.0/60):continue
		var tone:Color=meter.shade
		peak_step=maxf(peak_step,maxf(absf(tone.r-earlier.r),maxf(absf(tone.g-earlier.g),absf(tone.b-earlier.b))))
		earlier=tone
		repaints+=1
		if frame<12*60:dusk=tone
		if frame<42*60:bright=tone
	check(dusk.b>dusk.r and bright.r>bright.b,"same recording crosses cool and amber")
	check(peak_step<.055 and repaints<2000,"wood fades at a bounded rate")
	for frame in 36:meter.follow(0,false,1.0/60)
	check(meter.refresh_window(.001) and meter.case_colour==meter.PORCELAIN,"white frame after lift")
	desk._select(0)
	var contacts:Array[String]=[]
	host.sound.cue_played.connect(func(kind:String,_file:String):
		if kind.begins_with("needle_"):contacts.append(kind))
	var music:=AudioServer.get_bus_index("SolmereMusic")
	check(music>0 and host.sound._story_recording.get_ref()==desk.player,"music focus")
	await click_at(Vector2(488,484))
	await wait_for(1.2)
	await shot("playing")
	check(is_equal_approx(desk.deck.motor,1.0) and desk.deck.lift<.01,"33 rpm and stylus on the groove")
	check(desk.counter.self_modulate.g<.85 and desk.deck.lamp>.95,"light settles behind the playing side")
	check(host.sound._music_gain<.001,"background score faded out")
	check(desk.player.playing and desk.player.get_playback_position()>.3,"actual stream advances")
	check(desk.deck.angle<1.5 and desk.deck.rotation_phase>0,"needle drops and label rotates")
	check(AudioServer.get_bus_peak_volume_left_db(music,0)>-65,"music bus signal")
	await key(KEY_SPACE)
	var stopped:float=desk.cue_time
	var angle_at_lift:float=desk.deck.rotation_phase
	await wait_for(.45)
	check(desk.deck.lift>.99 and desk.deck.motor>0 and desk.deck.motor<.62 and desk.deck.rotation_phase!=angle_at_lift,"stylus up while platter coasts")
	await shot("lifted")
	check(desk.paused and desk.deck.angle>1.55 and not desk.deck.spinning,"paused and raised")
	check(desk.light.level<.02,"room recovers after a lift")
	await click_at(Vector2(195,846))
	await wait_for(.65)
	check(desk.player.get_playback_position()>stopped,"resume")
	check(contacts==["needle_land","needle_lift","needle_land"],"one soft contact per lift and landing")
	var old:float=desk.player.get_playback_position()
	await drag_hold(Vector2(294,590),Vector2(825,704),.55)
	check(not desk.player.playing and desk.deck.motor>.99 and desk.deck.lift>.9,"music off and motor running during the drag")
	await wait_for(.6)
	check(desk.player.playing and absf(desk.player.get_playback_position()-old)<.83,"a missed drop returns to the held groove")
	check(contacts.size()==5 and contacts[3]=="needle_lift" and contacts[4]=="needle_land","missed landing does not chatter")
	await drag_at(Vector2(294,590),Vector2(374,478))
	await wait_for(.5)
	check(desk.player.get_playback_position()>desk.player.stream.get_length()*.6,"drag needle")
	check(absf(desk.player.get_playback_position()-meter._last_sample)<.3,"seek follows the new groove")
	await click_at(Vector2(1340,823))
	check(desk.selected==1 and not desk.player.playing,"change safely")
	check(desk.deck.motor==0.0 and desk.deck.lift==1.0 and desk.deck.rotation_phase==0.0,"new side at rest, no motion from previous pressing")
	await drag_at(Vector2(1174,472),Vector2(899,674))
	check(desk.table.visible and not desk.player.playing and desk.cover.position==desk.JACKET.position,"missed drop returns sleeve")
	await click_at(Vector2(1174,472))
	if not check(desk.rack.visible,"open sleeve browser"):return
	await shot("shelf")
	for i in 5:
		await key(KEY_RIGHT)
		check(desk.page==(i+1)%5,"browse jazz page %d"%i)
	await key(KEY_LEFT)
	check(desk.page==4,"last page")
	for i in range(1,8):
		await click_at(desk.tabs[i].get_global_rect().get_center())
		check_cards(desk,"genre %d"%i)
		check(desk.genre==desk.GENRES.keys()[i],"category %d"%i)
	await shot("experiments")
	check(desk.genre=="sonic" and desk.group.size()==6,"experimental selection")
	await click_at(Vector2(196,329))
	check(desk.deck.serial==95 and desk.table.visible,"select sound experiment")
	await drag_at(Vector2(1188,439),Vector2(477,479))
	await wait_for(.8)
	await shot("sonic")
	check(desk.player.playing,"sleeve to platter")
	await click_at(Vector2(741,850))
	await click_at(desk.tabs[0].get_global_rect().get_center())
	await key(KEY_ESCAPE)
	check_cards(desk,"Escape restores playing section")
	check(desk.table.visible and desk.genre=="sonic" and desk.player.playing,"return without replacing")
	check(absf(desk.player.get_playback_position()-meter._last_sample)<.3,"listening light follows current side after browsing")
	await click_at(Vector2(741,850))
	for i in range(8,16):
		await click_at(desk.tabs[i].get_global_rect().get_center())
		check_cards(desk,"genre %d"%i)
		check(desk.genre==desk.GENRES.keys()[i] and desk.page==0,"new category %d"%i)
		await key(KEY_LEFT)
		check(desk.page==(desk.group.size()-1)/desk.PAGE_SIZE,"last spread %d"%i)
		if i==12:
			await key(KEY_RIGHT)
			var first=desk.rack.get_node("Sleeve0")
			var next=desk.rack.get_node("Sleeve1")
			check(first.get_node("ShelfJacket").crop.has_area() and not next.get_node("ShelfJacket").crop.has_area(),"Grand trio and its neighbour on the rack")
			await shot("brass-shelf")
			await click_at(first.get_global_rect().get_center())
			check(desk.deck.serial==255 and desk.cover.crop.get_center()==Vector2(484,555) and desk.deck.label_uv!=whole,"same framed label on both sides")
			await click_at(Vector2(204,848))
			await wait_for(.85)
			check(desk.player.playing,"Grand trio rotates")
			await shot("brass-playing")
			await key(KEY_RIGHT)
			check(desk.deck.serial==256 and not desk.cover.crop.has_area() and desk.deck.label_uv==whole,"adjacent scan recovers full framing")
			await key(KEY_LEFT)
			check(desk.deck.serial==255 and desk.cover.crop.has_area() and desk.deck.label_uv!=whole,"reselect cached scan")
			await click_at(Vector2(741,850))
		if i==8:
			await key(KEY_RIGHT)
			await click_at(Vector2(196,329))
			check(desk.deck.serial==101 and desk.cover.picture!=null,"side 101")
			await click_at(Vector2(741,850))
	await shot("last-rack")
	var last=desk.rack.get_node("Sleeve%d"%(desk.group.size()-1))
	await click_at(last.get_global_rect().get_center())
	check(desk.deck.serial==500 and desk.cover.picture!=null,"side 500")
	await click_at(Vector2(204,848))
	await wait_for(.8)
	check(desk.player.playing,"play last record")
	await shot("last")
	await click_at(Vector2(741,850))
	await click_at(desk.tabs[8].get_global_rect().get_center())
	await key(KEY_ESCAPE)
	check(desk.genre=="popular" and desk.deck.serial==500 and desk.player.playing,"changing shelves preserves last record")
	var opera:int=desk.GENRES.keys().find("opera")
	await click_at(desk.tabs[opera].get_global_rect().get_center())
	check(desk.deck.serial==89 and desk.deck.label_scan==null and desk.cover.picture!=null and "Roqueplan" in desk.cover.tooltip_text,"credited painting for Tosca")
	await shot("painting")
	desk._cue(1.0)
	await wait_for(2)
	check(not desk.player.playing and desk.deck.angle>1.55 and not desk.deck.spinning,"natural runout")
	for width in [1920,2560]:
		root.size=Vector2i(width,width*9/16)
		await wait_for(.35)
		await shot("wide%d"%width)
	root.size=Vector2i(960,540) if english else Vector2i(1280,720)
	await wait_for(.3)
