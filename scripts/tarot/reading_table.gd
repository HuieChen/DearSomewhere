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
const DAILY_COUNT := 3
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
	if busy or session.phase!="drawing":return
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
	ready_to_place = travel >= 1.0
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

func _count() -> int:
	return Words.POSITIONS.size() if _is_cross() else DAILY_COUNT

func _change_spread() -> void:
	if busy or session.phase!="ready": return
	session.cross=not _is_cross()
	_render()
	layer.get_node("ChangeSpread").grab_focus()

func _daily_fortune()->void:
	UI.paper_leaf(layer,Rect2(356,188,888,524)).name="FortunePaper"
	var mode:=words("凯尔特十字","Celtic Cross") if _is_cross() else words("今日运势","Today’s Fortune")
	var heading:=UI.paper_heading(layer,mode,Rect2(451,253,698,72),34)
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	heading.name="FortuneTitle"
	var invitation:=words("洗好牌，挑三张顺眼的。","Shuffle, then pick three cards that catch your eye.")
	if _is_cross():invitation=words("心里想着那件事，洗好牌，慢慢挑十张。","Keep one question in mind. Shuffle and choose ten cards.")
	prompt=_message(invitation,Rect2(406,344,788,76),25,INK)
	var change:=words("换成今日运势  ·  三张牌","Today’s Fortune  ·  3 cards") if _is_cross() else words("换成凯尔特十字  ·  十张牌","Celtic Cross  ·  10 cards")
	UI.ink_action(layer,change,Rect2(562,573,476,62),_change_spread).name="ChangeSpread"
	var reverse:=UI.ink_action(layer,words("也看逆位","Read reversals"),Rect2(489,457,272,62),_toggle_reversals)
	reverse.name="Reversals"
	reverse.toggle_mode=true
	reverse.button_pressed=session.reversals
	reverse.draw.connect(func():
		var center:=Vector2(27,reverse.size.y*.5)
		reverse.draw_arc(center,11,0,TAU,40,UI.ACTION_INK,1.8,true)
		if reverse.button_pressed:UI.draw_check(reverse,center))
	var deal:=UI.paper_action(layer,words("洗牌","Shuffle"),Rect2(839,457,272,62),_begin_draw,true)
	deal.name="Shuffle"
	deal.grab_focus()

func _toggle_reversals()->void:
	session.reversals=layer.get_node("Reversals").button_pressed

func _begin_draw()->void:
	if busy or session.phase != "ready": return
	var pack: Dictionary = reading_engine.shuffle_pack(session.reversals)
	if pack.is_empty():
		prompt.text = words("请再洗一次牌。","Please shuffle again.")
		push_warning("System randomness unavailable for the tarot deck.")
		return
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
	# Waite order. Cards 1 and 2 share a centre. Read the staff upwards.
	var centre:=Vector2(335,445) if reading else Vector2(718,351)
	var height:=150.0 if reading else 132.0
	var gap:=177.0 if reading else 175.0
	var p:=centre
	match index:
		2: p.y-=gap
		3: p.y+=gap
		4: p.x-=gap*.8
		5: p.x+=gap*.8
		6,7,8,9:
			p.x+=263 if reading else 360
			p.y+=(7.5-index)*(height+23)
	var dimensions:=Vector2(height*CARD_RATIO,height)
	return Rect2(p-dimensions*.5,dimensions)

func _lay(card:Control, index:int) -> void:
	if _is_cross() and index==1:
		card.rotation=PI*.5
		# A turned crossing card still blocks the part of the centre it covers.
		card.mouse_filter=Control.MOUSE_FILTER_STOP
	laid.append(card)

func _counter_rect() -> Rect2:
	return Rect2(190,277,246,90) if _is_cross() else Rect2(270,87,1060,96)

func _slot(index:int)->Rect2:
	if _is_cross(): return _cross_slot(index,false)
	var width:=263.0*CARD_RATIO
	var step:=216.0
	return Rect2(800-(_count()-1)*step*.5-width*.5+index*step,199,width,263)

func _draw_layout()->void:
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
	if session.order.size()==_count():
		session.phase="turning"
		session.revealed=[]
		session.page=0
	# An older in-progress fan stored only the orientations already drawn.
	if not session.orient.has(id):
		session.orient[id] = "reversed" if session.reversals and (randi() & 1) != 0 else "upright"
	var target:=_slot(session.order.size()-1)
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
	busy=false
	_render()

func _turn_layout()->void:
	_message("%d / %d"%[session.revealed.size(),_count()],_counter_rect(),32)
	var next_card:Button
	for i in session.order.size():
		var shown:bool=session.revealed.has(i)
		var face:String=session.order[i] if shown else ""
		var turn:=Callable() if shown else _turn.bind(i)
		var card:=_card(face,_slot(i),turn,"Laid"+str(i),words("翻第 %d 张牌","Turn card %d")%(i+1))
		_lay(card,i)
		if not shown and next_card==null:next_card=card
	if next_card:next_card.grab_focus()

func _turn(index:int)->void:
	if busy or session.phase!="turning" or session.revealed.has(index):return
	busy=true
	var card:=laid[index]
	var show_face:=func():
		session.revealed.append(index)
		var face:String=session.order[index]
		card.set("face_index",int(face))
		card.set("caption",_name_for(face))
		card.set("reversed",session.orient[face]=="reversed")
		card.queue_redraw()
		if session.revealed.size()==_count():session.phase="result"
	Motion.flip(self,card,show_face,cue.emit).tween_callback(_finish_turn)

func _finish_turn()->void:
	if quitting:return
	busy=false
	_render()

func _compose()->Array:
	var result:Array=[]
	for slot in session.order.size():
		var id:String=session.order[slot]
		result.append(Words.daily_page(slot,int(id),_name_for(id),session.orient[id]=="reversed",locale))
	return result

func _result()->void:
	if pages.is_empty():pages=_compose()
	var page:int=clampi(session.page,0,pages.size()-1)
	var cross_mode:=_is_cross()
	for i in range(session.order.size()):
		var id:String=session.order[i]
		var rect:=_cross_slot(i,true) if cross_mode else _slot(i)
		if not cross_mode:
			rect.position.y=88
			rect.position.x=rect.get_center().x-152*CARD_RATIO
			rect.size=Vector2(304*CARD_RATIO,304)
		var face:=_card(id,rect,_reread_card.bind(i),"Face"+str(i),_name_for(id))
		_lay(face,i)
		if i==page:
			face.draw.connect(func():face.draw_rect(Rect2(Vector2(0,-face.get("lift")),face.size).grow(4),Color("#edc790"),false,3,true))
	if cross_mode:
		var key:String=session.order[page]
		_card(key,Rect2(1050,95,290*CARD_RATIO,290),Callable(),"SelectedCard",_name_for(key))
		var slot:String=Words.POSITIONS[page][int(locale=="en")]
		var where:=_message(slot,Rect2(660,147,338,68),27)
		where.name="CrossPosition"
		var phrase:=Words.cross_context(page,session.order,session.orient,locale)
		var context:=_message(phrase,Rect2(665,209,324,194),22)
		context.name="CrossContext"
		context.max_lines_visible=-1
		context.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		context.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
		context.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	var paper:=Dialogue.paper_art(layer)
	paper.name="SpokenPaper"
	paper.position=Vector2(669,414) if cross_mode else Vector2(224,424)
	paper.size=Dialogue.PAPER_SOURCE_SIZE*((842.0 if cross_mode else 1152.0)/Dialogue.PAPER_SOURCE_SIZE.x)
	var bounds:=paper.get_rect()
	var speaker:=words("夏透明","Xia Touming")
	var name_at:=Dialogue.paper_point(bounds,Dialogue.SPEAKER_CENTER)
	var tag:=_message(speaker,Rect2(name_at-Vector2(96,25),Vector2(192,50)),23,INK)
	var close_at:=Dialogue.paper_point(bounds,Dialogue.CLOSE_CENTER)
	var close:=UI.ink_action(layer,"×",Rect2(close_at-Vector2(36,36),Vector2(72,72)),request_close)
	close.name="CloseReading"
	close.add_theme_font_size_override("font_size",48)
	close.accessibility_name=$CloseTable.accessibility_name
	var text:=str(pages[page])
	var start:=Dialogue.paper_point(bounds,Vector2(250,188) if cross_mode else Vector2(268,213))
	var span:=651 if cross_mode else 896
	var title:=UI.paper_heading(layer,text.get_slice("\n",0),Rect2(start,Vector2(span,38)),22)
	UI.contain_caption(title)
	title.name="ReadingTitle"
	title.add_theme_color_override("font_color",UI.ACTION_INK)
	var body:=UI.body(layer,"",Rect2(start+Vector2(0,43),Vector2(span,112)),26 if cross_mode else 28)
	body.name="ReadingText"
	Dialogue.Handwriting.apply(body,tag,speaker,text.get_slice("\n",1),locale)
	if cross_mode:
		body.add_theme_font_size_override("normal_font_size",27)
		body.add_theme_constant_override("line_separation",5)
		body.size.y=93
	_message("%d / %d"%[page+1,pages.size()],Rect2(1002,696,160,56) if cross_mode else Rect2(720,766,160,56),21)
	if page>0:
		UI.paper_action(layer,words("◀ 上一张","◀ Previous"),Rect2(691,696,226,56) if cross_mode else Rect2(332,766,248,56),_page.bind(-1)).name="Previous"
	var next:Button
	if page+1<pages.size():
		next=UI.paper_action(layer,words("下一张 ▶","Next ▶"),Rect2(1220,696,226,56) if cross_mode else Rect2(1020,766,248,56),_page.bind(1))
		next.name="ContinueReading"
	else:
		next=UI.paper_action(layer,words("收牌","Gather cards"),Rect2(1220,696,226,56) if cross_mode else Rect2(1020,766,248,56),_gather)
		next.name="Gather"
	var advance:=Dialogue.paper_point(bounds,Dialogue.CONTINUE_CENTER)
	var arrow:=UI.ink_action(layer,"",Rect2(advance-Vector2(44,22),Vector2(88,44)),next.pressed.emit)
	arrow.accessibility_name=next.text
	arrow.focus_mode=Control.FOCUS_NONE
	next.grab_focus()

func _page(delta:int)->void:
	if busy or session.phase!="result":return
	session.page=clampi(session.page+delta,0,pages.size()-1)
	_render()

func _reread_card(index:int)->void:
	if busy or session.phase!="result":return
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
