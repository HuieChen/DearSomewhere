extends "res://tests/five_day_playthrough.gd"

func arrive()->void:
	var until:=Time.get_ticks_msec()+20000
	while host.view=="title" and Time.get_ticks_msec()<until:await process_frame
	await wait_ready()

func wait_for_board()->bool:
	var until:=Time.get_ticks_msec()+5000
	while node("ChapterDay1")==null and Time.get_ticks_msec()<until:
		await process_frame
	return verify(node("ChapterDay1")!=null,"chapter envelopes appear after the cover animation")

func run()->void:
	var english:="--english" in OS.get_cmdline_user_args()
	root.size=Vector2i(1024,768) if english else Vector2i(1280,720)
	root.content_scale_size=Vector2i(1600,900)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	DirAccess.make_dir_recursive_absolute(evidence)
	host=Host.new()
	host.allow_display_changes=false
	root.add_child(host)
	host.size=Vector2(1600,900)
	var folder:="user://qa/envelopes-%d/"%Time.get_ticks_usec()
	host.core.save_path=folder+"world.json"
	var journey=host.campaign.journey
	journey.path=folder+"journey.json"
	host.preferences.path=folder+"preferences.json"
	host.preferences.values.language="en" if english else "zh"
	host._title()
	await settle(.85)
	await click("ContinueShift")
	await settle(.35)
	if verify(node("ChapterDay1")!=null,"cover opens the supplied board"):
		for day in range(1,6):
			verify(node("ChapterDay%d"%day).disabled==(day!=1),"fresh chapter availability %d"%day)
			var ink := node("ChapterFlapInk%d"%day) as Label
			verify(ink==null if english else ink!=null and ink.text=="章节" and ink.is_visible_in_tree(),
				"chapter flap uses the selected locale %d"%day)
		var status:=node("ChapterStatus") as Label
		verify(status!=null and ("Start the morning" if english else "从早晨开始") in status.text,"fresh first morning is not labelled as a save")
		await shot("chapters-first")
		# The top edge of envelope two overlaps the bottom corner of one.
		await click_at(Vector2(456,558)*Vector2(1600,900)/Vector2(1920,1080))
		if not verify(node("ChapterDay1")!=null and not journey.has_save(),"the foreground locked envelope shields the letter behind it"):
			quit(1)
			return
		verify(("Not reached" if english else "还没到") in status.text and status.get_line_count()==1,"the locked day explains itself on one line")
		await shot("chapters-locked")
		await key(KEY_ESCAPE)
		verify(host.view=="title" and node("ChapterDay1")==null and not journey.has_save(),"cancel preserves empty slot")
		verify(root.gui_get_focus_owner()==node("ContinueShift"),"Esc restores keyboard focus to Chapter")
		await key(KEY_ENTER)
		await wait_for_board()
		await click("ChapterDay1")
		await arrive()
		verify(host.view=="post_office_room" and journey.has_save() and int(journey.state.day)==1,"envelope one enters day one")
		# Create each following morning through the production overnight transition.
		# Only the already-completed errands and loft observations are fixture data.
		for day in range(1,5):
			journey.state.flags["chapter_stamp"]=day
			for item:Dictionary in journey.catalog.events:
				if int(item.day)==day:
					journey.state.events[item.id].done=true
					journey.state.events[item.id].step=item.steps.size()
			journey.state.attic[str(day)]=range(journey.catalog.nights[day-1].objects.size())
			verify(journey.sleep(),"overnight records day %d"%(day+1))
		journey.state.flags["chapter_test"]="fifth-day progress"
		journey.state.location="bus_stop"
		journey.state.view="world"
		verify(journey.save(),"save day five in town")
		host._title()
		for day:int in [2,3,4,1,5]:
			await settle(.65)
			await click("ContinueShift")
			await settle(.35)
			if not verify(node("ChapterDay%d"%day)!=null,"chapter menu reopens on day %d; scene=%s busy=%s modal=%s disk=%s"%[day,host.view,host.busy,host.modal,journey.last_error]):
				await shot("unexpected-cover")
				break
			var current:=int(journey.state.day)
			verify(("Continue" if english else "继续上次进度") in node("ChapterDay%d"%current).accessibility_name,"current progress is distinct from an older day")
			verify(("Load save" if english else "读取存档") in node("ChapterDay%d"%day).accessibility_name,"saved day %d has a load action"%day)
			if day==4:await shot("chapters-unlocked")
			if english:
				node("ChapterDay%d"%day).grab_focus()
				await key(KEY_ENTER)
			else:await click("ChapterDay%d"%day)
			await arrive()
			verify(int(journey.state.day)==day and host.view!="title","opens saved day %d"%day)
			if day<5:verify(int(journey.state.flags.get("chapter_stamp",0))==day,"restores the last progress of day %d"%day)
			if day==1:
				verify(not journey.state.flags.has("chapter_test"),"day one keeps its own progress")
				await shot("day-one")
			if day==5:
				verify(host.view=="world" and journey.state.location=="bus_stop" and journey.state.flags.get("chapter_test")=="fifth-day progress","recover the fifth day's street and progress after replay")
			host._title()
		await settle(.65)
		await click("ContinueShift")
		await click("CloseChapters")
		verify(node("ChapterDay1")==null and host.view=="title","close returns to cover")
		verify(root.gui_get_focus_owner()==node("ContinueShift"),"close button restores keyboard focus to Chapter")
		journey.state.erase("chapter_saves")
		journey.save()
		await click("ContinueShift")
		if await wait_for_board():
			verify(("Start the morning" if english else "从早晨开始") in node("ChapterDay1").accessibility_name,"legacy day one describes its actual starting point")
			verify(not node("ChapterDay1").disabled and node("ChapterDay2").disabled and not node("ChapterDay5").disabled,"old day-five save exposes its actual day and first morning")
			await click("ChapterDay1")
			await arrive()
			verify(journey.chapter_available(5) and int(journey.state.day)==1,"old journey survives opening day one")
	print("CHAPTER_ENVELOPES checks=",checks," failures=",errors.size())
	host.sound.shutdown()
	var until:=Time.get_ticks_msec()+1500
	while host.sound.has_pending_playbacks() and Time.get_ticks_msec()<until:await process_frame
	verify(not host.sound.has_pending_playbacks(),"retire chapter audio before teardown")
	host.queue_free()
	await process_frame
	quit(0 if errors.is_empty() else 1)
