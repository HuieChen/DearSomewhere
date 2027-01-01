extends "res://tests/creative_workshops.gd"

# Isolated input only. Closing the listening desk must never leave a second
# copy of the music playing underneath the street or the next record.
func run()->void:
	if not OS.get_user_data_dir().contains("workshop-qa") or AudioServer.get_driver_name()!="Dummy" or not str(OS.get_cmdline_user_args()).contains("--final-save=user://qa/"):
		quit(2)
		return
	if not out.is_empty():DirAccess.make_dir_recursive_absolute(out)
	root.unfocusable=true
	root.mode=Window.MODE_WINDOWED
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size=Vector2i(960,540) if english else Vector2i(1280,720)
	host=Host.new()
	host.allow_display_changes=false
	root.add_child(host)
	host.preferences.values.language="en" if english else "zh"
	host.core.new_game()
	var journey=host.campaign.journey
	journey.new_journey()
	journey.state.intro_seen=true
	journey.state.briefings={}
	journey.state.events.grandmother.done=true
	journey.state.events.grandmother.step=4
	for day in range(1,6):
		journey.state.day=day
		journey.state.briefings[str(day)]=true
		journey.state.minute=780
		host.core.state.minute=780
		host._shop_room("record_store")
		await wait_for(.65)
		await exercise_day(day)
		if not errors.is_empty():break
	if errors.is_empty():
		host._title()
		await wait_for(.3)
		check(host._listening_session.is_empty(),"return to title clears the listening position")
	finish()

func open_player(tag:bool):
	await click_at(Vector2(175,702) if tag else Vector2(189,799))
	var desk=host.modal
	if not check(is_instance_valid(desk) and desk.name=="ShopListeningDesk","open shop player"):return null
	check(not desk.player.playing and not desk.deck.spinning and desk.player.stream==null,"entry never starts sound or loads an old stream")
	return desk

func exercise_day(day:int)->void:
	var desk=await open_player(false)
	if not is_instance_valid(desk):return
	check(desk.deck.serial==1 and not desk.paused and desk.cue_time==0,"day %d starts fresh"%day)
	await click_at(desk.tabs.back().get_global_rect().get_center())
	await key(KEY_LEFT)
	if not check(desk.deck.serial==500,"select the last popular recording"):return
	await drag_at(Vector2(195,600),Vector2(337,483))
	await wait_for(.95)
	if not check(desk.player.playing and desk.player.get_playback_position()>1,"needle landed away from the lead-in"):return
	var previous:WeakRef=weakref(desk.player)
	var at:float=desk.player.get_playback_position()
	if day%2:
		await key(KEY_SPACE)
		at=desk.cue_time
		await click_at(Vector2(1525,72))
	else:
		await key(KEY_ESCAPE)
	await wait_for(.25)
	if not check(not is_instance_valid(host.modal) and previous.get_ref()==null,"day %d releases player"%day):return
	var reopen_english:=not english if day==2 else english
	host.preferences.values.language="en" if reopen_english else "zh"
	if day==3:
		await click_at(host.stage.get_node("LeaveShop").get_global_rect().get_center())
		var until:=Time.get_ticks_msec()+10000
		while host.busy and Time.get_ticks_msec()<until:await process_frame
		if not check(host.view=="world" and not host.busy,"door returns to street with no player"):return
		host._shop_room("record_store")
		await wait_for(.6)
	desk=await open_player(true)
	if not is_instance_valid(desk):return
	check(desk.genre=="popular" and desk.deck.serial==500 and desk.selected==desk.group.size()-1,"same pressing after reopening on day %d"%day)
	check(desk.paused and absf(desk.cue_time-at)<.4 and desk.deck.lift>.99,"old groove waits for the player")
	check(desk.cover.album_title==desk.catalogue.back().title,"reopened sleeve matches the chosen side")
	check(desk.switch.text==("Resume" if reopen_english else "继续播放") and desk.guide.get_line_count()==1,"resume action and guidance")
	check(desk.deck.accessibility_name==desk.switch.text,"the platter uses the current language")
	check(absf(desk.deck.fraction-at/float(desk.catalogue.back().seconds))<.01,"time scale tracks the paused groove")
	if day==3:
		await shot("returned")
		await click_at(Vector2(720,842))
		var marker=desk.rack.find_child("ListeningTab",true,false)
		if not check(is_instance_valid(marker),"paused sleeve marked on its own page"):return
		await click_at(marker.get_global_rect().get_center())
		check(desk.paused and not desk.player.playing,"checking the sleeve stays quiet")
	if day==4:await drag_at(Vector2(1188,439),Vector2(477,479))
	else:await key(KEY_SPACE)
	await wait_for(.9)
	if not check(desk.player.playing and desk.player.get_playback_position()>at,"explicit resume from the held position"):return
	if day==3:
		await key(KEY_RIGHT)
		check(not desk.paused and not desk.player.playing and desk.cue_time==0,"new pressing never inherits the old groove")
		var serial:int=desk.deck.serial
		check(serial!=500 and desk.selected==0,"next wraps to the first sleeve in this section")
		await key(KEY_ESCAPE)
		await wait_for(.25)
		desk=await open_player(false)
		if not is_instance_valid(desk):return
		check(desk.deck.serial==serial and not desk.paused and desk.cue_time==0,"switch and immediately close keeps the new pressing at its start")
		desk._cue(1.0)
		check(absf(desk.player.stream.get_length()-desk.cue_time-.5)<.001,"manual seek to the centre leaves an audible tail")
		await wait_for(2.0)
		check(not desk.player.playing and not desk.deck.spinning,"new pressing finishes")
		await key(KEY_ESCAPE)
		await wait_for(.25)
		desk=await open_player(false)
		if not is_instance_valid(desk):return
		check(desk.deck.serial==serial and not desk.paused and desk.cue_time==0,"finished pressing rests at its start")
	if day==5:
		await key(KEY_SPACE)
		if not check(desk.paused,"lift needle for the runout fixture"):return
		# Place a paused cue deterministically, independent of audio buffer size.
		var tail:float=desk.player.stream.get_length()-.1
		desk.cue_time=tail
		await key(KEY_ESCAPE)
		await wait_for(.25)
		desk=await open_player(true)
		if not is_instance_valid(desk):return
		check(desk.deck.serial==500 and desk.paused and absf(desk.cue_time-tail)<.001,"last tenth of a second survives close")
		await key(KEY_SPACE)
		check(absf(desk.cue_time-tail)<.001,"resuming near runout does not replay half a second")
		await wait_for(2.0)
		check(not desk.player.playing and not desk.deck.spinning and not desk.paused and desk.cue_time==0,"runout clears the saved cue")
	await key(KEY_ESCAPE)
	await wait_for(.25)
	host.preferences.values.language="en" if english else "zh"
	check(not is_instance_valid(host.modal),"return to shop on day %d"%day)
