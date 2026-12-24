extends Control

signal closed
signal cue(kind:String)
const UI = preload("res://scripts/ui/paper_ui.gd")
const Card = preload("res://scripts/tarot/printed_card.gd")
const Motion = preload("res://scripts/tarot/deck_motion.gd")
const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const Dialogue = preload("res://scripts/rebuild/scene_dialogue.gd")
const EngineScript = preload("res://scripts/tarot/reading_engine.gd")
const Words = preload("res://scripts/tarot/table_words.gd")
const CARD_RATIO := 65.0 / 111.0
const CREAM:=Color("#fff2d7")
const INK:=UI.INK
var locale := "zh"
var session:Dictionary
var reading_engine
var layer:Control
var fan:Array[Button]=[]
var laid:Array[Button]=[]
var prompt:Label
var busy:=false
var quitting:=false
var pages:Array=[]
var reading:Dictionary={}
var turning_rest:=false
var held := -1
var press_at := Vector2.ZERO
var grip_local := Vector2.ZERO
var origin := Vector2.ZERO
var original_angle := 0.0
var sliding := false
var drop_mark: Control
var ready_to_place := false

func words(zh:String,en:String)->String:
	return zh if locale=="zh" else en

func _ready()->void:
	z_index=60
	get_window().focus_exited.connect(_cancel_hold)
	mouse_filter=Control.MOUSE_FILTER_STOP
	reading_engine=EngineScript.new()
	var backdrop:=TextureRect.new()
	backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
	backdrop.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	backdrop.texture=Bitmap.texture(Card.ART+"cloth.webp")
	UI.place(backdrop,self,Rect2(0,0,1600,900))
	layer=Control.new()
	layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(layer,self,Rect2(0,0,1600,900))
	var exit:=UI.paper_action(self,"×",Rect2(1462,57,74,62),request_close)
	exit.name="CloseTable"
	exit.add_theme_font_size_override("font_size",44)
	exit.accessibility_name=words("离开牌桌","Leave the table")
	if session.is_empty():
		_reset()
	if session.get("phase") == "question": session.phase = "ready"
	session.erase("question")
	if not session.has("scroll"):session.scroll={}
	reading_engine.lang=int(locale=="en")
	if session.phase == "result": session.page = clampi(session.page, 0, _count() - 1)
	_render()

func request_close()->void:
	if quitting:return
	quitting=true
	closed.emit()

func _input(event:InputEvent)->void:
	if quitting or not is_visible_in_tree():return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if held >= 0:
			_return_to_fan()
		else:
			request_close()
		return
	if busy:return
	if session.phase=="result" and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_LEFT,KEY_RIGHT]:
			get_viewport().set_input_as_handled()
			_page(-1 if event.keycode==KEY_LEFT else 1)
			return
		if event.keycode in [KEY_UP,KEY_DOWN,KEY_PAGEUP,KEY_PAGEDOWN]:
			var body:=layer.get_node("ReadingText") as RichTextLabel
			var bar:=body.get_v_scroll_bar()
			bar.value+=body.size.y*.8*(-1 if event.keycode in [KEY_UP,KEY_PAGEUP] else 1)
			get_viewport().set_input_as_handled()
			return
	if session.phase!="drawing":return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		var point:Vector2=layer.get_global_transform_with_canvas().affine_inverse()*event.position
		if event.canceled:
			_cancel_hold()
			return
		if event.pressed and held<0:
			for i in range(fan.size()-1,-1,-1):
				var card := fan[i]
				var local_point:=card.get_transform().affine_inverse()*point
				if card.visible and card._has_point(local_point):
					held=i
					press_at=point
					grip_local=local_point
					origin=card.position
					original_angle=card.rotation
					card.grab_focus()
					get_viewport().set_input_as_handled()
					break
		elif not event.pressed and held>=0:
			get_viewport().set_input_as_handled()
			# A fast release can arrive before the last coalesced motion event.
			_track_pull(point)
			var selected:=held
			var pulled:=sliding
			if pulled and not ready_to_place:
				_return_to_fan()
			else:
				held=-1
				sliding=false
				drop_mark.hide()
				_pick(selected,pulled)
	elif event is InputEventMouseMotion and held>=0 and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
		var point:Vector2=layer.get_global_transform_with_canvas().affine_inverse()*event.position
		_track_pull(point)
		get_viewport().set_input_as_handled()

func _track_pull(point: Vector2) -> void:
	var delta := point - press_at
	var card := fan[held]
	var just_lifted:=not sliding
	if not sliding:
		if delta.length_squared() <= 49.0:return
		sliding = true
		card.z_index = 5
		drop_mark.position = _slot(session.order.size()).position
		drop_mark.pivot_offset=drop_mark.size*.5
		drop_mark.rotation=PI*.5 if _is_cross() and session.order.size()==1 else 0.0
		drop_mark.show()
		cue.emit("tarot_slide")
	var travel := clampf(-delta.y / (card.size.y * .45), 0, 1)
	card.rotation=lerp_angle(original_angle,0.0,travel*.72)
	card.position+=point-card.get_transform()*grip_local
	var was_ready:=ready_to_place
	ready_to_place = travel >= 1.0 and Rect2(0,0,1600,900).has_point(point)
	# A short pull still deals to the next position. Deliberately aiming
	# at another footprint should put the card back in its exact gap.
	var current:int=session.order.size()
	if ready_to_place and not _footprint(current).grow(25).has_point(point):
		for i in _count():
			if i!=current and _footprint(i).has_point(point):
				ready_to_place=false
				break
	drop_mark.modulate.a = lerpf(.30, 1.0, travel)
	if just_lifted or was_ready!=ready_to_place:
		drop_mark.queue_redraw()
		_draw_prompt()

func _cancel_hold() -> void:
	if held >= 0 and not quitting:_return_to_fan()

func _return_to_fan()->void:
	var card:=fan[held]
	var pulled:=sliding
	held=-1
	sliding=false
	ready_to_place=false
	drop_mark.hide()
	_draw_prompt()
	busy=true
	var settle:=create_tween().set_parallel(true)
	settle.tween_property(card,"position",origin,.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	settle.tween_property(card,"rotation",original_angle,.16)
	await settle.finished
	card.z_index=0
	if pulled:cue.emit("tarot_settle")
	busy=false

func _reset()->void:
	session.clear()
	session.merge({"phase":"ready","order":[],"used":[],"deck":[],"orient":{},"page":0,"reversals":true,"revealed":[]})
	pages.clear()
	session.scroll={}
	session.version=EngineScript.VERSION
	reading.clear()
	turning_rest=false

func _message(text:String,rect:Rect2,font_size:int=30,colour:Color=CREAM)->Label:
	var label:=Label.new()
	UI.contain_caption(label)
	label.text=text
	label.add_theme_font_override("font",UI.ACTION_FONT)
	label.add_theme_color_override("font_color",colour)
	label.add_theme_font_size_override("font_size",font_size)
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(label,layer,rect)
	return label

func _render()->void:
	$CloseTable.visible=session.phase!="result"
	for child in layer.get_children():
		layer.remove_child(child)
		child.queue_free()
	fan.clear()
	laid.clear()
	match session.phase:
		"ready":_daily_fortune()
		"drawing":_draw_layout()
		"turning":_turn_layout()
		"result":_result()

func _card(id:String,rect:Rect2,action:Callable,object_name:String,label:String)->Button:
	var card:=Card.new()
	card.name=object_name
	if id!="":
		card.face_index=int(id)
		card.caption=_name_for(id)
		card.reversed=session.orient.get(id,"upright")=="reversed"
	card.accessibility_name=label
	UI.place(card,layer,rect)
	if action.is_valid():
		card.pressed.connect(action)
	else:
		card.interactive=false
		card.focus_mode=Control.FOCUS_NONE
		card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return card

func _name_for(id:String)->String:
	return reading_engine.cards[id].name_cn if locale=="zh" else reading_engine.source[id].name

func _is_cross() -> bool:
	return session.get("cross",false)

func _qid() -> String:
	return session.get("qid","deep_life" if _is_cross() else EngineScript.DAILY)

func _question() -> Dictionary:
	return reading_engine.question(_qid())

func _spec() -> Dictionary:
	return reading_engine.spread(_qid())

func _count() -> int:
	return _spec().slots.size()

func _change_spread() -> void:
	if busy or session.phase!="ready": return
	_choose(EngineScript.DAILY if _qid()!=EngineScript.DAILY else "deep_life")
	layer.get_node("ChangeSpread").grab_focus()

func _browse(view:String) -> void:
	if busy or session.phase!="ready":return
	session.menu=view
	_render()

func _category(group:String) -> void:
	if group!=session.get("group","general"):
		session.list_page=0
	session.group=group
	_browse("questions")

func _choose(id:String) -> void:
	session.qid=id
	session.cross=reading_engine.question(id).spread=="C"
	_browse("")

func _change_list(delta:int) -> void:
	session.list_page=session.get("list_page",0)+delta
	_render()

func _caption(pair:Array) -> String:
	return pair[int(locale=="en")]

func _category_paper() -> void:
	var groups:Dictionary=reading_engine.catalog.groups
	var current:String=session.get("group",_question().group)
	var list_mode:bool=session.menu=="questions"
	var head:=_caption(groups[current]) if list_mode else words("选个话题","Choose a topic")
	UI.paper_leaf(layer,Rect2(308,91,984,718)).name="QuestionPaper"
	var title:=UI.paper_heading(layer,head,Rect2(560,134,480,66),32)
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var back:=_browse.bind("groups" if list_mode else "")
	UI.ink_action(layer,words("◀ 返回","◀ Back"),Rect2(364,136,160,60),back).name="MenuBack"
	var focus:Button
	if not list_mode:
		var i:=0
		for key in groups:
			var item:=UI.ink_action(layer,_caption(groups[key]),Rect2(547,223+i*71,506,62),_category.bind(key))
			item.name="Group_"+key
			item.add_theme_font_size_override("font_size",27)
			if key==current:focus=item
			i+=1
	else:
		var filtered:=[]
		for key in reading_engine.catalog.questions:
			if reading_engine.catalog.questions[key].group==current:filtered.append(key)
		var count:=ceili(filtered.size()/6.0)
		var page:=clampi(session.get("list_page",0),0,count-1)
		session.list_page=page
		for i in mini(6,filtered.size()-page*6):
			var id:String=filtered[page*6+i]
			var q:Dictionary=reading_engine.question(id)
			var spec:Dictionary=reading_engine.spread(id)
			var description:=_caption(spec.title)+words(" · %d 张"," · %d")%spec.slots.size()
			var rect:=Rect2(387,217+i*74,826,66)
			var item:=UI.ink_action(layer,_caption(q.title),rect,_choose.bind(id))
			item.name="Ask_"+id
			item.alignment=HORIZONTAL_ALIGNMENT_LEFT
			item.accessibility_description=description
			item.add_theme_font_size_override("font_size",24)
			var tag:=_message(description,Rect2(rect.position+Vector2(545,0),Vector2(265,66)),20,UI.ACTION_INK)
			tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
			if focus==null or _qid()==id:focus=item
		if count>1:
			_message("%d / %d"%[page+1,count],Rect2(710,682,180,60),21,INK)
			if page>0:UI.ink_action(layer,words("◀ 上一页","◀ Previous"),Rect2(393,682,234,60),_change_list.bind(-1)).name="EarlierQuestions"
			if page+1<count:UI.ink_action(layer,words("下一页 ▶","Next ▶"),Rect2(973,682,234,60),_change_list.bind(1)).name="MoreQuestions"
	if focus:focus.grab_focus()

func _daily_fortune()->void:
	if session.get("menu","")!="":
		_category_paper()
		return
	UI.paper_leaf(layer,Rect2(356,188,888,524)).name="FortunePaper"
	var q:=_question()
	var welcome:=_qid()==EngineScript.DAILY
	var mode:=words("想问点什么？","What’s on your mind?") if welcome else _caption(q.title)
	var heading:=UI.paper_heading(layer,mode,Rect2(404,248,792,72),32)
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	heading.name="FortuneTitle"
	var invitation:=_caption(_spec().title)+words("  ·  %d 张牌","  ·  %d cards")%_count()
	if _count()==1:invitation=words("洗好牌，挑一张顺眼的。","Shuffle and pick one that catches your eye.")
	if welcome:invitation=words("选一件惦记的事，或是抽三张看看今天。","Pick a question, or draw three cards for today.")
	if q.spread=="B":invitation=words("心里想好甲、乙两条路，再挑五张牌。","Keep both paths in mind, A and B. Pick five cards.")
	prompt=_message(invitation,Rect2(406,337,788,76),25,INK)
	var change:=words("今日三张","Today’s three cards") if _qid()!=EngineScript.DAILY else words("凯尔特十字  ·  十张","Celtic Cross  ·  10 cards")
	UI.ink_action(layer,change,Rect2(479,564,356,66),_change_spread).name="ChangeSpread"
	var ask:=UI.paper_action(layer,words("挑个问题","Pick a question"),Rect2(494,441,292,66),_browse.bind("groups"),true) if welcome else UI.ink_action(layer,words("换个问题","Other questions"),Rect2(848,564,287,66),_browse.bind("groups"))
	ask.name="Questions"
	var reverse:=UI.ink_action(layer,words("也看逆位","Read reversals"),Rect2(860,564,272,66) if welcome else Rect2(489,457,272,62),_toggle_reversals)
	reverse.name="Reversals"
	reverse.toggle_mode=true
	reverse.button_pressed=session.reversals
	reverse.draw.connect(func():
		var center:=Vector2(27,reverse.size.y*.5)
		reverse.draw_arc(center,11,0,TAU,40,UI.ACTION_INK,1.8,true)
		if reverse.button_pressed:UI.draw_check(reverse,center))
	var deal:=UI.paper_action(layer,words("今日三张","Three for today") if welcome else words("洗牌","Shuffle"),Rect2(814,441,292,66) if welcome else Rect2(839,457,272,62),_begin_draw,not welcome)
	deal.name="Shuffle"
	if welcome:ask.grab_focus()
	else:deal.grab_focus()

func _toggle_reversals()->void:
	session.reversals=layer.get_node("Reversals").button_pressed

func _begin_draw()->void:
	if busy or session.phase != "ready": return
	var pack: Dictionary = reading_engine.shuffle_pack(session.reversals)
	if pack.is_empty():
		prompt.text = words("请再洗一次牌。","Please shuffle again.")
		push_warning("System randomness unavailable for the tarot deck.")
		return
	# Decode the sheet off the main thread while the backs are being shuffled.
	# Mipmaps are still made on individual prints to prevent atlas bleeding.
	if Card.sheet==null:Bitmap.prepare_image(Card.ART+"faces.webp",false)
	# Usually warmed by Xia’s greeting. A direct entry can miss that cache.
	if not Dialogue.Authored.cache.has("paper_dialogue.png"+str(false)):
		Bitmap.prepare_image(Dialogue.Authored.DIALOGUE_PAPER_FILE)
	session.merge(pack,true)
	session.phase="drawing"
	busy=true
	_render()
	var poses:Array[Vector2]=[]
	var angles:Array[float]=[]
	for card in fan:
		poses.append(card.position)
		angles.append(card.rotation)
		card.hide()
	var piles:Array=[]
	var deck_at:=Vector2(738,572)
	for i in 3:
		var pile:=_card("",Rect2(deck_at+Vector2(3,3)*i,Vector2(188*CARD_RATIO,188)),Callable(),"Packet"+str(i),"")
		pile.set("stack",true)
		piles.append(pile)
	Motion.shuffle(self,piles,deck_at,cue.emit).tween_callback(_spread.bind(piles,poses,angles))

func _spread(piles:Array,poses:Array[Vector2],angles:Array[float])->void:
	if quitting:return
	var top:Button=piles.back()
	var stack_center:=top.position+top.size*.5
	var stack_scale:=top.size.y/fan[0].size.y
	for pile in piles:
		pile.hide()
		pile.queue_free()
	var start:=stack_center-fan[0].size*.5
	for i in range(fan.size()):
		fan[i].position=start
		fan[i].rotation=0
		fan[i].scale=Vector2.ONE*stack_scale
		fan[i].show()
	cue.emit("tarot_deal")
	var motion:=create_tween()
	motion.tween_method(func(progress:float):
		for i in fan.size():
			var end_at:=.18+(1.0-float(i)/maxi(1,fan.size()-1))*.82
			var t:=smoothstep(0,1,clampf(progress/end_at,0,1))
			fan[i].position=start.lerp(poses[i],t)
			fan[i].scale=Vector2.ONE*lerpf(stack_scale,1.0,t)
			fan[i].rotation=lerpf(0,angles[i],t)
	,0.0,1.0,1.35)
	await motion.finished
	busy=false
	_focus_available()

func _cross_slot(index:int, reading:bool) -> Rect2:
	# The staff stays to the right of the fan even while the deck is out.
	# Once the last card lands the cross can occupy the full cloth.
	var open:bool=not reading and session.phase=="turning"
	var centre:=Vector2(332,424) if reading else Vector2(798,432 if open else 364)
	var height:=146.0 if reading else (154.0 if open else 150.0)
	var gap:=225.0 if reading else (263.0 if open else 209.0)
	var p:=centre
	match index:
		2: p.x-=135 if reading else 219
		3: p.x+=135 if reading else 219
		4: p.y-=gap
		5: p.y+=gap
		6,7,8,9:
			p.x=600 if reading else 1306
			p.y=(424.0 if reading else 437.0)+(7.5-index)*(height+(39 if reading else 32))
	return _at(p,height)

func _at(centre:Vector2,height:float) -> Rect2:
	var dimensions:=Vector2(height*CARD_RATIO,height)
	return Rect2(centre-dimensions*.5,dimensions)

func _large() -> bool:
	return _count()>3

func _counter_rect() -> Rect2:
	if not _large():return Rect2(270,87,1060,96)
	return Rect2(162,365 if session.phase=="turning" else 323,303,80)

func _slot(index:int,reading:=false)->Rect2:
	if _is_cross():return _cross_slot(index,reading)
	var n:=_count()
	if n<=3:
		var height:=304.0 if reading else (308.0 if n==1 else 281.0)
		return _at(Vector2(800+(index-(n-1)*.5)*224,240 if reading else 339),height)
	var open:bool=not reading and session.phase=="turning"
	var centre:=Vector2(411,416) if reading else Vector2(929,432 if open else 361)
	if n==5:
		var col:=169.0 if reading else 250.0
		var row:=192.0 if reading else (212.0 if open else 169.0)
		var coords:=[Vector2(-1,-1),Vector2(1,-1),Vector2.ZERO,Vector2(-1,1),Vector2(1,1)]
		if _question().spread=="B":
			coords=[Vector2.ZERO,Vector2(-1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1)]
		return _at(centre+coords[index]*Vector2(col,row),194 if reading else (251 if open else 210))
	var cols:=3 if n==6 else 4
	var column:float=index%cols-(cols-1)*.5
	if n==7 and index>=4:column+=.5
	var rows:=ceili(float(n)/cols)
	var row:float=floorf(float(index)/cols)-(rows-1)*.5
	var height:=176.0 if n==12 else 190.0
	var spacing:=height+58.0
	if not reading:
		height=(202.0 if open else 158.0) if n==12 else (271.0 if open else 232.0)
		spacing=height+(46 if open else 42)
	return _at(centre+Vector2(column*(120 if reading else 222),row*spacing),height)

func _slot_name(i:int,short:=false)->String:
	var role:String=_spec().slots[i]
	if short and _question().spread in ["Y","M","H","W"]:
		return (words("第 %d 天","Day %d") if role.begins_with("day") else words("第 %d 月","Month %d"))%(i+1)
	return reading_engine.label(role)

func _marks(reading:=false)->void:
	if _qid()==EngineScript.DAILY or _count()==1:return
	for i in _count():
		var rect:=_slot(i,reading)
		var time_slot:bool=_question().spread in ["Y","M","H","W"]
		var caption:=_slot_name(i,true)
		if not time_slot:caption="%d  %s"%[i+1,caption]
		var y:=rect.end.y+1
		if _is_cross() and i==0:
			y=rect.position.y-(30 if session.phase=="drawing" else 37)
		var region:=Rect2(rect.get_center().x-85,y,170,30 if _is_cross() and not reading else 36)
		var size:=(19 if reading or _is_cross() else 22) if _large() else 23
		var mark:=_message(caption,region,size)
		mark.name="Slot"+str(i)
		if session.phase=="drawing":
			mark.modulate.a=.52 if i>session.order.size() else 1.0
		if session.phase=="turning" and i in session.revealed:mark.modulate.a=.65

# Two lines of equal weight, separated by the small gilt motif on the cloth.
func _cloth_heading(text:String,at:Rect2,points:int)->Label:
	var item:=_message(text,at,points)
	item.add_theme_color_override("font_outline_color",CREAM)
	item.add_theme_constant_override("outline_size",1)
	return item

func _gilt(at:Vector2,half_width:float)->void:
	var band:=Control.new()
	band.name="GiltRule"
	band.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(band,layer,Rect2(at-Vector2(half_width,11),Vector2(half_width*2,22)))
	band.draw.connect(func():
		var gold:=Color("#dca570")
		var centre:=band.size*.5
		for side in [-1,1]:
			band.draw_line(centre+Vector2(side*20,0),centre+Vector2(side*half_width,0),gold,1.7,true)
			band.draw_circle(centre+Vector2(side*13,0),2.0,gold,true,-1,true)
		band.draw_colored_polygon(PackedVector2Array([centre+Vector2(-6,0),centre+Vector2(0,-8),centre+Vector2(6,0),centre+Vector2(0,8)]),gold))

func _guide()->void:
	if not _large():return
	var offset:=42 if session.phase=="turning" else 0
	_cloth_heading(_caption(_spec().title),Rect2(156,226+offset,315,66),32).name="SpreadName"
	_gilt(Vector2(313,305+offset),94)
	var action:=words("向上抽牌","Pull a card up") if session.phase=="drawing" else words("点牌翻面","Turn a card")
	_message(action,Rect2(159,403+offset,309,48),25).name="Gesture"

func _footprint(index:int)->Rect2:
	var rect:=_slot(index)
	if _is_cross() and index==1:
		var size:=Vector2(rect.size.y,rect.size.x)
		return Rect2(rect.get_center()-size*.5,size)
	return rect

func _lay(card:Control, index:int) -> void:
	if _is_cross() and index==1:
		card.rotation=PI*.5
		# A turned crossing card still blocks the part of the centre it covers.
		card.mouse_filter=Control.MOUSE_FILTER_STOP
	laid.append(card)

func _draw_layout()->void:
	_marks()
	_guide()
	drop_mark=Control.new()
	drop_mark.name="TarotLandingMark"
	drop_mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(drop_mark,layer,_slot(session.order.size()))
	drop_mark.draw.connect(_draw_landing_mark)
	drop_mark.hide()
	prompt=_message("",_counter_rect(),32)
	_draw_prompt()
	for i in range(session.order.size()):
		_lay(_card("",_slot(i),Callable(),"Laid"+str(i),words("已抽的牌","Drawn card")),i)
	for i in range(session.deck.size()):
		# The original reader fans from the right along a shallow circular arc.
		var dimensions:=Vector2(111*CARD_RATIO,111)
		var pose:=Motion.fan_pose(i,session.deck.size(),dimensions)
		var b:=_card("",Rect2(pose.position,dimensions),_pick.bind(i),"Fan"+str(i),words("第 %d 张牌","Card %d")%(i+1))
		b.rotation=pose.angle
		b.visible=not session.used.has(i)
		fan.append(b)
	_focus_available()

func _draw_landing_mark() -> void:
	var strength := 1.0 if ready_to_place else .45
	preload("res://scripts/ui/interaction_feedback.gd").draw_local_light(drop_mark,Rect2(Vector2.ZERO,drop_mark.size),strength)

func _draw_prompt()->void:
	var instruction:=words("点一张牌，或把它向上抽出","Choose a card, or pull one upward")
	if sliding:
		instruction=words("松手放下这张牌","Release to place the card") if ready_to_place else words("再往上抽一点","Pull a little farther up")
	prompt.accessibility_description=instruction
	prompt.text="%d / %d"%[session.order.size(),_count()]
	for i in _count():
		var mark:=layer.get_node_or_null("Slot"+str(i)) as Label
		if mark:mark.modulate.a=.55 if i>session.order.size() else 1.0
	if _large():
		var detail:=layer.get_node("Gesture") as Label
		detail.text=_slot_name(mini(session.order.size(),_count()-1)) if not sliding else (words("松手放下","Release") if ready_to_place else words("往上抽","Pull up"))

func _focus_available()->void:
	if busy:return
	for b in fan:
		if is_instance_valid(b) and b.visible:
			b.grab_focus()
			return

func _pick(index:int,already_sliding:=false)->void:
	if busy or held>=0 or session.phase!="drawing" or session.used.has(index):return
	busy=true
	var id:String=session.deck[index]
	var source:=fan[index]
	source.hide()
	session.used.append(index)
	session.order.append(id)
	var target:=_slot(session.order.size()-1)
	if session.order.size()==_count():
		session.phase="turning"
		session.revealed=[]
		session.page=0
	# An older in-progress fan stored only the orientations already drawn.
	if not session.orient.has(id):
		session.orient[id] = "reversed" if session.reversals and (randi() & 1) != 0 else "upright"
	var print_origin:=source.position+Vector2(0,-float(source.get("lift"))).rotated(source.rotation)
	var card:=_card("",Rect2(print_origin,source.size),Callable(),"Laid"+str(laid.size()),"")
	laid.append(card)
	card.rotation=source.rotation
	_draw_prompt()
	if not already_sliding:cue.emit("tarot_slide")
	var travel:=create_tween().set_parallel(true)
	travel.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	travel.tween_property(card,"position",target.position,.32)
	travel.tween_property(card,"size",target.size,.32)
	travel.tween_property(card,"rotation",PI*.5 if _is_cross() and session.order.size()==2 else 0.0,.32)
	await travel.finished
	cue.emit("tarot_place")
	if session.order.size()<_count():
		busy=false
		_focus_available()
		return
	if _large():
		# Retire the fan before the lower row moves through its old position.
		var clear:=create_tween().set_parallel(true)
		for extra in fan:
			if extra.visible:clear.tween_property(extra,"modulate:a",0.0,.12)
		for child in layer.get_children():
			if not child is Button or (child not in laid and child not in fan):clear.tween_property(child,"modulate:a",0.0,.12)
		await clear.finished
		if quitting:return
		var fan_out:=create_tween().set_parallel(true)
		fan_out.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		for i in laid.size():
			var to:=_slot(i)
			fan_out.tween_property(laid[i],"position",to.position,.24)
			fan_out.tween_property(laid[i],"size",to.size,.24)
		await fan_out.finished
		if quitting:return
	busy=false
	_render()

func _turn_layout()->void:
	_marks()
	_guide()
	if _count()-session.revealed.size()>1:
		var at:=Rect2(188,527,251,61) if _large() else Rect2(674,578,252,60)
		UI.paper_action(layer,words("翻开余下的牌","Turn the rest"),at,_reveal_rest).name="TurnRest"
	prompt=_message("%d / %d"%[session.revealed.size(),_count()],_counter_rect(),32)
	prompt.name="TurnCount"
	var next_card:Button
	for i in session.order.size():
		var shown:bool=session.revealed.has(i)
		var face:String=session.order[i] if shown else ""
		var turn:=Callable() if shown else _turn.bind(i)
		var card:=_card(face,_slot(i),turn,"Laid"+str(i),words("翻第 %d 张牌","Turn card %d")%(i+1))
		_lay(card,i)
		if not shown and next_card==null:next_card=card
	if next_card:next_card.grab_focus()

func _reveal_rest()->void:
	if busy or quitting or session.phase!="turning":return
	for i in _count():
		if i not in session.revealed:
			if not turning_rest:
				turning_rest=true
				# The flip sequence owns the deal until the last face lands.
				# Leave the exit available while retiring the manual controls.
				for key in ["TurnRest","Gesture"]:
					var item:=layer.get_node_or_null(key) as Control
					if not item:continue
					if item is Button:item.disabled=true
					create_tween().tween_property(item,"modulate:a",0.0,.12)
			_turn(i)
			return

func _turn(index:int)->void:
	if busy or session.phase!="turning" or session.revealed.has(index):return
	busy=true
	var card:=laid[index]
	var show_face:=func():
		if quitting:return
		session.revealed.append(index)
		prompt.text="%d / %d"%[session.revealed.size(),_count()]
		var label:=layer.get_node_or_null("Slot"+str(index)) as Label
		if label:label.modulate.a=.65
		var face:String=session.order[index]
		card.set("face_index",int(face))
		card.set("caption",_name_for(face))
		card.set("reversed",session.orient[face]=="reversed")
		card.queue_redraw()
		if session.revealed.size()==_count():
			session.phase="result"
			session.overview=_qid()!=EngineScript.DAILY and _count()>1
	Motion.flip(self,card,show_face,cue.emit).tween_callback(_finish_turn)

func _finish_turn()->void:
	if quitting:return
	busy=false
	if turning_rest and session.phase=="turning":
		_reveal_rest()
		return
	turning_rest=false
	_render()

func _compose()->Array:
	reading=reading_engine.plan(_qid(),session.order,session.orient,locale)
	var result:=[]
	for i in _count():
		var mark:Dictionary=reading.cards[i]
		if _qid()==EngineScript.DAILY:
			result.append(Words.daily_page(i,int(mark.id),mark.name,mark.orientation=="reversed",locale))
		else:
			var way:=words("逆位","reversed") if mark.orientation=="reversed" else words("正位","upright")
			result.append("%s · %s\n%s"%[mark.name,way,mark.text])
	return result

func _chapter_title(entry:Dictionary)->String:
	var slots:=[]
	for i in entry.focus:slots.append(str(i+1))
	return " · ".join(slots)

func _result()->void:
	if pages.is_empty():pages=_compose()
	var page:int=clampi(session.page,0,pages.size()-1)
	var wide:=_large()
	var all:Array=reading.chapters
	var overview:bool=session.get("overview",false) and not all.is_empty()
	var line:int=clampi(session.get("line",0),0,maxi(0,all.size()-1))
	var highlighted:Array=all[line].focus if overview else [page]
	_marks(true)
	for i in session.order.size():
		var id:String=session.order[i]
		var face:=_card(id,_slot(i,true),_reread_card.bind(i),"Face"+str(i),_name_for(id))
		_lay(face,i)
		if i in highlighted:
			face.draw.connect(func():face.draw_rect(Rect2(Vector2(0,-face.get("lift")),face.size).grow(4),Color("#edc790"),false,3,true))
	var text:=str(pages[page])
	if overview:
		var part:Dictionary=all[line]
		var heading:=words("一起看","Reading together")+"   "+_chapter_title(part)
		text=heading+"\n"+part.text
	if wide:
		var selected:int=highlighted[0] if overview else page
		var key:String=session.order[selected]
		_card(key,Rect2(1164,83,283*CARD_RATIO,283),Callable(),"SelectedCard",_name_for(key))
		var pos:=_slot_name(page) if not overview else _caption(_spec().title)
		var where:=_cloth_heading(pos,Rect2(678,112,457,74),36 if overview else 32)
		_gilt(Vector2(906,204 if overview else 188),116)
		where.name="CrossPosition"
		var phrase:String=_caption(_question().title) if overview else reading.cards[page].voice
		if not overview and page==0 and _is_cross():phrase=reading_engine.meanings[key].image[int(locale=="en")]
		var context:=_cloth_heading(phrase,Rect2(682,214,449,129),36) if overview else _message(phrase,Rect2(689,201,436,160),23)
		context.name="CrossContext"
		context.max_lines_visible=-1
		context.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		context.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
		context.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		var type_size:=context.get_theme_font_size("font_size")
		var typeface:=context.get_theme_font("font")
		while type_size>18 and typeface.get_multiline_string_size(phrase,HORIZONTAL_ALIGNMENT_CENTER,context.size.x-4,type_size).y>context.size.y:
			type_size-=1
		context.add_theme_font_size_override("font_size",type_size)
		if overview:where.add_theme_font_size_override("font_size",type_size)
	elif not overview and _qid()!=EngineScript.DAILY and _count()>1:
		text=_slot_name(page)+"   ·   "+text
	var paper:=Dialogue.paper_art(layer)
	paper.name="SpokenPaper"
	paper.position=Vector2(677,378) if wide else Vector2(213,433)
	paper.size=Dialogue.PAPER_SOURCE_SIZE*((892.0 if wide else 1174.0)/Dialogue.PAPER_SOURCE_SIZE.x)
	var bounds:=paper.get_rect()
	# Extend only blank paper between the handwritten name and the arrow.
	# The torn edges and printed close mark retain their original aspect.
	var insert:=65.0 if wide else 0.0
	if wide:
		var art:=paper.texture as AtlasTexture
		var stretch:=NinePatchRect.new()
		stretch.texture=art.atlas
		stretch.region_rect=art.region
		stretch.patch_margin_top=221
		stretch.patch_margin_bottom=218
		stretch.scale=Vector2.ONE*paper.size.x/art.region.size.x
		stretch.size=art.region.size+Vector2(0,insert/stretch.scale.y)
		stretch.mouse_filter=Control.MOUSE_FILTER_IGNORE
		paper.texture=null
		paper.size.y+=insert
		paper.add_child(stretch)
	var speaker:=words("夏透明","Xia Touming")
	var name_at:=Dialogue.paper_point(bounds,Dialogue.SPEAKER_CENTER)
	var tag:=_message(speaker,Rect2(name_at-Vector2(96,25),Vector2(192,50)),23,INK)
	var close_at:=Dialogue.paper_point(bounds,Dialogue.CLOSE_CENTER)
	var close:=UI.ink_action(layer,"×",Rect2(close_at-Vector2(36,36),Vector2(72,72)),request_close)
	close.name="CloseReading"
	close.add_theme_font_size_override("font_size",48)
	close.accessibility_name=$CloseTable.accessibility_name
	var start:=Dialogue.paper_point(bounds,Vector2(249,170) if wide else Vector2(268,178))
	var span:=708 if wide else 914
	var title:=UI.paper_heading(layer,text.get_slice("\n",0),Rect2(start,Vector2(span,33)),22)
	UI.contain_caption(title)
	title.name="ReadingTitle"
	title.add_theme_color_override("font_color",UI.ACTION_INK)
	var body:=UI.body(layer,"",Rect2(start+Vector2(0,33),Vector2(span,100+insert if wide else 133)),27)
	body.name="ReadingText"
	Dialogue.Handwriting.apply(body,tag,speaker,text.get_slice("\n",1),locale)
	body.add_theme_font_size_override("normal_font_size",25 if wide else 27)
	body.add_theme_constant_override("line_separation",3)
	# A scrollable page should not begin with the tops of letters from the
	# next line peeking through. Keep enough of the sheet for the arrow.
	if body.get_line_count()>1:
		var step:float=body.get_line_offset(1)-body.get_line_offset(0)
		if step>0 and body.get_content_height()>body.size.y:
			body.size.y=ceilf(step*floorf((body.size.y+2)/step))
	body.scroll_active=true
	body.focus_mode=Control.FOCUS_ALL
	var scroll_key:=("summary" if overview else "card")+str(line if overview else page)
	var bar:=body.get_v_scroll_bar()
	var positions:Dictionary=session.scroll
	bar.value_changed.connect(func(value:float):positions[scroll_key]=value)
	if positions.has(scroll_key):bar.set_deferred("value",positions[scroll_key])
	var total:=all.size() if overview else pages.size()
	var current:=line if overview else page
	var cx:=1100 if wide else 800
	var y:=697 if wide else 757
	var row:=208 if wide else 231
	var prev:=words("◀ 上一段","◀ Previous") if overview else words("◀ 上一张","◀ Previous")
	var more:=words("下一段 ▶","Next ▶") if overview else words("下一张 ▶","Next ▶")
	if current>0:
		UI.paper_action(layer,prev,Rect2(cx-318,y,row,55),_page.bind(-1)).name="Previous"
	if total>1:_message("%d / %d"%[current+1,total],Rect2(cx-78,y,156,55),21)
	var next:Button
	if current+1<total:
		next=UI.paper_action(layer,more,Rect2(cx+318-row,y,row,55),_page.bind(1))
		next.name="ContinueReading"
		var put_away:=Rect2(1351,85,154,58) if wide else Rect2(1278,89,184,58)
		UI.paper_action(layer,words("收牌","Gather"),put_away,_gather).name="GatherNow"
	else:
		next=UI.paper_action(layer,words("收牌","Gather cards"),Rect2(cx+318-row,y,row,55),_gather)
		next.name="Gather"
	var advance:=Dialogue.paper_point(bounds,Dialogue.CONTINUE_CENTER)+Vector2(0,insert)
	var arrow:=UI.ink_action(layer,"",Rect2(advance-Vector2(44,11),Vector2(88,26)),_advance_ink.bind(bar,next))
	arrow.accessibility_name=next.text
	arrow.focus_mode=Control.FOCUS_NONE
	if not all.is_empty():
		var toggle:=words("逐张看","By card") if overview else words("一起看","Read together")
		var toggle_at:=Rect2(cx-125,761,250,54) if wide else Rect2(1139,y,229,55)
		UI.paper_action(layer,toggle,toggle_at,_overview).name="ReadingMode"
	next.grab_focus()

func _advance_ink(bar:VScrollBar,next:Button)->void:
	if bar.visible and bar.value+bar.page<bar.max_value-1:
		bar.value+=bar.page
		return
	next.pressed.emit()

func _overview()->void:
	if busy or session.phase!="result":return
	session.overview=not session.get("overview",false)
	_render()

func _page(delta:int)->void:
	if busy or session.phase!="result":return
	if session.get("overview",false):
		session.line=clampi(session.get("line",0)+delta,0,reading.chapters.size()-1)
	else:
		session.page=clampi(session.page+delta,0,pages.size()-1)
	_render()

func _reread_card(index:int)->void:
	if busy or session.phase!="result":return
	session.overview=false
	session.page=index
	_render()

func _gather()->void:
	if busy or session.phase!="result":return
	busy=true
	_reset()
	var stack:=create_tween().set_parallel(true)
	stack.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in laid.size():
		var card:=laid[i]
		card.mouse_filter=Control.MOUSE_FILTER_IGNORE
		card.focus_mode=Control.FOCUS_NONE
		var delay:=i*.045
		stack.tween_property(card,"position",Vector2(728+i*2,226-i*2),.27).set_delay(delay)
		stack.tween_property(card,"size",Vector2(225*CARD_RATIO,225),.27).set_delay(delay)
		stack.tween_property(card,"rotation",deg_to_rad(i-1),.27).set_delay(delay)
	for item in layer.get_children():
		if item is Button and item in laid:continue
		stack.tween_property(item,"modulate:a",0.0,.18)
	cue.emit("tarot_slide")
	await stack.finished
	if quitting:return
	cue.emit("tarot_settle")
	busy=false
	_render()
