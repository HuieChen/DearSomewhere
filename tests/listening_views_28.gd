extends "res://tests/creative_workshops.gd"

# Under --all-sides play the first record in each bin, using only player
# actions to change sides and place the needle. No forced lighting or clock.
func run()->void:
	if out.is_empty() or not OS.get_user_data_dir().contains("workshop-qa") or AudioServer.get_driver_name()!="Dummy" or not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):
		quit(2)
		return
	root.unfocusable=true
	root.mode=Window.MODE_WINDOWED
	await process_frame
	root.position=Vector2i(-11000,-11000)
	root.size=Vector2i(960,540) if english else Vector2i(1600,900)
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
	j.new_journey()
	j.state.intro_seen=true
	j.state.day=3
	j.state.briefings={"3":true}
	j.state.events.grandmother.done=true
	j.state.events.grandmother.step=4
	host.core.state.minute=780
	j.state.minute=780
	print("WINDOW ",root.size)
	host._shop_room("record_store")
	await wait_for(.8)
	await click_at(Vector2(189,799))
	await wait_for(.45)
	var desk=host.modal
	if not check(is_instance_valid(desk) and desk.name=="ShopListeningDesk","enter listening desk"):
		finish()
		return
	var samples:Array=[]
	var all_sides:bool=OS.get_cmdline_user_args().has("--all-sides")
	var cues:=[14,146,34,18,50,22,154,66,102,26,178,42,70,22,150,14]
	var runs:=[0,1,2,5]
	if all_sides:runs=range(16)
	check(desk.time_scale.mouse_filter==Control.MOUSE_FILTER_IGNORE and desk.time_scale.get_rect().encloses(desk.clock_label.get_rect()),"the scale frames the time without intercepting input")
	check(desk.time_scale.get_global_rect().end.x<desk.table.get_node("Browse").get_global_rect().position.x,"scale clear of browse")
	await shot("idle")
	await click_at(desk.table.get_node("Next").get_global_rect().get_center())
	check(desk.selected==1,"next face")
	await click_at(desk.table.get_node("Previous").get_global_rect().get_center())
	check(desk.selected==0,"previous face")
	for n in runs:
		await click_at(desk.tabs[n].get_global_rect().get_center())
		var style:String=desk.GENRES.keys()[n]
		if not check(desk.genre==style and desk.selected==0,"pick "+style):
			finish()
			return
		await wait_for(.36)
		var timings:Array=[cues[n]]
		if all_sides and (n==1 or n==3 or n==11):timings.append({1:26,3:54,11:130}[n])
		for sec:int in timings:
			var row:Dictionary=desk.catalogue[desk.deck.serial-1]
			var part:float=(float(sec)-1.65)/float(row.seconds)
			var point:Vector2=desk.deck.get_global_rect().position+desk.deck.CENTER
			var target:Vector2=point+Vector2(lerpf(224,98,part),0)
			var arm:Vector2=desk.deck.get_global_rect().position+desk.deck.HINGE+Vector2.from_angle(desk.deck.angle)*292
			await drag_at(arm,target)
			var then:=Time.get_ticks_msec()
			while (desk.dropping or not desk.player.playing) and Time.get_ticks_msec()-then<3500:await process_frame
			await wait_for(1.68)
			var light=desk.light
			var actual:float=desk.player.get_playback_position()
			check(desk.player.playing and not desk.paused and not desk.dropping and desk.deck.lift<.05,"playing "+style)
			check(light.level>.98 and light.intervals>0 and absf(actual-sec)<2.25 and absf(light._last_sample-actual)<.26,"LP02 "+style+" "+str(actual))
			check(desk._scale_mark==roundi(desk.deck.fraction*440) and absf(desk.deck.fraction-actual/row.seconds)<.01,"scale follows actual needle "+style)
			var key_id:="side-%02d-%s-%03d"%[n+1,style,sec]
			var meta:={"key":key_id,"style":style,"title":row.title,"serial":desk.deck.serial,"seconds":actual,"clock":desk.clock_label.text,"warmth":light.warmth,"pace":light.pace,"openness":light.openness,"swell":light.swell,"treble":light.treble,"shade":light.shade.to_html(false),"case":light.case_colour.to_html(false),"hash":row.sha256}
			samples.append(meta)
			print("AT ",JSON.stringify(meta))
			await shot(key_id)
			if n==0:
				await click_at(Vector2(720,842))
				await wait_for(.46)
				check(desk.player.playing and desk.rack.visible,"playing on shelf")
				var first:Control=desk.rack.get_node("Sleeve0")
				check(first.has_node("ShelfJacket") and first.get_node("ShelfJacket").on_shelf and not desk.cover.on_shelf,"shelf print and deck jacket kept separate")
				await shot("rack")
				await key(KEY_ESCAPE)
				await wait_for(.3)
				await key(KEY_SPACE)
				await wait_for(.93)
				check(desk.paused and light.level<.02,"pausing")
				await shot("paused")
				await key(KEY_SPACE)
				await wait_for(1.18)
				check(not desk.paused and desk.player.playing and desk.player.get_playback_position()>actual,"resume")
	if all_sides:
		check(samples.size()==19,"all bins and three second positions")
		for pair in [[1,2],[4,5],[13,14]]:
			var a:Dictionary=samples[pair[0]]
			var b:Dictionary=samples[pair[1]]
			check(a.hash==b.hash and absf(a.warmth-b.warmth)>.30 and a.shade!=b.shade,"same pressing changes with passage "+a.style)
	var file:=FileAccess.open(out.path_join("sides.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(samples,"  "))
	file.close()
	await key(KEY_ESCAPE)
	await wait_for(.5)
	host._world("post_office")
	await wait_for(1.1)
	host._recorder()
	await wait_for(.7)
	var rec=host.modal
	if not check(is_instance_valid(rec) and rec.name=="FieldRecorder","enter street recorder"):
		finish()
		return
	await shot("05-ready")
	for i in 2:
		await click_at(rec.record_button.get_global_rect().get_center())
		await wait_for(2.05+i*1.73)
		check(rec.recording,"record on street")
		if i==1:await shot("06-record")
		await wait_for(.86)
		await click_at(rec.record_button.get_global_rect().get_center())
		await wait_for(.4)
		check(rec.library_button.visible,"list after first recording")
	await click_at(rec.play_button.get_global_rect().get_center())
	await wait_for(1.0)
	check(rec.playback.playing,"replay")
	await shot("07-replay")
	await click_at(rec.library_button.get_global_rect().get_center())
	await wait_for(.25)
	await shot("08-list")
	check(rec.library.item_count==2 and rec.dock.trace.size()==61 and rec.playback.playing,"two takes and replay trace")
	await click_at(rec.visual_hint.get_global_rect().get_center())
	check(rec.visual_hint.button_pressed,"paper check enables direction hint")
	await wait_for(.75)
	await shot("08-check")
	await click_at(rec.visual_hint.get_global_rect().get_center())
	check(not rec.visual_hint.button_pressed,"second click clears direction hint")
	await wait_for(3.6)
	check(not rec.playback.playing,"replay reaches end")
	await shot("09-library")
	var named:="A quiet afternoon" if english else "唱片店的午后"
	var saved_take:String=rec.selected_path
	await click_at(rec.title_edit.get_global_rect().get_center())
	for ch in named:
		await key(KEY_NONE,ch.unicode_at(0))
	await key(KEY_ENTER)
	await wait_for(.34)
	check(rec.library.get_item_text(0).begins_with(named),"rename on the note")
	await shot("09-named")
	await key(KEY_ESCAPE)
	await wait_for(.35)
	check(not rec.library.get_parent().visible and root.gui_get_focus_owner()==rec.library_button,"escape restores focus")
	await shot("10-closed")
	await click_at(rec.find_child("CloseRecorder",true,false).get_global_rect().get_center())
	await wait_for(.35)
	# Bring the actual saved WAV upstairs. Open it through Anne's satchel
	# and close it again, without starting a new recording in the loft.
	j.state.view="postal_loft"
	host.campaign._build_loft()
	await wait_for(.75)
	await key(KEY_B)
	await wait_for(.42)
	var tape:Button=null
	for i in host._bag_entries.size():
		if host._bag_entries[i].id==saved_take:
			tape=host._bag_slots[i]
			break
	if not check(is_instance_valid(tape),"saved recording in satchel"):
		finish()
		return
	tape.grab_focus()
	await process_frame
	await key(KEY_ENTER)
	await wait_for(.56)
	var loft=host.modal
	if not check(is_instance_valid(loft) and loft.name=="FieldRecorder" and loft.library_only,"loft playback"):
		finish()
		return
	check(not loft.record_button.is_visible_in_tree() and loft.selected_path==saved_take and loft.title_edit.text==named,"same name and recording in loft")
	await click_at(loft.play_button.get_global_rect().get_center())
	await wait_for(1.35)
	check(loft.playback.playing and loft.dock.trace.size()==loft.dock.SAMPLES,"replay named take")
	await shot("11-loft")
	await key(KEY_ESCAPE)
	await wait_for(.42)
	check(is_instance_valid(host.modal) and host.modal.name=="CampaignSatchel" and host._bag_entries[host._bag_selected_index].id==saved_take,"return to the same take")
	await key(KEY_ESCAPE)
	await wait_for(.38)
	finish()
