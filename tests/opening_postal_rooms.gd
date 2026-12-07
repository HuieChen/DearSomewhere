extends "res://tests/five_day_playthrough.gd"
## Exercise the normal Start button and sample the film on rendered frames.
## Use isolated user data. Pass --qa-language=en and --qa-out=<directory> as needed.

func run()->void:
	var english:="--qa-language=en" in OS.get_cmdline_user_args()
	root.unfocusable=true
	root.size=Vector2i(1280,720)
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
	var observed:Dictionary={}
	var misplaced:=false
	var deadline:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<deadline:
		await RenderingServer.frame_post_draw
		var film=host.get_node_or_null("OpeningCinematic")
		if not is_instance_valid(film):break
		var pages:Array=film.EN_LINES[-1] if english else film.ZH_LINES[-1]
		var page:=pages.find(film._copy.text)
		var seconds:float=film._video.stream_position
		var ink:float=film._copy.modulate.a
		var label:=""
		if page>=0 and page<2 and ink>.01:
			misplaced=misplaced or not film._video.paused or seconds>=14.0 or film._desk_hold.visible
			if ink>.95:label="right-room-%d"%(page+1)
		elif page==2 and ink>.01 and not film._closing_title:
			misplaced=misplaced or (seconds<film.COUNTER_REVEALED and not film._desk_hold.visible)
			label="left-counter-held" if film._desk_hold.visible else "left-counter-first-ink"
		elif film._copy.text.is_empty() and seconds>=14.17 and seconds<14.50:label="original-wipe"
		if film._closing_title and film._end_title.modulate.a>.98:label="blue-title"
		if not label.is_empty() and not observed.has(label):
			observed[label]={"source_seconds":seconds,"page":page,"ink_opacity":ink}
			var error:=root.get_texture().get_image().save_png(evidence+label+".png")
			verify(error==OK,"record "+label)
	verify(not misplaced,"the first two pages stay on the right and the final page stays at the counter")
	for label:String in ["right-room-1","right-room-2","original-wipe","left-counter-first-ink","left-counter-held","blue-title"]:
		verify(observed.has(label),"saw "+label)
	verify(is_instance_valid(node("OpeningMossnerBubble")),"natural finish reaches Mossner's invitation")
	if is_instance_valid(node("OpeningMossnerBubble")):
		await click("OpeningMossnerBubble")
		verify(is_instance_valid(node("CampaignConversation")),"clicking starts dialogue")
	var receipt={"language":"en" if english else "zh","checks":checks,"failures":errors,"frames":observed}
	FileAccess.open(evidence+"postal-rooms.json",FileAccess.WRITE).store_string(JSON.stringify(receipt,"  "))
	print("OPENING_POSTAL_ROOMS checks=%d failures=%d"%[checks,errors.size()])
	quit(1 if errors.size() else 0)

