extends Control

signal closed
signal cue(kind:String)
const UI = preload("res://scripts/ui/paper_ui.gd")
const Card = preload("res://scripts/tarot/printed_card.gd")
const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")
const Art = preload("res://scripts/rebuild/authored_dialogue_art.gd")
const EngineScript = preload("res://scripts/tarot/reading_engine.gd")
const Story = preload("res://scripts/tarot/story_composer.gd")
const Words = preload("res://scripts/tarot/table_words.gd")
const CREAM:=Color("#fff2d7")
const INK:=Color("#453646")
var locale := "zh"
var session:Dictionary
var reading_engine
var cards_by_id:Dictionary={}
var layer:Control
var fan:Array[Button]=[]
var laid:Array[Button]=[]
var prompt:Label
var draft:LineEdit
var busy:=false
var quitting:=false
var swap_from:=-1
var rng:=RandomNumberGenerator.new()
var pages:Array=[]

func words(zh:String,en:String)->String:
	return zh if locale=="zh" else en

var initial_activity:=""

func _ready()->void:
	z_index=60
	mouse_filter=Control.MOUSE_FILTER_STOP
	rng.randomize()
	reading_engine=EngineScript.new()
	for row:Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/tarot_table/deck.json")):
		cards_by_id[row.id]=row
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
	if initial_activity in ["reading","story"]:
		_reset()
		_choose(initial_activity)
	else:
		if session.is_empty():_reset()
		_render()

func request_close()->void:
	if quitting:return
	if session.phase=="question" and is_instance_valid(draft):session.question=draft.text
	quitting=true
	cue.emit("letter_return")
	closed.emit()

func _input(event:InputEvent)->void:
	if quitting or not is_visible_in_tree():return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		request_close()

func _reset()->void:
	session.clear()
	session.merge({"phase":"welcome","mode":"","question":"","order":[],"used":[],"deck":[],"orient":{},"page":0,"reversals":false})
	swap_from=-1
	pages.clear()

func _message(text:String,rect:Rect2,font_size:int=30,colour:Color=CREAM)->Label:
	var label:=Label.new()
	label.clip_text=true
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
		"welcome":_welcome()
		"question":_question()
		"drawing":_draw_layout()
		"result":_result()
		"arrange":_arrange()
	if session.phase in ["question","drawing"]:
		var replace_deck:=UI.paper_action(layer,words("换一叠","Switch decks"),Rect2(79,61,192,55),_gather)
		replace_deck.name="SwitchDecks"

func _card(id:String,rect:Rect2,action:Callable,object_name:String,label:String)->Button:
	var card:=Card.new()
	card.name=object_name
	if id!="":
		card.face_index=int(id)-1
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
	var row:Dictionary=cards_by_id[id]
	return str(row.cn) if locale=="zh" else str(row.en).capitalize()

func _speaker_portrait(anne:bool, rect:Rect2)->TextureRect:
	var key := "courier_source.jpg" if anne else Art.TAROT_PORTRAIT
	var portrait := Art.portrait(key)
	portrait.material=null
	if anne:Art.crop_to_hips(portrait,key)
	portrait.name="TarotAnnePortrait" if anne else "TarotReaderPortrait"
	portrait.set_meta("speaker","Anne" if anne else "Xia Touming")
	UI.place(portrait,layer,rect)
	return portrait

func _welcome()->void:
	_speaker_portrait(false,Rect2(1284,203,218,329))
	_message(words("今天想抽哪一叠？","Which deck shall we use?"),Rect2(330,135,940,78),38)
	var reading:=_card("",Rect2(485,282,204,318),_choose.bind("reading"),"ReadingDeck",words("塔罗 · 问一个问题","Ask the tarot a question"))
	reading.stack=true
	reading.rotation=-.055
	var story:=_card("08",Rect2(912,282,204,318),_choose.bind("story"),"StoryDeck",words("万景图 · 听一个故事","Draw a panorama story"))
	story.stack=true
	story.rotation=.055
	_message(words("塔罗 · 问一件事","Tarot · Ask a question"),Rect2(337,639,500,66))
	_message(words("万景图 · 听一个故事","Panorama · Hear a story"),Rect2(767,639,500,66))
	reading.grab_focus()

func _choose(mode:String)->void:
	if busy or session.phase!="welcome":return
	cue.emit("letter_lift")
	session.mode=mode
	if mode=="story":
		_begin_draw()
	else:
		session.phase="question"
		_render()

func _question()->void:
	_speaker_portrait(true,Rect2(108,269,230,344))
	var note:=UI.stationery(layer,Rect2(356,225,888,440))
	note.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_message(words("我想问……","I’d like to ask…"),Rect2(410,278,780,72),33,INK)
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
	reverse.add_theme_font_override("font",UI.ACTION_FONT)
	reverse.add_theme_font_size_override("font_size",20)
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:reverse.add_theme_color_override(state,INK)
	reverse.button_pressed=session.reversals
	UI.place(reverse,layer,Rect2(451,500,299,60))
	reverse.toggled.connect(func(on:bool):session.reversals=on)
	var deal:=UI.paper_action(layer,words("洗牌","Shuffle"),Rect2(891,502,255,62),_submit_question)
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
	session.deck=cards_by_id.keys()
	# Fisher–Yates from the original reader's shuffle_with_rng.
	for i in range(session.deck.size()-1,0,-1):
		var j:=rng.randi_range(0,i)
		var old:String=session.deck[i]
		session.deck[i]=session.deck[j]
		session.deck[j]=old
	session.phase="drawing"
	_render()
	busy=true
	cue.emit("paper")
	var motion:=create_tween().set_parallel(true)
	for i in range(fan.size()):
		var card:=fan[i]
		var target:=card.position
		card.position=Vector2(1172,567)
		var delay:=.018*(fan.size()-1-i)
		motion.tween_property(card,"position",target,.36).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	motion.chain().tween_callback(func():busy=false;_focus_available())

func _count()->int:
	return 3 if session.mode=="reading" else 4

func _slot(index:int,total:int)->Rect2:
	var width:=156.0
	var step:=193.0 if session.mode=="reading" else 165.0
	return Rect2(800-(total-1)*step*.5-width*.5+index*step,216,width,234)

func _draw_layout()->void:
	_speaker_portrait(false,Rect2(1309,178,196,294))
	prompt=_message("",Rect2(270,87,1060,96),32)
	_draw_prompt()
	for i in range(session.order.size()):
		laid.append(_card("",_slot(i,_count()),Callable(),"Laid"+str(i),words("已抽的牌","Drawn card")))
	for i in range(session.deck.size()):
		# The original reader fans from the right along a shallow circular arc.
		var t:=float(i)/float(session.deck.size()-1)
		var angle:=lerpf(-.30,.30,t)
		var pos:=Vector2(800+sin(angle)*1720,2170-cos(angle)*1620)-Vector2(49,0)
		var b:=_card("",Rect2(pos,Vector2(98,148)),_pick.bind(i),"Fan"+str(i),words("第 %d 张牌","Card %d")%(i+1))
		b.rotation=angle
		b.visible=not session.used.has(i)
		fan.append(b)
	_focus_available()

func _draw_prompt()->void:
	prompt.text=words("从扇面抽一张牌","Choose a card from the fan")+"   %d / %d"%[session.order.size(),_count()]

func _focus_available()->void:
	for b in fan:
		if is_instance_valid(b) and b.visible:
			b.grab_focus()
			return

func _pick(index:int)->void:
	if busy or session.phase!="drawing" or session.used.has(index):return
	busy=true
	var id:String=session.deck[index]
	var source:=fan[index]
	source.hide()
	session.used.append(index)
	session.order.append(id)
	if session.order.size()==_count():
		session.phase="result"
		session.page=0
	session.orient[id]="reversed" if session.mode=="reading" and session.reversals and rng.randf()<.5 else "upright"
	var target:=_slot(session.order.size()-1,_count())
	var card:=_card("",Rect2(source.position,target.size),Callable(),"Laid"+str(laid.size()),"")
	laid.append(card)
	card.rotation=source.rotation
	card.scale=source.size/target.size
	_draw_prompt()
	cue.emit("letter_lift")
	var travel:=create_tween().set_parallel(true)
	travel.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	travel.tween_property(card,"position",target.position,.32)
	travel.tween_property(card,"scale",Vector2.ONE,.32)
	travel.tween_property(card,"rotation",0,.32)
	await travel.finished
	cue.emit("letter_slide")
	if session.order.size()<_count():
		busy=false
		_focus_available()
		return
	for b in fan:b.hide()
	prompt.text=words("翻开牌面","Turning the cards over")
	for i in range(laid.size()):
		var b:=laid[i]
		var flip:=create_tween()
		flip.tween_property(b,"scale:x",.025,.11)
		await flip.finished
		var face:String=session.order[i]
		b.set("face_index",int(face)-1)
		b.set("caption",_name_for(face))
		b.set("reversed",session.orient[face]=="reversed")
		b.queue_redraw()
		cue.emit("flip")
		flip=create_tween()
		flip.tween_property(b,"scale:x",1,.16)
		await flip.finished
	busy=false
	_render()

func _compose()->Array:
	if session.mode=="story":
		if locale=="zh":return Story.compose(session.order)
		return Words.story(session.order)
	var spread:Array=[]
	for id:String in session.order:
		spread.append({"id":EngineScript.ART_SOURCE[id],"orientation":session.orient[id]})
	var category:=Words.english_context(session.question) if locale=="en" else "AUTO"
	var snapshot:Dictionary=reading_engine.generate(session.question,spread,category)
	if locale=="en":return Words.reading(snapshot,reading_engine)
	return snapshot.segments.map(func(item):return item.text)

func _result()->void:
	if pages.is_empty():pages=_compose()
	var page:int=clampi(session.page,0,pages.size()-1)
	_speaker_portrait(false,Rect2(1320,154,220,330))
	for i in range(session.order.size()):
		var id:String=session.order[i]
		var rect:=_slot(i,_count())
		rect.position.y=106
		rect.size.y=300
		_card(id,rect,_reread_card.bind(i),"Face"+str(i),_name_for(id))
	var paper:=TextureRect.new()
	paper.name="SpokenPaper"
	paper.texture=Art.texture("paper_dialogue.png")
	paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
	paper.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	UI.place(paper,layer,Rect2(224,434,1152,339))
	_message(words("夏透明","Xia Touming"),Rect2(332,442,172,60),23,INK)
	var body:=UI.body(layer,str(pages[page]),Rect2(360,528,875,169),25)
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
		if session.mode=="story":
			UI.paper_action(layer,words("换一下牌序","Rearrange"),Rect2(561,766,218,56),_start_arrange).name="Arrange"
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
	var card_pages:Array=[1,2,4]
	session.page=index+1 if session.mode=="story" else card_pages[index]
	cue.emit("paper")
	_render()

func _gather()->void:
	if busy:return
	cue.emit("letter_slide")
	_reset()
	_render()

func _start_arrange()->void:
	session.phase="arrange"
	swap_from=-1
	_render()

func _arrange()->void:
	_speaker_portrait(false,Rect2(1309,210,196,294))
	_message(words("点选两张小景，交换它们的位置","Choose two scenes to swap their places"),Rect2(250,94,1100,100),31)
	for i in range(4):
		var id:String=session.order[i]
		var rect:=_slot(i,4)
		rect.position.y=300 if swap_from!=i else 279
		var b:=_card(id,rect,_swap.bind(i),"Scene"+str(i),_name_for(id))
		if i==maxi(0,swap_from):b.grab_focus()
	UI.paper_action(layer,words("按这个顺序听","Hear this story"),Rect2(620,658,360,65),_retell).name="Retell"

func _swap(index:int)->void:
	if swap_from<0:
		swap_from=index
		cue.emit("letter_lift")
	else:
		var old:String=session.order[swap_from]
		session.order[swap_from]=session.order[index]
		session.order[index]=old
		swap_from=-1
		cue.emit("letter_slide")
	_render()

func _retell()->void:
	session.page=0
	session.phase="result"
	pages.clear()
	_render()
