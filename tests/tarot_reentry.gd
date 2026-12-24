extends "res://tests/tarot_table_input.gd"

# Repeat real table lifecycles with an isolated hand and a reproducible pack.
# Selection, flip and gathering go through production paths, not a save editor.
var table
var hand:Dictionary={}
var sounds:=[]
var marks:=[]
var rng:=RandomNumberGenerator.new()

func watch()->void:
	await create_timer(110.0,true,false,true).timeout
	if not finished:
		push_error("tarot re-entry timed out")
		quit(9)

func watchdog()->void:
	watch()

func sit(lang:String)->void:
	var t=load("res://scripts/tarot/reading_table.gd").new()
	t.locale=lang
	t.session=hand
	t.cue.connect(func(sound:String):
		sounds.append(sound)
		if sound=="tarot_settle" and t.turning_rest:
			var counter:Label=t.layer.get_node("TurnCount")
			check(counter.text=="%d / %d"%[sounds.count("tarot_settle"),t._count()],"counter follows each visible print")
			var rest:=t.layer.get_node_or_null("TurnRest") as Button
			check(not rest or rest.disabled,"no second deal during automatic turn")
	)
	t.closed.connect(t.queue_free)
	root.add_child(t)
	t.size=Vector2(1600,900)
	table=t
	await process_frame

func wait_ready()->void:
	while table.busy:await process_frame

func revisit(lang:String)->void:
	var before:=hand.duplicate(true)
	var old=weakref(table)
	table.request_close()
	await process_frame
	await process_frame
	check(not is_instance_valid(old.get_ref()),"retire old table")
	await sit(lang)
	check(hand==before and not table.busy and table.held==-1,"re-entry holds order and orientation")

func frame_sample()->void:
	if not marks.is_empty():
		marks.append(Time.get_ticks_usec())

func run()->void:
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(960,540)
	rng.seed=24122026
	await sit(locale)
	process_frame.connect(frame_sample)
	marks.append(Time.get_ticks_usec())
	var speed:=Engine.time_scale
	var keys:=["general_today","study_exam","deep_paths","deep_career","general_year","general_week","love_future","general_seven_days","general_half_year"]
	var wide_questions:=[]
	for key in table.reading_engine.catalog.questions:
		if table.reading_engine.spread(key).slots.size()>3:wide_questions.append(key)
	check(wide_questions.size()==20,"twenty large layouts")
	for round_id in 50:
		if round_id==9:await revisit("zh")
		if round_id==29:await revisit("en")
		var q:String=wide_questions[(round_id-9)%wide_questions.size()] if round_id>=9 else keys[round_id]
		Engine.time_scale=9.0
		table._choose(q)
		table._begin_draw()
		if round_id==0:await revisit("en")
		await wait_ready()
		var n:int=table._count()
		if round_id==3:
			var pack:Array=table.reading_engine.cards.keys()
			for i in range(pack.size()-1,0,-1):
				var j:=rng.randi_range(0,i)
				var tmp=pack[j]
				pack[j]=pack[i]
				pack[i]=tmp
			hand.deck=pack
			for id in pack:hand.orient[id]="upright" if rng.randi_range(0,1)==0 else "reversed"
			hand.orient[pack[1]]="reversed"
		for i in n:
			table._pick(i)
			table._pick(i+1)
			check(hand.order.size()==i+1,"only one reservation")
			await wait_ready()
		check(hand.phase=="turning" and table.laid.size()==n and table.fan.is_empty(),"turning after final draw")
		if round_id==3:
			Engine.time_scale=1.0
			# Allow the frame which began at 9x to finish before timing a single flip.
			await process_frame
			table._turn(1)
			await process_frame
			check(table.busy and hand.revealed.is_empty(),"pre-flip exit is inside the 130ms lift")
			await revisit("zh")
			check(hand.revealed.is_empty(),"mid-turn cancellation before ink")
			Engine.time_scale=9.0
		if round_id==4:
			paused=true
			var before:=hand.duplicate(true)
			await process_frame
			await process_frame
			paused=false
			check(hand==before,"pause never changes a print")
		sounds.clear()
		table._reveal_rest()
		table._reveal_rest()
		await wait_ready()
		check(hand.phase=="result" and sounds.count("tarot_settle")==n and sounds.count("tarot_slide")==n,"flip once per print")
		check(table.pages.size()==n,"no skipped papers")
		if round_id>=9:
			await process_frame
			var heading:=table.layer.get_node("CrossPosition") as Label
			var subject:=table.layer.get_node("CrossContext") as Label
			var weight:=subject.get_theme_constant("outline_size")
			var points:=subject.get_theme_font_size("font_size")
			var case_name:=str(table.locale)+" "+q
			check(points==heading.get_theme_font_size("font_size") and points>=32,"same large type "+case_name+" "+str(points))
			check(weight>0 and weight==heading.get_theme_constant("outline_size"),"matched stroke "+case_name)
			check(subject.get_line_count()<=subject.get_visible_line_count() and subject.get_rect().end.y<366,"complete subject "+case_name)
			if q in ["deep_difficulty","friendship_impression"]:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(out+"/"+case_name.replace(" ","-")+".png")
		if round_id==3:
			table._reread_card(1)
			var local_order:Array=hand.order.duplicate()
			var rule:String=table.reading.cards[1].rule
			for size in [Vector2i(960,540),Vector2i(1280,800),Vector2i(1680,720)]:
				root.size=size
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(out+"/reversed-"+str(size.x)+".png")
				check(hand.order==local_order and table.laid[1].reversed and is_equal_approx(table.laid[1].rotation,PI*.5),"sideways reversed card survives resize")
				check(table.layer.get_node("SelectedCard").rotation==0 and table.layer.get_node("SelectedCard").reversed,"portrait preview of reversed crossing")
			await revisit("en")
			check(rule==table.reading.cards[1].rule and table.reading_engine.lang==1,"same interpretation in English")
			root.size=Vector2i(960,540)
			await process_frame
		table._gather()
		await wait_ready()
		check(hand.phase=="ready" and hand.order.is_empty() and table.pages.is_empty() and table.reading.is_empty() and not table.busy,"hand cleared")
		if round_id%10==0:await revisit(table.locale)
	Engine.time_scale=speed
	process_frame.disconnect(frame_sample)
	var delta_ms:=[]
	for i in range(1,marks.size()):delta_ms.append((marks[i]-marks[i-1])/1000.0)
	delta_ms.sort()
	print("TAROT_REENTRY rounds=50 checks=",checks," failures=",failures.size()," stress frames=",delta_ms.size()," p50=",delta_ms[delta_ms.size()/2]," p95=",delta_ms[floori(delta_ms.size()*.95)])
	table.request_close()
	await process_frame
	await process_frame
	finished=true
	quit(int(not failures.is_empty()))
