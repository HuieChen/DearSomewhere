extends "res://tests/five_day_playthrough.gd"
## Render the actual end sequence. Only the final save state and optional print
## are set up here. The actions that lead here are in five_day_playthrough.gd.
const Closing=preload("res://scripts/campaign/closing_memories.gd")

func run()->void:
	var english:="--english" in OS.get_cmdline_user_args()
	var quick:="--quick" in OS.get_cmdline_user_args()
	root.unfocusable=true
	root.size=Vector2i(960,540) if english else Vector2i(1600,900)
	root.content_scale_size=Vector2i(1600,900)
	DirAccess.make_dir_recursive_absolute(evidence)
	host=Host.new()
	host.allow_display_changes=false
	root.add_child(host)
	host.size=Vector2(1600,900)
	host.core.save_path="user://qa/credits/legacy.json"
	host.preferences.path="user://qa/credits/prefs.json"
	host.preferences.values.language="en" if english else "zh"
	var j=host.campaign.journey
	j.path="user://qa/credits/campaign.json"
	if not verify(j.new_journey(),"isolated save"):quit(1);return
	j.state.intro_seen=true
	host._post_office_room(1)
	await settle(.7)
	j.state.day=5
	j.state.finished=true
	j.state.events.somewhere={"choices":{"0":{"recipient":"未来的自己","text":"PRIVATE_BODY_483"}}}
	j.state.closing_photos=["../DearSomewhere_old.png","DearSomewhere_deleted.png"]
	if english:
		var folder:String=host._photo_directory()
		DirAccess.make_dir_recursive_absolute(folder)
		var file:="DearSomewhere_qa.png"
		await RenderingServer.frame_post_draw
		var pixels:=root.get_texture().get_image()
		verify(pixels.save_png(folder.path_join(file))==OK,"one local photograph")
		j.state.closing_photos.append_array([file,file])
	var total:=0
	for token:String in j.DELIVERY_MILESTONES:
		var id:=token.get_slice(":",0)
		var step:=token.get_slice(":",1)
		j.state.events[id].step=int(step)+1
		if not english and id=="radio":continue
		j.state.events[id].choices[step]={"accepted":true}
		total+=1
	var before:Dictionary=j.state.duplicate(true)
	if quick:Engine.time_scale=3.0
	host._close_last_shift()
	var until:=Time.get_ticks_msec()+300000
	var last_view_scale:=0.0
	var sea_moves:=false
	while not host.stage.has_meta("closing_frames") and Time.get_ticks_msec()<until:
		await process_frame
		var reel=node("EndingReel")
		if is_instance_valid(reel) and reel.phase=="title" and reel.clock<1.0:
			var scale_x:float=reel.current.get_child(0).scale.x
			if last_view_scale>0.0 and scale_x<last_view_scale:sea_moves=true
			last_view_scale=scale_x
	verify(sea_moves,"last pan continues under the salutation")
	if not verify(node("ClosingCredits")!=null,"reaches promenade"):quit(1);return
	if "--skip-reveal" in OS.get_cmdline_user_args():
		var film:=node("EndingReel")
		await key(KEY_ESCAPE)
		verify(film.paused and film.cover.visible and film.cover.modulate.a>.05,"pause on the moving paper")
		await key(KEY_S)
		var veil:=node("ClosingBlack")
		verify(veil.get_index()>film.get_index() and veil.modulate.a>0.0,"skip darkens the paper as well as the coast")
		await shot("skip-under-paper")
		await wait_ready()
		verify(host.stage.has_meta("closing_finished") and node("LastWalk")==null,"skip releases the coast")
		await settle(.7)
		await wait_ready()
		verify(host.view=="title" and node("NewShift")!=null and j.state==before,"one clean return, saved letter untouched")
		print("SKIP_REVEAL checks=%d failures=%d"%[checks,errors.size()])
		if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		else:quit(1)
		return
	var road:=node("Coast")
	var actor:=node("AnneOnThePromenade")
	var roll:=node("ClosingCredits")
	var night:=node("Night")
	if not verify(road!=null and actor!=null and night!=null,"registered sunset, night and Anne"):quit(1);return
	verify(node("Sunset").size==night.size and night.size.x>7000,"both paintings share the same horizon")
	verify(roll.get_node("Dedication").text==("For my future self" if english else "写给未来的自己"),"recipient in the current language")
	verify(roll.has_node("Memory0")==english and not roll.has_node("Memory1"),"only a valid unique print, no stale placeholders")
	verify(roll.find_children("Signer*","Label",false,false).size()==total,"only committed signatures")
	verify(roll.get_node("Signer0").text==("Star South" if english else "南星"),"paw signature name localized")
	for text in roll.find_children("*","Label",true,false):
		verify(not "PRIVATE_BODY" in text.text and text.get_line_count()==1 and text.get_combined_minimum_size().x<=520.0,"private body stays private, unbroken credit "+text.name)
	var initial:=road.position
	var original_y:=roll.position.y
	var walking_under_paper:=false
	var reveal:=create_timer(.94)
	while reveal.time_left>0.0:
		await process_frame
		var paper:Control=node("EndingReel").cover
		if paper.modulate.a>.08 and paper.modulate.a<.92 and actor.walking and road.position.x<initial.x-5:
			if not walking_under_paper:await shot("00-walk-through-paper")
			walking_under_paper=true
	verify(walking_under_paper,"Anne and the camera move during the paper dissolve")
	var movie:=node("EndingReel")
	await key(KEY_ESCAPE)
	var stopped:=actor.foot as Vector2
	var stop_y:=roll.position.y
	await key(KEY_DOWN)
	verify(root.gui_get_focus_owner()==node("ReadingPace"),"keyboard focus stays inside the pause menu")
	await key(KEY_ENTER)
	await shot("00-pause")
	verify(node("SkipFilm").get_global_rect().end.y+24<(actor.get_global_transform()*actor.foot).y-actor.actor_height,"pause menu leaves Anne visible")
	verify(movie.paused and movie.slow and actor.foot==stopped and roll.position.y==stop_y,"menu holds both the roll and the walk")
	await key(KEY_ESCAPE)
	var x:float=actor.foot.x
	var y:=roll.position.y
	var elapsed:=0.0
	while elapsed<.72:
		await process_frame
		elapsed+=minf(host.stage.get_process_delta_time(),.1)
	var expected:float=elapsed*.75
	verify(absf((actor.foot.x-x)/actor.max_speed-expected)<.03,"walking pace follows slow reading")
	verify(absf((y-roll.position.y)*20.0/(float(roll.get_meta("roll_extent"))+836.0)-expected)<.03,"credit roll follows slow reading")
	await key(KEY_ESCAPE)
	await click("ReadingPace")
	await key(KEY_ESCAPE)
	verify(not movie.paused and not movie.slow,"normal speed restored without restarting walk")
	await settle(3.34)
	verify(road.position.x<initial.x-200 and actor.walking and not actor.manual_enabled,"camera follows authored steps")
	verify(roll.position.y<original_y-200 and night.modulate.a<.08,"opening credits rise over dusk")
	verify(host.stage.get_meta("closing_score",false) and host.sound.emotional_music.playing,"end music active")
	await shot("01-sunset")
	await settle(5.4)
	verify(night.modulate.a>.08 and night.modulate.a<.65,"twilight between paintings")
	verify((actor.get_global_transform()*actor.foot).x>810.0,"walk clear of the titles")
	await shot("02-twilight")
	# Watch the actual moving roll, including photographs and pairs of names.
	var clear_edges:=true
	var fades_in:=false
	var fades_out:=false
	var legible:=false
	var watch:=create_timer(4.1)
	while watch.time_left>0:
		await process_frame
		for item:Control in roll.get_children():
			var rect:=item.get_global_rect()
			if rect.position.y<Closing.MATTE or rect.end.y>900-Closing.MATTE:
				if item.modulate.a>.001:clear_edges=false
			elif item.modulate.a>.99:
				legible=true
			elif item.modulate.a>.1 and item.modulate.a<.9:
				if rect.get_center().y>450:fades_in=true
				else:fades_out=true
	verify(clear_edges and legible,"unbroken text and photographs inside the widescreen frame")
	verify(fades_in and fades_out,"whole credits fade at both edges")
	await shot("03-signatures")
	await settle(1.7)
	await shot("03-dedication")
	var held:=0.0
	var studio:=node("StudioCredit")
	var fade:=node("ClosingBlack")
	var limit:=Time.get_ticks_msec()+18000
	while is_instance_valid(studio) and Time.get_ticks_msec()<limit and held<1.75:
		await process_frame
		if not is_instance_valid(studio) or fade.modulate.a>.001:break
		if studio.modulate.a>.99 and roll.modulate.a<.01:
			held+=minf(host.stage.get_process_delta_time(),.1)
		else:held=0.0
	if not verify(node("ClosingTitle")==null and held>=1.75,"studio appears alone for at least 1.75 s before fade"):
		quit(1)
		return
	verify(night.modulate.a>.99 and not actor.walking and is_instance_valid(actor),"Anne stops at the lookout")
	verify(actor.foot.x>=road.size.x*.609-2,"reaches the intended bench")
	await shot("04-title")
	await wait_ready()
	verify(host.view=="ending_still" and host.stage.get_child_count()==1 and node("ClosingBlack")!=null,"fade completes before any menu")
	verify(j.state==before and not host.stage.get_meta("closing_score"),"no save changes and score released")
	if not english:await key(KEY_ESCAPE)
	# Simulated frames can outpace the background decoder by a large margin.
	# Check the authored hold separately from the wall time to fetch the cover.
	var tail:=create_timer(.68)
	while not host.busy and host.view=="ending_still" and tail.time_left>0.0:await process_frame
	verify(host.busy,"cover handoff starts within one beat after the final fade")
	var return_limit:=Time.get_ticks_msec()+8000
	var reveal_time:=0.0
	var returned:=false
	while Time.get_ticks_msec()<return_limit:
		await process_frame
		var passage=node("SceneTransition")
		if host.view=="title":reveal_time+=host.get_process_delta_time()
		if is_instance_valid(passage) and host.view=="title" and passage.coverage<.98 and passage.coverage>.03:
			if not returned and passage.coverage<.6:await shot("05-return")
			if passage.coverage<.6:returned=passage.blackout and not passage.loading_enabled and host.busy
		if host.view=="title" and not host.busy:break
	verify(returned and not host.busy and reveal_time<1.35,"direct black dissolve to title, no extra paper turn or long hold")
	await wait_ready()
	verify(host.view=="title" and node("NewShift")!=null,"automatic and manual return restore focus")
	host._close_last_shift()
	await settle(2.3)
	if verify(node("EndingReel")!=null and node("LetterText")==null,"can return on replay without displaying text"):
		await key(KEY_ESCAPE)
		await click("SkipFilm")
		await wait_ready()
		verify(node("LastWalk")==null and node("ClosingBlack")!=null and not host.busy,"skip fades without pressing through")
		await key(KEY_ESCAPE)
		await wait_ready()
		verify(host.view=="title" and node("NewShift")!=null,"skip restores the title")
	Engine.time_scale=1.0
	print("CLOSING_WALK checks=%d failures=%d"%[checks,errors.size()])
	if errors.is_empty():root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	else:quit(1)
