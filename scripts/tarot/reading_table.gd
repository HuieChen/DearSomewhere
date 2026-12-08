extends Control

signal closed
signal cue(kind:String)
const UI = preload("res://scripts/ui/paper_ui.gd")
const Card = preload("res://scripts/tarot/printed_card.gd")
const Motion = preload("res://scripts/tarot/deck_motion.gd")
const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const Art = preload("res://scripts/rebuild/authored_dialogue_art.gd")
const EngineScript = preload("res://scripts/tarot/reading_engine.gd")
const Words = preload("res://scripts/tarot/table_words.gd")
const SPREAD_SIZE := 3
const CREAM:=Color("#fff2d7")
const INK:=UI.INK
var locale := "zh"
var session:Dictionary
var reading_engine
var layer:Control
var fan:Array[Button]=[]
var laid:Array[Button]=[]
var prompt:Label
var draft:LineEdit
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
	exit.accessibility_name=words("离开牌桌","Leave the table")
	if session.is_empty():_reset()
	_render()

func request_close()->void:
	if quitting:return
	if session.phase=="question" and is_instance_valid(draft):session.question=draft.text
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
	session.merge({"phase":"question","question":"","order":[],"used":[],"deck":[],"orient":{},"page":0,"reversals":true,"revealed":[]})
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
	for child in layer.get_children():
		layer.remove_child(child)
		child.queue_free()
	fan.clear()
	laid.clear()
	match session.phase:
		"question":_question()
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

func _question()->void:
	var key := "courier_source.jpg"
	var portrait := Art.portrait(key)
	portrait.material=null
	Art.crop_to_hips(portrait,key)
	portrait.name="TarotAnnePortrait"
	portrait.set_meta("speaker","Anne")
	UI.place(portrait,layer,Rect2(108,269,230,344))
	UI.paper_leaf(layer,Rect2(356,225,888,440)).name="QuestionPaper"
	var heading:=_message(words("我想问……","I’d like to ask…"),Rect2(451,278,700,72),33,INK)
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	draft=LineEdit.new()
	draft.name="YourQuestion"
	draft.max_length=160
	draft.add_theme_font_override("font",UI.ACTION_FONT)
	draft.add_theme_font_size_override("font_size",25)
	draft.placeholder_text=words("写下此刻放在心上的一件事……","Write down something on your mind…")
	draft.text=session.question
	draft.accessibility_name=words("你的问题","Your question")
	UI.place(draft,layer,Rect2(449,390,702,68))
	var reverse:=CheckBox.new()
	reverse.name="Reversals"
	reverse.text=words("加入逆位牌","Include reversed cards")
	UI.apply_button_style(reverse,true)
	reverse.add_theme_font_size_override("font_size",20)
	reverse.add_theme_constant_override("h_separation",12)
	reverse.button_pressed=session.reversals
	UI.place(reverse,layer,Rect2(451,500,299,60))
	reverse.toggled.connect(func(on:bool):session.reversals=on)
	var deal:=UI.paper_action(layer,words("洗牌","Shuffle"),Rect2(891,502,255,62),_submit_question,true)
	deal.name="Shuffle"
	deal.disabled=draft.text.strip_edges().is_empty()
	draft.text_changed.connect(func(value:String):session.question=value;deal.disabled=value.strip_edges().is_empty())
	draft.text_submitted.connect(func(_value:String):_submit_question())
	draft.grab_focus()

func _submit_question()->void:
	if session.phase!="question":return
	session.question=draft.text.strip_edges()
	if session.question.is_empty():return
	_begin_draw()

func _begin_draw()->void:
	var pack: Dictionary = reading_engine.shuffle_pack(session.reversals)
	if pack.is_empty():
		draft.placeholder_text = words("请再洗一次牌。","Please shuffle again.")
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
		var pile:=_card("",Rect2(deck_at+Vector2(3,3)*i,Vector2(110,188)),Callable(),"Packet"+str(i),"")
		pile.set("stack",true)
		piles.append(pile)
	await Motion.shuffle(self,piles,deck_at,cue.emit)
	var top:Button=piles.back()
	var stack_center:=top.position+top.size*.5
	var stack_scale:=top.size/fan[0].size
	for pile in piles:
		pile.hide()
		pile.queue_free()
	var start:=stack_center-fan[0].size*.5
	for i in range(fan.size()):
		fan[i].position=start
		fan[i].rotation=0
		fan[i].scale=stack_scale
		fan[i].show()
	cue.emit("tarot_deal")
	var motion:=create_tween()
	motion.tween_method(func(progress:float):
		for i in fan.size():
			var end_at:=.18+(1.0-float(i)/maxi(1,fan.size()-1))*.82
			var t:=smoothstep(0,1,clampf(progress/end_at,0,1))
			fan[i].position=start.lerp(poses[i],t)
			fan[i].scale=stack_scale.lerp(Vector2.ONE,t)
			fan[i].rotation=lerpf(0,angles[i],t)
	,0.0,1.0,1.35)
	await motion.finished
	busy=false
	_focus_available()

func _slot(index:int)->Rect2:
	var width:=172.0
	var step:=216.0
	return Rect2(800-(SPREAD_SIZE-1)*step*.5-width*.5+index*step,199,width,263)

func _draw_layout()->void:
	drop_mark=Control.new()
	drop_mark.name="TarotLandingMark"
	drop_mark.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(drop_mark,layer,_slot(session.order.size()))
	drop_mark.draw.connect(_draw_landing_mark)
	drop_mark.hide()
	prompt=_message("",Rect2(270,87,1060,96),32)
	_draw_prompt()
	for i in range(session.order.size()):
		laid.append(_card("",_slot(i),Callable(),"Laid"+str(i),words("已抽的牌","Drawn card")))
	for i in range(session.deck.size()):
		# The original reader fans from the right along a shallow circular arc.
		var dimensions:=Vector2(65,111)
		var pose:=Motion.fan_pose(i,session.deck.size(),dimensions)
		var b:=_card("",Rect2(pose.position,dimensions),_pick.bind(i),"Fan"+str(i),words("第 %d 张牌","Card %d")%(i+1))
		b.rotation=pose.angle
		b.visible=not session.used.has(i)
		fan.append(b)
	_focus_available()

func _draw_landing_mark() -> void:
	var ink := Color("#ffedcc") if ready_to_place else Color("#d5b48d")
	var length:=23 if ready_to_place else 15
	for x in [0, 1]:
		for y in [0, 1]:
			var corner := drop_mark.size * Vector2(x, y)
			var across := Vector2(length * (1 - 2*x), 0)
			var down := Vector2(0, length * (1 - 2*y))
			drop_mark.draw_polyline(PackedVector2Array([corner+across,corner,corner+down]),ink,3 if ready_to_place else 2,true)

func _draw_prompt()->void:
	var instruction:=words("点一张牌，或把它向上抽出","Choose a card, or pull one upward")
	if sliding:
		instruction=words("松手放下这张牌","Release to place the card") if ready_to_place else words("再往上抽一点","Pull a little farther up")
	prompt.text=instruction+"   %d / %d"%[session.order.size(),SPREAD_SIZE]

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
	if session.order.size()==SPREAD_SIZE:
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
	travel.tween_property(card,"rotation",0,.32)
	await travel.finished
	cue.emit("tarot_place")
	if session.order.size()<SPREAD_SIZE:
		busy=false
		_focus_available()
		return
	busy=false
	_render()

func _turn_layout()->void:
	_message(words("挑一张翻开","Choose a card to turn over")+"   %d / %d"%[session.revealed.size(),SPREAD_SIZE],Rect2(270,87,1060,96),32)
	var next_card:Button
	for i in session.order.size():
		var shown:bool=session.revealed.has(i)
		var face:String=session.order[i] if shown else ""
		var turn:=Callable() if shown else _turn.bind(i)
		var card:=_card(face,_slot(i),turn,"Laid"+str(i),words("翻第 %d 张牌","Turn card %d")%(i+1))
		laid.append(card)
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
		if session.revealed.size()==SPREAD_SIZE:session.phase="result"
	await Motion.flip(self,card,show_face,cue.emit)
	busy=false
	_render()

func _compose()->Array:
	var spread:Array=[]
	for id:String in session.order:
		spread.append({"id":id,"orientation":session.orient[id]})
	var category:=Words.english_context(session.question) if locale=="en" else "AUTO"
	var snapshot:Dictionary=reading_engine.generate(session.question,spread,category,int(session.get("language_seed",0)))
	if locale=="en":return Words.reading(snapshot,reading_engine)
	return snapshot.segments.map(func(item):return item.text)

func _result()->void:
	if pages.is_empty():pages=_compose()
	var page:int=clampi(session.page,0,pages.size()-1)
	for i in range(session.order.size()):
		var id:String=session.order[i]
		var rect:=_slot(i)
		rect.position.y=88
		rect.size.y=304
		laid.append(_card(id,rect,_reread_card.bind(i),"Face"+str(i),_name_for(id)))
	var paper:=TextureRect.new()
	paper.name="SpokenPaper"
	paper.texture=Art.texture("paper_dialogue.png")
	paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
	paper.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	paper.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	UI.place(paper,layer,Rect2(224,434,1152,339))
	_message(words("夏透明","Xia Touming"),Rect2(332,442,172,60),23,INK)
	var body:=UI.body(layer,str(pages[page]),Rect2(360,530,840,153),25)
	body.name="ReadingText"
	body.add_theme_font_override("normal_font",UI.ACTION_FONT)
	body.add_theme_color_override("default_color",INK)
	body.add_theme_constant_override("line_separation",4)
	_message("%d / %d"%[page+1,pages.size()],Rect2(720,770,160,43),19)
	if page>0:
		UI.paper_action(layer,words("上一段","Previous"),Rect2(318,766,174,56),_page.bind(-1)).name="Previous"
	var next:Button
	if page+1<pages.size():
		next=UI.paper_action(layer,words("接着听","Continue"),Rect2(1050,766,218,56),_page.bind(1))
		next.name="ContinueReading"
	else:
		next=UI.paper_action(layer,words("收起这副牌","Gather the cards"),Rect2(963,766,302,56),_gather)
		next.name="Gather"
	var arrow:=UI.ink_action(layer,"",Rect2(748,674,104,56),next.pressed.emit)
	arrow.accessibility_name=next.text
	arrow.focus_mode=Control.FOCUS_NONE
	next.grab_focus()

func _page(delta:int)->void:
	if session.phase!="result":return
	session.page=clampi(session.page+delta,0,pages.size()-1)
	_render()

func _reread_card(index:int)->void:
	if busy or session.phase!="result":return
	var card_pages:Array=[1,2,4]
	session.page=card_pages[index]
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
		stack.tween_property(card,"size",Vector2(141,225),.27).set_delay(delay)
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
