extends "res://tests/tarot_table_input.gd"

var table

func watchdog()->void:
	await create_timer(113.0,true,false,true).timeout
	if not finished:
		push_error("Spread tour timed out")
		quit(8)

var dimensions:=Vector2i(1280,720)
var shots:=0
var pages_seen:={}
var full_questions:={}

func capture(label:String)->void:
	await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	image.save_png(out+"/"+label+".png")
	shots+=1

func until_idle()->void:
	await process_frame
	while table.busy:await process_frame

func button(key:String)->void:
	var item:=node(key)
	if not is_instance_valid(item):
		check(false,"missing "+key+" "+str(table.session.get("menu")))
		return
	await click(item)

func select(qid:String)->void:
	var engine=table.reading_engine
	var q:Dictionary=engine.question(qid)
	await button("Questions")
	await button("Group_"+q.group)
	if node("Ask_"+qid)==null:
		while node("EarlierQuestions")!=null:await button("EarlierQuestions")
		while node("Ask_"+qid)==null and node("MoreQuestions")!=null:await button("MoreQuestions")
	await button("Ask_"+qid)
	check(table._qid()==qid and table._count()==engine.spread(qid).slots.size(),"menu route "+qid)
	full_questions[qid]=true

func geometry(reading:bool)->void:
	var occupied:=[]
	for i in table._count():
		var r:Rect2=table._slot(i,reading)
		if table._is_cross() and i==1:
			var dims:=Vector2(r.size.y,r.size.x)
			r=Rect2(r.get_center()-dims*.5,dims)
		check(Rect2(0,0,1600,900).encloses(r),"print in view "+str(i))
		for j in occupied.size():
			var expected:bool=table._is_cross() and i==1 and j==0
			check(occupied[j].intersects(r)==expected,"only the crossing card covers a neighbour")
		occupied.append(r)
		if reading:
			check(not node("SpokenPaper").get_rect().intersects(r),"separate reading paper")
		else:
			# Bounds of the full arc include the tilted outer prints.
			if table.session.phase=="drawing":check(not r.intersects(Rect2(387,665,826,180)),"clear of fan")
			else:check(r.end.y<795 and not r.intersects(node("TurnRest").get_rect()),"inside lower hem and clear of flip action")
			check(r.position.y>=80,"inside the cloth")
	for n:Node in table.layer.get_children():
		if n is Label and n.name.begins_with("Slot"):
			var width:float=n.get_theme_font("font").get_string_size(n.text,HORIZONTAL_ALIGNMENT_LEFT,-1,n.get_theme_font_size("font_size")).x
			check(width<=n.size.x,"whole position "+n.text)
			var box:=Rect2(n.get_rect().get_center()-Vector2(width*.5,11),Vector2(width,22))
			for rect in occupied:check(not box.intersects(rect),"legible label "+n.text)

func _open()->void:
	host._open_tarot_table()
	await process_frame
	table=host.modal
	check(is_instance_valid(table) and table.name=="TarotTable","live table")

func partial_return()->void:
	var old:Dictionary=table.session.duplicate(true)
	await key(KEY_ESCAPE)
	await create_timer(.21).timeout
	check(not is_instance_valid(host.modal),"release modal")
	await _open()
	for k in ["order","used","orient","deck","revealed","qid"]:
		check(old[k]==table.session[k],"restore "+k)

func play(id:String)->void:
	await select(id)
	var spec:String=table._question().spread
	var count:int=table._count()
	if spec=="C":await capture("cross-ready")
	await button("Shuffle")
	await until_idle()
	geometry(false)
	if spec=="C":
		await capture("cross-fan")
		var card:=node("Fan77")
		var start:=card.get_transform()*(card.size*Vector2(.06,.5))
		await _drag_release(card,table._slot(8).get_center()-start)
		check(table.session.order.is_empty(),"off-target card returns to its gap")
		await _drag_release(card,Vector2(400,-940))
		check(table.session.order.is_empty(),"out-of-window drop rejected")
	for i in count:
		await pick_exposed_card()
		check(table.session.order.size()==i+1,"draw "+id+str(i))
		if spec=="C" and i==3:await partial_return()
		if spec in ["C","Y"] and i==count-2:await capture(spec+"-drawing")
	if table._large():
		var ready:Rect2=table._slot(0)
		geometry(false)
		check(ready.size.y>=154,"larger print with the fan gone")
		if spec=="Y":check(ready.size.y>=200 and table._slot(11).end.y>770,"twelve full months use the available height")
		await capture(spec+"-laid")
	var known:Array=table.session.order.duplicate()
	if spec=="C":
		await button("Laid1")
		await until_idle()
		await button("Laid1")
		check(table.session.revealed==[1],"no click-through")
		await partial_return()
	if count>1:
		await button("TurnRest")
		await until_idle()
	else:
		await button("Laid0")
		await until_idle()
	check(table.session.phase=="result" and table.session.revealed.size()==count and table.session.order==known,"all prints once")
	geometry(true)
	check(count==1 or table.session.overview,"start with a group reading")
	if table._large():
		var heading:=node("CrossPosition") as Label
		var subject:=node("CrossContext") as Label
		for l in [heading,subject]:
			check(l.get_theme_font_size("font_size")==36 and l.get_theme_constant("outline_size")>0,"weighted spread and question title")
			check(l.get_line_count()<=l.get_visible_line_count(),"full question "+l.text)
	await capture("read-"+spec)
	if count>1:
		if node("ContinueReading"):await button("ContinueReading")
		await button("ReadingMode")
	if spec=="C":
		await button("Face1")
		check(node("SelectedCard").rotation==0 and node("SelectedCard").reversed==node("Face1").reversed,"upright preview of the horizontal print")
		await capture("cross-read")
		await click(node("Face0"),Vector2(.5,.88))
		check(table.session.page==0,"independent base")
		await key(KEY_RIGHT)
		check(table.session.page==1,"keyboard review")
	if spec=="Y":
		await button("Face10")
		await capture("year-read")
		await partial_return()
		check(table.session.page==10,"month retained")
	for i in count:
		await click(node("Face"+str(i)),Vector2(.5,.88) if table._is_cross() and i==0 else Vector2(.5,.5))
		check(table.session.page==i and not table.session.overview,"access "+id+str(i))
		var text:=node("ReadingText") as RichTextLabel
		check(not text.get_parsed_text().is_empty() and (text.scroll_active or text.get_content_height()<=text.size.y),"accessible ink")
		if table._large():
			var focus_text:=node("CrossContext") as Label
			check(focus_text.get_visible_line_count()>=focus_text.get_line_count(),"whole picture detail "+id+str(i))
			check(node("SelectedCard").face_index==int(known[i]),"enlarged print")
	await button("Gather")
	await until_idle()
	check(table.session.order.is_empty() and table.session.phase=="ready" and table._count()==3,"gather and return to daily")
	pages_seen[spec]=1

func _drag_release(card:Control,delta:Vector2)->void:
	var start:=root.get_final_transform()*(card.get_global_transform_with_canvas()*(card.size*Vector2(.06,.5)))
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		event.position=start if down else start+root.get_final_transform().basis_xform(delta)
		event.global_position=event.position
		Input.parse_input_event(event)
		await process_frame
	await until_idle()


func run()->void:
	change_scene_to_file("res://scenes/final_slice.tscn")
	await scene_changed
	host=current_scene
	host.allow_display_changes=false
	host.preferences.values.language=locale
	root.mode=Window.MODE_WINDOWED
	var width:=int(OS.get_environment("TAROT_QA_WIDTH"))
	dimensions=Vector2i(width,width*9/16)
	root.size=dimensions
	host.core.new_game()
	host.campaign.journey.new_journey()
	var state:Dictionary=host.campaign.journey.state
	state.intro_seen=true
	host.core.state.minute=780
	state.minute=780
	for day in range(1,6):
		state.day=day
		if day in [1,3]:
			check(not host.campaign.shop_open("tarot_shop"),"closed on day "+str(day))
			continue
		check(host.campaign.shop_open("tarot_shop"),"open on day "+str(day))
		host._shop_room("tarot_shop")
		await create_timer(.4).timeout
		await show_table()
		table=host.modal
		if not is_instance_valid(table) or table.name!="TarotTable":
			print("MISSING live invitation, day ",day," ",host.stage.get_meta("keeper_location","")," ",table)
			quit(7)
			return
		check(node("Questions")!=null,"day "+str(day)+" has the question menu")
		if day==2:
			check(node("FortuneTitle").text==("想问点什么？" if locale=="zh" else "What’s on your mind?"),"Anne chooses the question only after sitting down")
			await capture("today")
		if day!=5:
			await key(KEY_ESCAPE)
			await create_timer(.2).timeout
			check(not is_instance_valid(host.modal),"leave on day "+str(day))
	await button("Questions")
	await capture("groups")
	await button("Group_love")
	await capture("love")
	await button("MoreQuestions")
	await button("MenuBack")
	await button("Group_love")
	check(node("EarlierQuestions")!=null,"page retained")
	await button("MenuBack")
	await button("MenuBack")
	var old_speed:=Engine.time_scale
	Engine.time_scale=3.0
	for q in table.reading_engine.catalog.questions:
		await select(q)
		var size:=node("FortuneTitle") as Label
		var width_used:=size.get_theme_font("font").get_string_size(size.text,HORIZONTAL_ALIGNMENT_LEFT,-1,size.get_theme_font_size("font_size")).x
		check(width_used<=size.size.x,"full selected question "+q)
	for q in ["deep_career","general_year","general_today","general_tomorrow","general_week","general_quarter","general_half_year","general_seven_days","general_caution","study_exam","career_project","love_now","love_future","deep_paths"]:
		await play(q)
	Engine.time_scale=old_speed
	check(pages_seen.size()==13 and full_questions.size()==60,"all questions and spreads")
	await button("CloseTable")
	await create_timer(.3).timeout
	check(not is_instance_valid(host.modal),"back in the shop")
	print("TAROT_SPREADS ",locale," checks=",checks," failed=",failures.size()," screenshots=",shots," types=",pages_seen.keys())
	finished=true
	if not failures.is_empty():print("FAILED ",failures.slice(0,6))
	host._close_window_after_save()
