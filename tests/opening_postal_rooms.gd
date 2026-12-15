extends "res://tests/five_day_playthrough.gd"
## Exercise the normal Start button and sample the film on rendered frames.
## Use isolated user data. Pass --qa-language=en and --qa-out=<directory> as needed.

func run()->void:
	var english:="--qa-language=en" in OS.get_cmdline_user_args()
	root.unfocusable=true
	root.size=Vector2i(960,540) if "--compact" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	root.content_scale_size=Vector2i(1600,900)
	evidence=evidence.trim_suffix("/")+"/"
	DirAccess.make_dir_recursive_absolute(evidence)
	host=Host.new()
	host.allow_display_changes=false
	root.add_child(host)
	host.size=Vector2(1600,900)
	host.preferences.set_value("language","en" if english else "zh")
	await settle(.6)
	if not await click("NewShift"):quit(1);return
	# The cover tag finishes its pickup animation before the film is attached.
	var start_deadline:=Time.get_ticks_msec()+10000
	while not is_instance_valid(node("OpeningCinematic")) and Time.get_ticks_msec()<start_deadline:
		await process_frame
	if not verify(is_instance_valid(node("OpeningCinematic")),"Start reaches the film after the tag animation"):quit(1);return
	var observed:Dictionary={}
	var exposure:Dictionary={}
	var layout:Dictionary={}
	var lens:Dictionary={}
	var moving:Dictionary={}
	var page_order:Array[String]=[]
	var address_on_paper:=true
	var held_seconds:=0.0
	var film_seconds:=0.0
	var previous_source_paused:=false
	var previous_text:=""
	var page_clearance:=true
	var right_paper_min:=1.0
	var desk_visible_alone:=0.0
	var framing_errors:=0
	var hill_cued:=false
	var ink_join:=false
	var hill_wipe:=false
	var caption_on_letter:=false
	var letter_seconds:=0.0
	var letter_transform:=Transform2D.IDENTITY
	var frames:=0
	var music_frames:=0
	var reading_frames:=0
	var crossfade:=false
	var bus_peak:=-100.0
	var previous_stamp:=Time.get_ticks_usec()
	var expected:Array=[]
	var film_script=preload("res://scripts/ui/opening_cinematic.gd")
	var scenes:Array=film_script.EN_LINES if english else film_script.ZH_LINES
	var shop:Array=scenes[0]
	if not verify(shop.size()==2,"two bookshop pages before Solmere"):quit(1);return
	verify(shop[0].begins_with("I’ve loved books" if english else "我从小就爱看书。") and shop[1].contains("mayflies" if english else "蜉蝣"),"Grandma speaks about her own reading")
	for group:Array in scenes:
		expected.append_array(group)
	var misplaced:=false
	var scroll_low:=1.0
	var interrupted:=false
	var speed_delta:=0.0
	var last_rate:=-1.0
	var joined_samples:=0
	var deadline:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<deadline:
		await RenderingServer.frame_post_draw
		var film=host.get_node_or_null("OpeningCinematic")
		if not is_instance_valid(film):break
		if film._music.playing and film._music.volume_linear>.005:
			music_frames+=1
			if film._reading_music.playing and film._reading_music.volume_linear>.005:crossfade=true
		if film._reading_music.playing and film._reading_music.volume_linear>.005:reading_frames+=1
		bus_peak=maxf(bus_peak,AudioServer.get_bus_peak_volume_left_db(0,0))
		frames+=1
		for image:Control in [film._envelope,film._video,film._loft_scene,film._desk_hold]:
			if not image.get_transform().is_equal_approx(Transform2D.IDENTITY):framing_errors+=1
		if frames==1:letter_transform=film._letter.get_global_transform()
		if film._envelope.visible:
			caption_on_letter=caption_on_letter or not film._copy.text.is_empty() or film._roll.modulate.a>.001
			if not film._letter.get_global_transform().is_equal_approx(letter_transform):framing_errors+=1
		var now:=Time.get_ticks_usec()
		var wall_seconds:=(now-previous_stamp)/1000000.0
		film_seconds+=wall_seconds
		if previous_source_paused:held_seconds+=wall_seconds
		previous_source_paused=film._video.paused
		var clear_text:String=film._copy.text if film.modulate.a*film._copy.modulate.a*film._copy.self_modulate.a>=.95 and not film._closing_title else ""
		if not clear_text.is_empty() and (page_order.is_empty() or page_order[-1]!=clear_text):
			page_order.append(clear_text)
		if not clear_text.is_empty() and clear_text==previous_text:
			exposure[clear_text]=float(exposure.get(clear_text,0.0))+(now-previous_stamp)/1000000.0
		previous_text=clear_text
		previous_stamp=now
		var pages:Array=film.EN_LINES[-1] if english else film.ZH_LINES[-1]
		var page:=pages.find(film._copy.text)
		var seconds:float=film._video.stream_position
		var attic_alpha:float=film._loft_scene.modulate.a
		var hill_start:float=film.SOURCE_SHOTS[3].x
		if attic_alpha>.999 and film._copy.text==scenes[2][-1] and film._video.paused and seconds>=hill_start:
			hill_cued=true
		if hill_cued and attic_alpha>.01 and attic_alpha<.99:
			hill_wipe=hill_wipe or seconds>hill_start and not film._video.paused
			ink_join=ink_join or (film._copy.text==scenes[3][0] and film._copy.modulate.a>.001)
		if not film._envelope.visible and not film._closing_title and not film._revealed:
			var rate:float=film._video.speed_scale
			if last_rate>=0.0:speed_delta=maxf(speed_delta,absf(last_rate-rate))
			last_rate=rate
			if page_order.size()>=1 and page_order.size()<8:
				scroll_low=minf(scroll_low,film._roll.modulate.a)
				if film._copy.text.is_empty():joined_samples+=1
				if film._roll.modulate.a<.94:interrupted=true
		if not clear_text.is_empty() and not layout.has(clear_text):
			var copy:=film._copy as Label
			var font:=copy.get_theme_font("font")
			var widths:Array[float]=[]
			for line:String in clear_text.split("\n"):
				widths.append(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,copy.get_theme_font_size("font_size")).x)
			layout[clear_text]=widths
			verify(copy.get_line_count()==widths.size() and widths.size()<=2 and copy.get_visible_line_count()==widths.size(),"no extra wrapped line: "+clear_text)
			verify(widths.min()>=widths.max()*.40 and widths.max()<=copy.size.x,"readable line balance: "+clear_text)
			if layout.size()<=10:
				root.get_texture().get_image().save_png(evidence+"caption-%02d.png"%layout.size())
		if clear_text in shop:
			var key_prefix:="shop%d_"%shop.find(clear_text)
			lens[key_prefix+"from"]=lens.get(key_prefix+"from",film._video.scale.x)
			lens[key_prefix+"to"]=film._video.scale.x
		if film._loft_scene.modulate.a>.99:
			lens["loft_from"]=lens.get("loft_from",film._loft_scene.scale.x)
			lens["loft_to"]=film._loft_scene.scale.x
		if seconds>=14.0 and not film._video.scale.is_equal_approx(Vector2.ONE):misplaced=true
		if clear_text==scenes[1][0]:
			lens["lamp_start"]=lens.get("lamp_start",film._video.scale.x)
			lens["lamp_end"]=film._video.scale.x
		if clear_text==scenes[5][0] or page>=0 and not clear_text.is_empty():
			# At the middle of the supplied parchment its top edge is 15% down.
			var paper_rect:Rect2=film._roll.get_global_rect()
			var nib:Vector2=film._video.get_global_transform()*Vector2(904,688)
			page_clearance=page_clearance and nib.y+4.0<paper_rect.position.y+paper_rect.size.y*.15
			if page!=2:
				lens["desk_peak"]=maxf(lens.get("desk_peak",1.0),film._video.scale.x)
				lens["desk_end"]=film._video.scale.x
		if seconds>=12.45 and seconds<13.37:
			right_paper_min=minf(right_paper_min,film._roll.modulate.a)
		if film._desk_hold.visible and film._roll.modulate.a<.01 and not film._closing_title:
			desk_visible_alone+=wall_seconds
		if clear_text in scenes[0] or clear_text in scenes[3] or clear_text in scenes[4]:
			if not moving.has(clear_text):
				moving[clear_text]={"from":seconds,"to":seconds,"playing":0,"paused":0}
			var progress:Dictionary=moving[clear_text]
			progress.to=seconds
			var state:String="paused" if film._video.paused else "playing"
			progress[state]+=1
		var ink:float=film._copy.modulate.a
		var label:=""
		if attic_alpha>.36 and attic_alpha<.64:
			label="loft-exit" if hill_cued else "loft-enter"
		elif film._envelope.is_visible_in_tree() and film.modulate.a>.98 and film._envelope.modulate.a>.98:
			var address:=film._envelope.find_child("OutsideAddress",true,false) as Control
			var collection:=film._envelope.find_child("HoldForCollection",true,false) as Control
			if is_instance_valid(address) and is_instance_valid(collection) and address.is_visible_in_tree() and collection.is_visible_in_tree():
				var clear_area:=Rect2(Vector2.ZERO,Vector2(1600,900))
				address_on_paper=address_on_paper and clear_area.encloses(address.get_global_rect()) and clear_area.encloses(collection.get_global_rect())
				letter_seconds+=wall_seconds
				label="annes-envelope"
		elif clear_text==scenes[0][0] and film._envelope.modulate.a<.05:
			label="bookshop-after-letter"
		if page>=0 and page<2 and ink>.01:
			misplaced=misplaced or seconds>=14.0 or film._desk_hold.visible
			if ink>.95:label="right-room-%d"%(page+1)
		elif page==2 and ink>.01 and not film._closing_title:
			misplaced=misplaced or (seconds<film.COUNTER_REVEALED and not film._desk_hold.visible)
			label="left-counter-held" if film._desk_hold.visible else "left-counter-first-ink"
		elif film._copy.text.is_empty() and seconds>=14.17 and seconds<14.50:label="original-wipe"
		elif desk_visible_alone>.10 and not film._closing_title:label="first-line"
		if film._closing_title and film._end_title.modulate.a>.98:label="blue-title"
		if not label.is_empty() and not observed.has(label):
			observed[label]={"source_seconds":seconds,"page":page,"ink_opacity":ink}
			var error:=root.get_texture().get_image().save_png(evidence+label+".png")
			verify(error==OK,"record "+label)
	lens["continuity"]={"scroll_min":scroll_low,"blank_ink_frames":joined_samples,"max_speed_step":speed_delta}
	verify(hill_cued and hill_wipe,"hill pre-rolled under the loft, moving through the dissolve")
	verify(ink_join,"next ink appears as the loft clears")
	verify(not interrupted and joined_samples>4,"same scroll stays through the shop, street, loft and dusk")
	verify(speed_delta<.12 and speed_delta>.0001,"picture ramps in and out of the original wipes")
	lens["framing_errors"]=framing_errors
	lens["sampled_frames"]=frames
	lens["uncaptioned_seconds"]=letter_seconds
	verify(framing_errors==0 and frames>100,"no added zoom, pan, roll or letter bounce")
	verify(not caption_on_letter and letter_seconds>1.0,"only the physical envelope during the opening hold")
	verify(music_frames>0 and crossfade and reading_frames>0,"source music crosses into the reading track")
	verify(host.sound.music.playing,"office guitar after normal playback")
	lens["peak_left_db"]=bus_peak
	verify(not misplaced,"the first two pages stay on the right and the final page stays at the counter")
	for label:String in ["annes-envelope","bookshop-after-letter","right-room-1","right-room-2","original-wipe","left-counter-first-ink","left-counter-held","blue-title"]:
		verify(observed.has(label),"saw "+label)
	verify(is_instance_valid(node("OpeningMossnerBubble")),"natural finish reaches Mossner's invitation")
	if is_instance_valid(node("OpeningMossnerBubble")):
		await click("OpeningMossnerBubble")
		verify(is_instance_valid(node("CampaignConversation")),"clicking starts dialogue")
	for words:String in expected:
		var units:=words.replace("\n"," ").split(" ",false).size() if english else words.replace("\n","").length()
		var minimum:=maxf(2.1, units/(3.0 if english else 7.2))
		verify(float(exposure.get(words,0.0))+.22>=minimum,"full-contrast reading time: "+words)
	verify(exposure.size()==expected.size(),"every page belongs to the selected language")
	verify(page_order==expected,"the addressed letter leads into the memories in the selected language")
	verify(address_on_paper,"the physical address stays within the window")
	for index:int in [0,3,4]:
		for words:String in scenes[index]:
			var movement:Dictionary=moving.get(words,{})
			verify(not movement.is_empty() and float(movement.to)-float(movement.from)>.08 and movement.playing>movement.paused*3,"movie advances underneath this readable memory: "+words)
	verify(layout.size()==expected.size() and lens.has("loft_from") and lens.has("lamp_start") and lens.has("desk_end"),"loft, bookshop and desk still play in full")
	verify(right_paper_min>.94 and page_clearance,"the parchment stays below the pen without a blink between the three right-room pages")
	verify(desk_visible_alone>.20 and observed.has("first-line"),"the written line is uncovered before the blue title")
	var receipt={"readable_seconds":exposure,"line_widths":layout,"camera":lens,"source_motion":moving,"page_order":page_order,"wall_seconds":film_seconds,"source_paused_seconds":held_seconds,"language":"en" if english else "zh","checks":checks,"failures":errors,"frames":observed}
	FileAccess.open(evidence+"postal-rooms.json",FileAccess.WRITE).store_string(JSON.stringify(receipt,"  "))
	print("OPENING_POSTAL_ROOMS checks=%d failures=%d"%[checks,errors.size()])
	if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	else:quit(1)

