extends "res://tests/creative_workshops.gd"

# Route actual UI events through the listening table, followed by a known
# left / silence / right clip under isolated user data. Dummy driver only.
func run()->void:
	if not OS.get_user_data_dir().contains("workshop-qa") or AudioServer.get_driver_name()!="Dummy":
		quit(2)
		return
	root.unfocusable=true
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size=Vector2i(960,540) if english else Vector2i(1600,900)
	host=Host.new()
	host.allow_display_changes=false
	root.add_child(host)
	host.preferences.values.language="en" if english else "zh"
	host.core.new_game()
	var journey=host.campaign.journey
	journey.new_journey()
	journey.state.intro_seen=true
	journey.state.day=3
	journey.state.briefings={"3":true}
	host.core.state.minute=780
	journey.state.minute=780
	host._shop_room("record_store")
	await wait_for(.75)
	await click_at(Vector2(189,799))
	var desk=host.modal
	if not check(is_instance_valid(desk) and desk.name=="ShopListeningDesk","listen inside the record store"):
		finish()
		return
	for i in 5:await key(KEY_RIGHT)
	await click_at(Vector2(487,483))
	await wait_for(1.6)
	var stream:AudioStream=desk.player.stream
	if not check(desk.player.playing and desk.deck.serial==6,"sixth jazz side is spinning"):
		finish()
		return
	var when:float=desk.player.get_playback_position()
	await shot("01-playing")
	await click_at(Vector2(720,842))
	await wait_for(.7)
	# Capture the two clocks in one frame. Encoding a PNG synchronously keeps
	# the audio thread going while this test holds up the render thread.
	var offset_before:float=absf(desk.light._last_sample-desk.player.get_playback_position())
	var start_capture:=Time.get_ticks_msec()
	await shot("02-shelf")
	var offset_on_disk:float=absf(desk.light._last_sample-desk.player.get_playback_position())
	print("SHELF_CLOCK before=",offset_before," encoding_ms=",Time.get_ticks_msec()-start_capture," on_disk=",offset_on_disk)
	var worst:=offset_before
	for frame in 12:
		await RenderingServer.frame_post_draw
		worst=maxf(worst,absf(desk.light._last_sample-desk.player.get_playback_position()))
	print("SHELF_DRAW worst=",worst)
	var active:Button=desk.rack.get_node("Sleeve5")
	check(active.has_node("ListeningTab") and active.has_focus(),"listening tab follows keyboard focus onto the correct sleeve")
	check(active.get_global_rect().end.x<=desk.rack.get_node("Sleeve6").get_global_rect().position.x,"tab leaves room for the next sleeve")
	check(desk.rack.visible and desk.player.get_playback_position()>when,"shelf keeps time")
	check(desk.light.level>.97 and worst<.28,"room still follows the groove")
	await click_at(desk.tabs[1].get_global_rect().get_center())
	await wait_for(.55)
	await shot("03-other")
	check(desk.rack.find_child("ListeningTab",true,false)==null,"no marker borrowed by another genre")
	check(desk.genre=="blues" and desk.deck.serial==6 and desk.player.stream==stream,"looking in another bin does not replace the pressing")
	check(desk.light.level>.97 and desk.counter.self_modulate.b>desk.counter.self_modulate.r,"the old side still sets the colour")
	await click_at(desk.tabs[0].get_global_rect().get_center())
	await click_at(desk.rack.get_node("Sleeve5").get_global_rect().get_center())
	check(desk.table.visible and desk.player.stream==stream and desk.player.playing and desk.player.get_playback_position()>when,"select playing sleeve without restarting")
	if not desk.player.playing:
		await key(KEY_SPACE)
		await wait_for(.65)
	await key(KEY_SPACE)
	await wait_for(.66)
	var held:float=desk.cue_time
	check(desk.paused and held>.1,"needle lifted")
	await click_at(Vector2(720,842))
	await shot("04-paused")
	var tag=desk.rack.get_node_or_null("Sleeve5/ListeningTab")
	if check(is_instance_valid(tag),"find paused sleeve"):
		await click_at(tag.get_global_rect().end-Vector2(7,14))
	else:
		await click_at(desk.rack.get_node("Sleeve5").get_global_rect().get_center())
	check(desk.paused and is_equal_approx(desk.cue_time,held),"lift point survives shelf return")
	await key(KEY_SPACE)
	await wait_for(.55)
	check(desk.player.playing and desk.player.get_playback_position()>held,"resume from the same groove")
	await click_at(Vector2(720,842))
	await click_at(desk.rack.get_node("Sleeve0").get_global_rect().get_center())
	await wait_for(.65)
	check(desk.deck.serial==1 and not desk.player.playing and desk.light.level==0,"different sleeve rests naturally")
	# Natural end while a shelf is open must not leave an orphaned flag.
	desk._cue(.99)
	await wait_for(.96)
	await click_at(Vector2(720,842))
	await wait_for(2.5)
	check(not desk.player.playing and desk.rack.visible and desk.light.level<.01,"end of side returns the original light behind the sleeves")
	var finished=desk.rack.get_node_or_null("Sleeve0/ListeningTab")
	check((not is_instance_valid(finished) or not finished.visible) and desk.rack.get_node("Sleeve0").accessibility_name==desk._caption(desk.catalogue[0]),"finished side removes tab and playing caption")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	await wait_for(.45)
	host._recorder()
	await wait_for(.3)
	var rec=host.modal
	if not check(is_instance_valid(rec) and rec.name=="FieldRecorder","field recorder opens"):
		finish()
		return
	var path:="user://qa/meter"
	DirAccess.make_dir_recursive_absolute(path)
	var file:=path+"/Recording_probe.wav"
	var wave:=AudioStreamWAV.new()
	wave.mix_rate=12000
	wave.stereo=true
	wave.format=AudioStreamWAV.FORMAT_16_BITS
	var samples:=PackedByteArray()
	samples.resize(4*36000)
	for i in 36000:
		# A short, non-musical test signal with silent channels by construction.
		if i<10800 or i>=21000:
			samples.encode_s16(i*4+(2 if i>=21000 else 0),6500 if i%2 else -6500)
	wave.data=samples
	check(wave.save_to_wav(file)==OK,"stereo test clip saved")
	rec.directory=path
	rec._refresh_library()
	await wait_for()
	await click_at(rec.play_button.get_global_rect().get_center())
	await wait_for(.19)
	print("START ",rec.levels," ",rec.playback.get_playback_position())
	check(rec.playback.playing and rec.levels.x>.14 and rec.levels.y<.001,"meter follows the left recording channel")
	var trace:PackedVector2Array=rec.dock.trace
	check(trace.size()==rec.dock.SAMPLES and trace[0].x==rec.dock.TRACE.position.x and trace[-1].x==rec.dock.TRACE.end.x,"paper uses the whole recorded interval")
	var baseline:float=rec.dock.TRACE.get_center().y
	check(trace.size()>0 and absf(trace[0].y-baseline)>5 and absf(trace[-1].y-baseline)>5 and is_equal_approx(trace[trace.size()/2].y,baseline),"ink matches both sound passages and the silent gap")
	await shot("05-replay")
	await wait_for_position(rec,1.48)
	print("GAP ",rec.levels," ",rec.playback.get_playback_position())
	check(rec.playback.playing and rec.levels.length()<.11,"meter falls in a recorded quiet passage")
	await wait_for_position(rec,2.18)
	print("RIGHT ",rec.levels," ",rec.playback.get_playback_position())
	check(rec.playback.playing and rec.levels.x<.01 and rec.levels.y>.14,"meter follows the right recording channel")
	await shot("06-right")
	await click_at(rec.play_button.get_global_rect().get_center())
	check(not rec.playback.playing and not host.sound.recorder_playback,"stop restores live listening")
	await click_at(rec.play_button.get_global_rect().get_center())
	await wait_for(.12)
	check(rec.playback.playing and rec.levels.x>.14 and rec.levels.y<.001,"cached replay starts with its own left channel")
	await click_at(rec.find_child("CloseRecorder",true,false).get_global_rect().get_center())
	await wait_for(.25)
	check(not is_instance_valid(host.modal) and not host.sound.recorder_focus,"close during playback restores the street")
	# The other four days reuse the same table, but surrounding shop entry
	# points differ. Go back in rather than keeping day three's player.
	for day in [1,2,4,5]:
		journey.state.day=day
		journey.state.minute=780
		host.core.state.minute=780
		host._shop_room("record_store")
		await wait_for(.6)
		await click_at(Vector2(189,799) if day%2 else Vector2(175,702))
		var table=host.modal
		if not check(is_instance_valid(table) and table.name=="ShopListeningDesk","re-enter shop day %d"%day):break
		await click_at(Vector2(204,848))
		await wait_for(.9)
		var start:float=table.player.get_playback_position()
		await click_at(Vector2(720,842))
		await wait_for(.52)
		var marker=table.rack.get_node_or_null("Sleeve0/ListeningTab")
		if not check(is_instance_valid(marker) and marker.is_visible_in_tree() and table.light.level>.97,"playing sleeve day %d"%day):break
		await click_at(marker.get_global_rect().end-Vector2(9,24))
		check(table.table.visible and table.player.playing and table.player.get_playback_position()>start,"same playback position advances day %d"%day)
		await key(KEY_ESCAPE)
		await wait_for(.2)
	finish()


func wait_for_position(rec,seconds:float)->void:
	var until:=Time.get_ticks_msec()+2500
	while rec.playback.playing and rec.playback.get_playback_position()<seconds and Time.get_ticks_msec()<until:
		await process_frame
