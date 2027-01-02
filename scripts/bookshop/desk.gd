extends Control
## The host owns this single modal. Child activities return to their precise source leaf.
signal closed
signal cue(kind:String)
const UI=preload("res://scripts/ui/paper_ui.gd")
const Pile=preload("res://scripts/bookshop/book_pile.gd")
const Print=preload("res://scripts/bookshop/print.gd")
const Binding=preload("res://scripts/bookshop/binding_art.gd")
const Editions=preload("res://scripts/bookshop/editions.gd")
const Library=preload("res://scripts/bookshop/profile.gd")
const Catalogue=preload("res://scripts/bookshop/catalogue.gd")
const BOOKS=Catalogue.BOOKS
const CraftAudio=preload("res://extensions/collage_letter/scripts/audio_manager.gd")
var bench_sound:CraftAudio
var flip_motion:Tween
var turn_pending:=false
const Craft=preload("res://scripts/bookshop/craft.gd")
const Export=preload("res://scripts/bookshop/export.gd")
const INK=Color("49362d")
const RUST=Color("924832")
const GREEN=Color("386052")
const GOLD=Color("fbe1a9")
const GROUPS={"left":["lit","phil","life"],"right":["mystery","comic","daily","fantasy"],"rear":["women","identity","art","peace"],"high":["art","peace","fantasy"],"index":["all","available","indie","orders","wishes","read","loans","unread"]}
var en:=false
var workshop
var initial:="counter"
var lib:=Library.new()
var history:Array[Dictionary]=[]
var route:Dictionary
var canvas:Control
var idle:Timer
var save_draft:Callable
var dirty:=false
var alert:Control
var drag:Dictionary={}
const Lift=preload("res://scripts/bookshop/book_lift.gd")
var lift:Lift
var next_turn:=0
var last_pick:=""
var rng:=RandomNumberGenerator.new()
var timer_active:=false
var seconds:=0.0
var field:Control
var last_text:RichTextLabel
var duration:Label
var draft:Dictionary
var sketch:Control
const Leaf=preload("res://scripts/bookshop/turn_leaf.gd")
var turning:Leaf
var pagination:Dictionary={}
var sound_bed:AudioStreamPlayer

func _ready()->void:
	set_meta("owns_interaction_feedback",true)
	mouse_filter=MOUSE_FILTER_STOP
	rng.randomize()
	# Leave the actual shop visible around both the cover and the open pages.
	var shade:=ColorRect.new()
	shade.color=Color("211917ad")
	UI.place(shade,self,Rect2(0,0,1600,900))
	idle=Timer.new()
	idle.one_shot=true
	idle.timeout.connect(checkpoint_for_quit)
	add_child(idle)
	sound_bed=AudioStreamPlayer.new()
	sound_bed.bus="SolmereAmbience"
	add_child(sound_bed)
	get_window().size_changed.connect(cancel_drag)
	route={"screen":initial}
	draw_page()
	if lib.blocked:notice(L("私人存档无法读取，已保留原文件。","Couldn’t read your library. The original file is intact."),true)
	elif lib.recovered:notice(L("已恢复最近可用的备份。","Recovered the most recent readable backup."))

func L(zh:String,english:String)->String:return english if en else zh
func w(key:String)->String:return Catalogue.WORDS[key][int(en)]

func _process(delta:float)->void:
	if timer_active and route.screen=="reader" and get_window().has_focus():
		seconds+=minf(delta,.2)
		if is_instance_valid(duration):duration.text="%02d ∶ %02d"%[int(seconds/60),int(seconds)%60]

func _notification(what:int)->void:
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:cancel_drag()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:
		cancel_drag()
		if is_inside_tree() and dirty:checkpoint_for_quit()

func finish_lift()->void:
	if lift:
		var motion:=lift
		lift=null
		motion.finish()

func cancel_drag()->void:
	finish_lift()
	finish_turn()
	if drag.has("spine") and is_instance_valid(drag.spine):release_stack(drag.spine,true)
	if drag.has("rail"):show_progress(route.p)
	drag.clear()
	if is_instance_valid(sketch):sketch.cancel()

func _input(event:InputEvent)->void:
	if is_instance_valid(sketch) and (event is InputEventMouseButton or event is InputEventKey) and event.is_pressed():
		_settle_mark()
	if lift and (event is InputEventMouseButton or event is InputEventKey) and event.is_pressed():
		finish_lift()
	if is_instance_valid(workshop):
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			workshop.request_close()
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		request_close()
		return
	if drag.has("rail") and (event is InputEventMouse or event is InputEventKey):
		get_viewport().set_input_as_handled()
		if event is InputEventMouseMotion:
			show_progress(progress_at(event.position))
		elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
			var destination:=progress_at(event.position)
			cancel_drag()
			if not event.canceled and destination>=0 and destination!=route.p:
				jump(route.pages[destination].anchor)
		return
	if drag.has("side") and event is InputEventMouseMotion:
		var pull:Vector2=get_global_transform().affine_inverse()*event.position-drag.start
		var distance:float=-pull.x*drag.edge
		if pull.length()>=14.:drag.moved=true
		if distance>8. and not turning:prepare_turn(drag.side)
		if turning:turning.follow(distance,pull.y)
		get_viewport().set_input_as_handled()
		return
	if route.screen=="reader" and not route.has("focused_leaf") and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if not event.canceled and drag.is_empty():turn(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
		get_viewport().set_input_as_handled()
		return
	if turning and drag.is_empty() and event is InputEventMouseButton and event.pressed:
		finish_turn()
	if event is InputEventKey and event.pressed:
		var focus:=get_viewport().gui_get_focus_owner()
		if event.is_command_or_control_pressed() and event.keycode==KEY_S:
			if route.screen=="craft" and not lib.data.bookmarks.has(route.key):dirty=true
			if checkpoint_for_quit():
				notice(w("common.saved"))
				if route.screen=="craft":cue.emit("letter_slot")
			get_viewport().set_input_as_handled()
			return
		if focus is LineEdit or focus is TextEdit:return
		if route.screen=="craft" and event.is_command_or_control_pressed() and event.keycode==KEY_Z:
			sketch.undo(event.shift_pressed)
			get_viewport().set_input_as_handled()
		if route.screen=="reader" and event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_PAGEUP,KEY_PAGEDOWN]:
			var step:=1 if event.keycode in [KEY_RIGHT,KEY_PAGEDOWN] else -1
			if event.keycode in [KEY_LEFT,KEY_RIGHT]:step*=reading_direction()
			if drag.is_empty():turn(step)
			get_viewport().set_input_as_handled()
	if drag.has("spine") and event is InputEventMouseMotion:
		var pull:Vector2=get_global_transform().affine_inverse()*event.position-drag.start
		if pull.length()>=14.:drag.moved=true
		var offset:Vector2=drag.offset+pull
		# Follow the hand, with resistance beyond the edge of the open register.
		var left:float=maxf(-142.,106.-drag.spine.rest.x)
		drag.spine.extract(Vector2(clampf(offset.x,left,145.),clampf(offset.y,-12.,88.)),true)
		pull_prompt(pull,drag.moved)
		if not lib.data.settings.get("reduce",false):
			var drop:=minf(drag.spine.size.y-2.,maxf(0.,offset.y-10.)*.74)
			for copy in canvas.get_children():
				if copy is Pile and copy.rest.y<drag.spine.rest.y:copy.extract(Vector2(0,drop),true)
		return
	if not drag.is_empty() and event is InputEventMouseButton and not event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		var d:=drag
		drag={}
		var pos:Vector2=get_global_transform().affine_inverse()*event.position
		if event.canceled or not Rect2(Vector2.ZERO,size).has_point(pos):
			if d.has("spine"):release_stack(d.spine)
			if d.has("side"):return_leaf()
			return
		var delta:Vector2=pos-d.start
		if d.has("side"):
			if (not d.moved and delta.length()<14) or delta.x*d.edge < -210:turn(d.side)
			else:return_leaf()
		elif (not d.moved and delta.length()<14) or pulled_clear(delta):
			inspect(d.id)
		else:release_stack(d.spine)

func request_close()->void:
	finish_lift()
	if route.erase("focused_leaf"):
		route.erase("enlarged")
		draw_page()
		return
	if is_instance_valid(workshop):workshop.request_close();return
	if not drag.is_empty():
		cancel_drag()
		return
	if is_instance_valid(sketch) and sketch.cancel():return
	if not checkpoint_for_quit():return
	if history.is_empty():
		closed.emit()
		return
	var previous:Control
	var id:String=route.get("id","")
	if route.screen=="inspect" and history.back().screen=="indie" and not route.get("back",false) and animate_copy(id):
		previous=hold_canvas()
	route=history.pop_back()
	draw_page()
	# A note can open a second reader, even at a different place in this book.
	# Only restore Resume once the original spread is actually visible again.
	if route.screen=="reader" and (lib.last_for("en" if en else "zh")!=route.id or saved_place(route.id)!=route.anchor):
		ok(lib.remember(route.id,route.anchor))
	if previous:move_copy(previous,id,true)

func changed()->void:
	dirty=true
	idle.start(.55)

func checkpoint_for_quit()->bool:
	if is_instance_valid(workshop):return workshop.checkpoint_for_quit()
	# A quit can be interrupted. Discard the preview and any late release,
	# but keep a turn that was accepted before the checkpoint.
	if turning or drag.has("side") or drag.has("rail"):cancel_drag()
	if not dirty:return true
	if not save_draft.is_valid() or not save_draft.call():
		notice(w("common.save_error"),true)
		return false
	dirty=false
	idle.stop()
	return true

func ok(success:bool,kind:="")->bool:
	if not success:
		notice(w("common.save_error"),true)
		return false
	if kind!="":cue.emit(kind)
	return true

func go(screen:String,args:Dictionary={})->void:
	if not checkpoint_for_quit():return
	if screen=="mail":
		if is_instance_valid(workshop):return
		var key:String=args.get("key",Library.uid())
		workshop=preload("res://modules/letter_office/workshop_host.gd").new()
		workshop.name="CreativeWorkshop"
		workshop.book_data=args.duplicate(true)
		workshop.bookmarks=lib.data.bookmarks.duplicate(true)
		workshop.save_parcel=func(parcel:Dictionary):return lib.store("outbox",key,parcel)
		UI.place(workshop,self,Rect2(0,0,1600,900))
		workshop.closed.connect(func():
			remove_child(workshop);workshop.queue_free();workshop=null
			draw_page())
		workshop.open("bookshop","en" if en else "zh",1)
		return
	history.append(route)
	route=args.duplicate(true)
	route.screen=screen
	draw_page()

func redraw()->void:
	if checkpoint_for_quit():draw_page()

func notice(msg:String,sticky:=false)->void:
	if is_instance_valid(alert):alert.queue_free()
	alert=UI.paper_leaf(self,Rect2(335,793,930,83))
	var line:=UI.label(alert,msg,Rect2(22,5,883,72),18,RUST)
	line.clip_text=true
	line.size=Vector2(883,72)
	line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	if sticky:
		line.size.x=782
		UI.paper_close(alert,Rect2(849,19,46,42),alert.queue_free)
	else:alert.create_tween().tween_callback(alert.queue_free).set_delay(2.5)

func art(tex:Texture2D,r:Rect2,parent:Control=null)->TextureRect:
	var pic:=UI.texture(parent if parent!=null else canvas,"",r)
	pic.texture=tex
	pic.stretch_mode=TextureRect.STRETCH_SCALE
	pic.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return pic

func label(s:String,r:Rect2,pt:=23,col:=INK,center:=false)->Label:
	var l:=UI.label(canvas,s,r,pt,col)
	l.clip_text=true
	l.size=r.size
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	if center:l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	return l

func action(id:String,s:String,r:Rect2,fn:Callable,tab:=false)->Button:
	var b:=Button.new()
	b.name=id
	b.text=s
	b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	b.clip_text=true
	b.set_meta("owns_interaction_feedback",true)
	if tab:Print.tab(b)
	else:
		for style in ["normal","pressed","hover","disabled"]:b.add_theme_stylebox_override(style,StyleBoxEmpty.new())
		b.add_theme_stylebox_override("focus",UI.ink_focus())
		for state in ["font_color","font_focus_color","font_pressed_color"]:b.add_theme_color_override(state,GREEN)
		b.add_theme_color_override("font_hover_color",RUST)
	b.add_theme_font_size_override("font_size",21)
	UI.place(b,canvas,r)
	b.pressed.connect(fn)
	return b

func row(id:String,s:String,y:int,fn:Callable,right:=false)->Button:
	var b:=action(id,s,Rect2(883 if right else 267,y,462,47),fn)
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	Print.dress_row(b,id)
	if canvas.has_node("ShopRegister"):
		b.add_theme_font_override("font",Editions.FACE)
		b.add_theme_font_size_override("font_size",22)
	var pt:=b.get_theme_font_size("font_size")
	while pt>13 and b.get_theme_font("font").get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>386:pt-=1
	b.add_theme_font_size_override("font_size",pt)
	return b

func head(a:String,b:="")->void:
	var book:=canvas.get_node_or_null("ShopRegister") as Binding
	if book==null:
		label(a,Rect2(268,122,457,78),27,RUST)
		if b!="":label(b,Rect2(882,122,465,78),25,RUST)
		return
	for j in 2:
		var copy:=a if j==0 else b
		if copy.is_empty():continue
		var x:=480+640*j
		var heading:=caption(copy,Rect2(x-242,maxi(94,book.top+36),484,76),33,book.accent)
		if route.screen in ["craft","dedication","box","binding"]:
			heading.add_theme_font_override("font",UI.ACTION_FONT)
			var pt:=32
			while pt>16 and UI.ACTION_FONT.get_string_size(copy,HORIZONTAL_ALIGNMENT_CENTER,-1,pt).x>476:pt-=1
			heading.add_theme_font_size_override("font_size",pt)

func input(id:String,r:Rect2,value:String,placeholder:String,multi:=false)->Control:
	var box:Control=TextEdit.new() if multi else LineEdit.new()
	box.name=id
	box.text=value
	box.placeholder_text=placeholder
	box.add_theme_font_size_override("font_size",22)
	if multi:box.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	# These fields are written directly on paper, including loans and the
	# back of a reading slip. Preserve a visible caret and keyboard focus.
	var ruled:=StyleBoxFlat.new()
	ruled.bg_color=Color("fff9e834")
	ruled.border_color=Color("8762448b")
	ruled.border_width_bottom=0 if multi else 2
	ruled.content_margin_left=9
	ruled.content_margin_right=9
	box.add_theme_stylebox_override("normal",ruled)
	box.add_theme_stylebox_override("focus",UI.ink_focus(Color("ffe5b320")))
	box.add_theme_color_override("font_color",INK)
	box.add_theme_color_override("font_placeholder_color",Color("85654d"))
	box.add_theme_color_override("caret_color",RUST)
	box.add_theme_color_override("selection_color",Color("ac835956"))
	UI.place(box,canvas,r)
	return box

func reading_direction()->int:
	if str(route.id).begins_with("S"):return 1
	return -1 if Editions.edition(edition_key(route.id)).get("rtl",false) else 1

func turn_target(id:String,side:int)->void:
	var edge:=side*reading_direction()
	var b:=action(id,"◀" if edge<0 else "▶",Rect2(207 if edge<0 else 1288,728,105,66),turn.bind(side))
	b.accessibility_name=L("上一页","Previous page") if side<0 else L("下一页","Next page")
	b.tooltip_text=b.accessibility_name
	b.gui_input.connect(func(e:InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			drag={"start":b.position+e.position,"side":side,"edge":edge,"moved":false}
			b.accept_event())

func draw_page()->void:
	if is_instance_valid(sketch):_settle_mark()
	cancel_drag()
	if is_instance_valid(canvas):
		remove_child(canvas)
		canvas.queue_free()
	if is_instance_valid(alert):alert.queue_free()
	save_draft=Callable()
	field=null
	sketch=null
	duration=null
	last_text=null
	build_canvas()

func build_canvas()->void:
	canvas=Control.new()
	UI.place(canvas,self,Rect2(0,0,1600,900))
	var screen:String=route.screen
	if screen!="reader":sound_bed.stop()
	if screen not in ["card","blind","slip","inspect"]:
		var volume_art:=Binding.new()
		if screen in ["reader","sections"]:
			var id:String=route.id
			var year:=int(Editions.edition(edition_key(id)).get("year",0))
			volume_art.bind(id,volume(id).title,year,lib.data.settings.get("simple",false),en)
		else:volume_art.register_book(screen)
		UI.place(volume_art,canvas,Rect2(0,0,1600,900))
		volume_art.apply_stock(volume_art,int(route.get("p",route.get("topic",0))),false)
	var close:=action("CloseLeaf","",Rect2(1444,64,69,66),request_close,true)
	close.accessibility_name=w("common.close")
	Print.icon(close,"x",Rect2(14,11,41,41),INK)
	match screen:
		"guide":preload("res://scripts/bookshop/guide.gd").draw(self)
		"counter":counter()
		"display":display()
		"index","left","right","rear","high":browse()
		"indie":spines()
		"inspect":inspect_page()
		"reader":reader()
		"tools":tools()
		"sections":section_list()
		"note","rec":compose()
		"card":card()
		"blind":blind()
		"slip":slip()
		"list":items()
		"box":box()
		"craft":craft()
		"dedication":dedication()
		"writing":writing()
		"preview":preview()
		"formats":formats()
		"themes":themes()
		"binding":bind_pages()
		"remove":confirm_remove()

func counter()->void:
	head(w("shop.title"),w("shop.personal"))
	label(w("shop.preface"),Rect2(270,217,442,121),21)
	row("OpenGuide",L("书店导览","Shop guide"),352,go.bind("guide"))
	for j in 5:
		var k:String=["shop.index","shop.orders","shop.workshop","write.new","shop.mail"][j]
		var screen:String=["index","index","box","writing","list"][j]
		var args:Dictionary=[{},{"group":"orders"},{},{},{"table":"outbox"}][j]
		row("Desk"+str(j),w(k),415+j*52,go.bind(screen,args))
	for j in 6:
		var k:String=["personal.shelf","personal.notes","personal.bookmarks","personal.works","loan.history","shop.101"][j]
		var table:String=["loans","marks","bookmarks","works","history","101"][j]
		row("My"+str(j),w(k),238+55*j,personal.bind(table),true)
	row("ReadingList",L("想读","Reading list"),568,go.bind("index",{"group":"wishes"}),true)
	var recent:=lib.last_for("en" if en else "zh")
	if BOOKS.has(recent) and can_read(recent) and not saved_place(recent).is_empty():
		row("Resume",w("book.resume")+"   ·   "+volume(recent).title,623,read_book.bind(recent),true)
	var level:float=lib.data.settings.get("cat",.7)
	row("CatVolume",L("猫咪音量","Cat volume")+"   %d%%"%roundi(level*100),678 if canvas.has_node("Resume") else 623,func():
		if ok(lib.store("settings","cat",0.0 if level>=1 else minf(1,level+.25))):draw_page())

func byline(book:Dictionary)->String:
	return book.get("author_en",book.author) if en else book.author

func display()->void:
	head(w("rec.npc"),w("shop.indie"))
	label(L("《理想国》里，格劳孔嫌苏格拉底给城邦安排的伙食太简陋，说那是给猪吃的。两本书就这样摆到了一起。","Glaucon objects to the plain meals in Socrates’ city. Is this a city of pigs? That’s how these two books became neighbours."),Rect2(268,223,448,143),20)
	row("Plato",L("理想国    ·    柏拉图","The Republic   ·   Plato"),371,inspect.bind("011"))
	row("Hogs",L("养猪致富    ·    鲍尔索克斯","Raising Hogs for Profit   ·   Bowersox"),434,inspect.bind("079"))
	row("Blind",w("blind.title"),536,go.bind("blind"))
	row("Mood",w("book.mood"),602,go.bind("themes"))
	row("Press",L("小镇印本   ·   %d 册","Solmere editions   ·   %d")%Pile.ORDER.size(),241,go.bind("indie"),true)
	row("Classic",volume("S06").title,315,inspect.bind("S06"),true)
	label(SLIPS["S06"][int(en)].replace("\n",""),Rect2(883,360,440,156),20)
	row("Picks",w("shop.readers"),524,go.bind("list",{"table":"recommendations"}),true)
	row("Zine",w("shop.voices"),584,go.bind("writing",{"zine":true}),true)
	row("All",w("shop.index"),644,go.bind("index"),true)

func personal(table:String)->void:
	if table=="loans":go("index",{"group":"loans"})
	elif table=="101":go("writing",{"key":"101"})
	else:go("list",{"table":table})

# Each shelf can offer a second title in either language, even after a withdrawal.
const MOODS:={
	"laugh":["S01","S02","S04","S06"],
	"think":["S06","S03","015","011"],
	"miss":["S10","025","096","003"],
	"short":["S01","S02","S03","S04","S10"],
	"other":["003","S10","025","040"],
	"art":["096","S03","010","S10"],
	"life":["S10","015","096","016"],
	"odd":["S01","S03","S04"],
	"random":["S06","S03","S01","S02","S04","S10"]
}

func themes()->void:
	head(w("book.mood"),L("小镇书店","Solmere"))
	for j in MOODS.size():
		var key:String=MOODS.keys()[j]
		row("Mood"+str(j),w("mood."+key),235+(j%5)*82,pick.bind(MOODS[key]),j>=5)

func pick(pool:Array)->void:
	var options:=pool.filter(func(id):return id!=last_pick and can_read(id))
	if options.is_empty():return
	last_pick=options[rng.randi_range(0,options.size()-1)]
	inspect(last_pick)


func browse()->void:
	var groups:Array=GROUPS[route.screen]
	var category:String=route.get("group",groups[0])
	var names:={"available":L("现在就能读","Available to read"),"all":w("shop.index"),"orders":w("shop.orders"),"wishes":L("想读","Reading list"),"read":L("翻过的书","Previously opened"),"loans":w("personal.shelf"),"unread":L("还没翻过","Unopened")}
	names["shelf"]=L("这排书架上的书","On this shelf")
	var query:String=route.get("q","")
	head(w("shop.title"),names.get(category,w("cat."+category) if not names.has(category) else ""))
	var q:=input("Query",Rect2(246,199,469,55),query,w("book.search"))
	var field_style:=StyleBoxFlat.new()
	field_style.bg_color=Color("fff5db8a")
	field_style.content_margin_left=51
	field_style.border_width_bottom=2
	field_style.border_color=GREEN
	q.add_theme_stylebox_override("normal",field_style)
	var focus_style:=field_style.duplicate() as StyleBoxFlat
	focus_style.border_color=RUST
	q.add_theme_stylebox_override("focus",focus_style)
	q.add_theme_color_override("font_color",INK)
	q.add_theme_color_override("font_placeholder_color",Color("6c6250"))
	q.add_theme_color_override("caret_color",RUST)
	q.add_theme_font_override("font",Editions.FACE)
	Print.icon(q,"search",Rect2(11,13,29,29),GREEN)
	q.text_submitted.connect(search)
	action("Search",L("查找","Search"),Rect2(252,259,190,50),func():search(q.text))
	action("Reset",w("book.clear"),Rect2(451,259,260,50),clear_filters)
	for j in groups.size():
		var k:String=groups[j]
		var title:String=names[k] if names.has(k) else w("cat."+k)
		var category_button:=row("Group"+k,("•  " if category==k else "    ")+title,325+j*51,switch_group.bind(k))
		if category==k:
			category_button.add_theme_color_override("font_color",RUST)
			Print.card(category_button,Rect2(-18,4,5,36),RUST,1)
	if route.screen!="index":
		if query.is_empty():
			row("ToIndex",w("shop.index"),560,go.bind("index"))
		else:
			row("ToIndex",L("在索引册里找","Search all books"),560,go.bind("index",{"q":query}))
		row("ToPress",w("shop.indie"),616,go.bind("indie"))
	var ids:Array=[]
	for id:String in BOOKS:
		var book:Dictionary=volume(id)
		var is_open:=can_read(id)
		var matches:bool=category==book.category or category=="all"
		match category:
			"shelf":matches=book.category in groups
			"available":matches=is_open
			"orders":matches=not is_open
			"read":matches=is_open and not saved_place(id).is_empty()
			"unread":matches=is_open and saved_place(id).is_empty()
			"loans","wishes":matches=lib.data[category].has(id)
		if not matches:continue
		if query.is_empty():
			ids.append(id)
			continue
		var terms:String=" ".join([id,BOOKS[id].title,BOOKS[id].author,labels[id].title,labels[id].author,book.title,book.author,book.get("alias",""),w("cat."+book.category),language_line(id) if is_open else ""])
		if terms.containsn(query):ids.append(id)
	if category=="all" and query.is_empty():ids=ids.slice(172)+ids.slice(0,172)
	if ids.is_empty():
		var message:=w("common.empty")
		if not query.is_empty():
			if category=="all":
				message=w("book.no_results")
			elif route.screen=="index":
				message=L("这份书单里没找到。","No matches in this list.")
				row("SearchAll",L("查全部书目","Search all books"),397,switch_group.bind("all"),true)
			else:
				message=L("这里没找到。试试左页的索引册。","No matches here. Try searching the whole shop.")
		label(message,Rect2(885,240,446,150))
	var start:=paginate(ids.size(),6)
	for j in mini(6,ids.size()-start):
		var id:String=ids[start+j]
		var book:Dictionary=volume(id)
		var entry:=action("Entry"+id,"",Rect2(867,185+j*82,510,78),read_book.bind(id) if category=="loans" and can_read(id) else inspect.bind(id))
		entry.accessibility_name=book.title
		entry.tooltip_text=book.title
		if not book.review.is_empty():
			entry.tooltip_text+="\n"+book.review
			entry.accessibility_description=book.review
		var hover:=StyleBoxFlat.new()
		hover.bg_color=Color("975b301a")
		entry.add_theme_stylebox_override("hover",hover)
		entry.add_theme_stylebox_override("pressed",hover)
		var thumb:=Control.new()
		thumb.name="CoverThumbnail"
		thumb.mouse_filter=MOUSE_FILTER_IGNORE
		thumb.mouse_behavior_recursive=Control.MOUSE_BEHAVIOR_DISABLED
		UI.place(thumb,entry,Rect2(3,7,49,62))
		if id.begins_with("S"):
			var n:=int(id.right(2))
			var bounds:=Print.Jacket.frame(n).size
			Print.sample(thumb,n,book.title,byline(book),en,minf(48./bounds.x,60./bounds.y))
		else:
			var small:=Binding.Jacket.new()
			small.mouse_filter=MOUSE_FILTER_IGNORE
			# Same cover and plate as the copy on the reading table.
			UI.place(small,thumb,Rect2(0,0,510,710))
			small.set_type(book.merged({"id":id}),en,0,"",false)
			small.scale*=.079
			small.position=thumb.size*.5-small.pivot_offset-(small.size*.5-small.pivot_offset)*small.scale
		var title:=Print.print_on(entry,book.title,Rect2(67,1,426,42),23,GREEN,false)
		var credit:=byline(book)+"   ·   "+(language_line(id) if can_read(id) else w("shop.orders"))
		var author:=Print.print_on(entry,credit,Rect2(68,41,420,32),17,INK,false)
		for line:Label in [title,author]:
			line.add_theme_font_override("font",Editions.FACE)
			line.autowrap_mode=TextServer.AUTOWRAP_OFF
			line.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			line.mouse_filter=MOUSE_FILTER_IGNORE
		Print.icon(entry,"chevron-right",Rect2(489,28,19,19),RUST)

func paginate(count:int,per:int)->int:
	var pages:=maxi(1,ceili(count/float(per)))
	var p:=clampi(route.get("p",0),0,pages-1)
	route.p=p
	if pages>1:
		if p>0:action("Earlier","◀",Rect2(880,682,75,58),page.bind(p-1))
		label("%d   /   %d"%[p+1,pages],Rect2(993,687,220,45),20,INK,true)
		if p+1<pages:action("Later","▶",Rect2(1260,682,74,58),page.bind(p+1))
	return p*per

func page(p:int)->void:
	route.p=p
	cue.emit("journal_turn")
	draw_page()

func switch_group(k:String)->void:
	route.group=k
	route.p=0
	draw_page()

func clear_filters()->void:
	route.erase("q")
	route.erase("group")
	route.p=0
	draw_page()

func search(s:String)->void:
	var term:=s.strip_edges()
	if term.begins_with("《") and term.ends_with("》"):
		term=term.substr(1,term.length()-2).strip_edges()
	route.q=term
	# A shelf opens on its first category. Typing a title should search
	# the entire shelf. The index keeps explicit filters such as On loan.
	if route.screen!="index":
		if term.is_empty():route.erase("group")
		else:route.group="shelf"
	route.p=0
	draw_page()

func spines()->void:
	head(w("shop.indie"),L("小镇印本","Solmere editions"))
	if not lib.data.seen.get("shelf_pull",false) or route.get("practice",false):
		caption(w("hint.pull"),Rect2(241,204,477,58),23,INK).name="PullHint"
	var count:=Pile.ORDER.size()
	var y:=342.
	var above:Control
	var first:=canvas.get_child_count()
	for j in count:
		var n:int=Pile.ORDER[j]
		var id:="S%02d"%n
		var spine:=Pile.new()
		var copy:=volume(id)
		spine.bind_copy(n,copy.title,byline(copy),en,y,j,j==count-1)
		canvas.add_child(spine)
		# Upper copies occlude the back edges below, including for pointer picking.
		canvas.move_child(spine,first)
		if j>0:
			above.focus_neighbor_bottom=above.get_path_to(spine)
			spine.focus_neighbor_top=spine.get_path_to(above)
			above.focus_next=above.get_path_to(spine)
			spine.focus_previous=spine.get_path_to(above)
		above=spine
		y+=spine.size.y-2
		spine.pressed.connect(inspect.bind(id))
		spine.mouse_entered.connect(preview_copy.bind(spine,id))
		spine.focus_entered.connect(preview_copy.bind(spine,id))
		spine.mouse_exited.connect(return_copy.bind(spine))
		spine.focus_exited.connect(return_copy.bind(spine))
		spine.gui_input.connect(func(e:InputEvent):
			if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
				press_sample(id)
				drag={"id":id,"moved":false,"start":spine.get_transform()*e.position,"spine":spine,"offset":spine.position-spine.rest}
				spine.accept_event())
	var index:=row("Catalogue",w("shop.index"),614,go.bind("index"),true)
	row("OpenGuide",L("书店导览","Shop guide"),676,go.bind("guide",{"topic":8}),true)
	above.focus_next=above.get_path_to(index)
	index.focus_previous=index.get_path_to(above)
	press_sample(route.get("sample","S%02d"%Pile.ORDER[0]))

func pulled_clear(delta:Vector2)->bool:
	return (delta.y>35 and absf(delta.x)<150) or (absf(delta.x)>42 and absf(delta.y)<90)

func pull_prompt(delta:Vector2,moved:=false)->void:
	var tip:=canvas.get_node_or_null("PullHint") as Label
	if not tip:return
	var text:=w("hint.pull")
	var clear:=pulled_clear(delta)
	if clear:text=L("松手，看看封面。","Let go to see the cover.")
	elif delta.length()>=14:text=L("再往下拉一点。","Pull down a little farther.")
	elif moved:text=L("松手放回去。","Let go to put it back.")
	if tip.text==text:return
	tip.text=text
	tip.add_theme_color_override("font_color",RUST if clear else INK)

func release_stack(spine:Pile,instant:=false)->void:
	pull_prompt(Vector2.ZERO)
	for copy in canvas.get_children():
		if copy is Pile and copy.rest.y<=spine.rest.y:copy.extract(Vector2.ZERO,instant)

func preview_copy(spine:Pile,id:String)->void:
	if not drag.is_empty():return
	if lift:finish_lift()
	if not lib.data.settings.get("reduce",false):spine.extract(Vector2(-13,4))
	press_sample(id)

func return_copy(spine:Pile)->void:
	if drag.is_empty() and not lift:spine.extract(Vector2.ZERO)

func press_sample(id:String)->void:
	if route.screen!="indie":return
	route.sample=id
	var old:=canvas.get_node_or_null("PressProof")
	if old:
		if old.get_meta("id")==id:return
		canvas.remove_child(old)
		old.queue_free()
	var n:=int(id.right(2))
	var book:=volume(id)
	var extent:=Print.Jacket.frame(n).size*.51
	var sample:=action("PressProof","",Rect2(Vector2(1118,395)-extent*.5,extent),inspect.bind(id))
	sample.set_meta("id",id)
	sample.accessibility_name=book.title
	sample.pivot_offset=sample.size*.5
	sample.rotation=.037 if n%2 else -.046
	Print.sample(sample,n,book.title,byline(book),en,.51)

func animate_copy(id:String)->bool:
	return Pile.ORDER.has(int(id.right(2))) and id.begins_with("S") and not lib.data.settings.get("reduce",false)

func hold_canvas()->Control:
	var old:=canvas
	old.mouse_behavior_recursive=Control.MOUSE_BEHAVIOR_DISABLED
	old.focus_behavior_recursive=Control.FOCUS_BEHAVIOR_DISABLED
	canvas=null
	return old

func move_copy(previous:Control,id:String,reverse:bool)->void:
	var stack:=canvas if reverse else previous
	var view:=previous if reverse else canvas
	var book:=volume(id)
	var copy:Pile=stack.get_node("Spine"+id)
	lift=Lift.new()
	add_child(lift)
	lift.begin(stack,view,copy,book.title,byline(book),en,reverse,finish_lift)

func inspect(id:String)->void:
	if not BOOKS.has(id):return
	finish_lift()
	var previous:Control
	if route.screen=="indie":
		route.sample=id
		route.erase("practice")
		if not lib.data.seen.get("shelf_pull",false):lib.store("seen","shelf_pull",true)
		if animate_copy(id):previous=hold_canvas()
	cue.emit("letter_lift")
	go("inspect",{"id":id})
	if previous:move_copy(previous,id,false)

func flip_cover()->void:
	# Turn the actual board, without stretching the surrounding action tabs.
	var paper:=canvas.get_node_or_null("PressJacket") as Control
	var use_motion:bool=is_instance_valid(paper) and not lib.data.settings.get("reduce",false)
	var old:Control
	if use_motion:
		old=paper
		old.pivot_offset=old.size*.5
		old.reparent(self)
		old.scale=Vector2.ONE
	route.back=not route.get("back",false)
	cue.emit("journal_cover")
	draw_page()
	if use_motion:
		old.name="TurningJacket"
		old.reparent(canvas)
		var next:=canvas.get_node("PressJacket") as Control
		next.pivot_offset=next.size*.5
		next.scale.x=.01
		var motion:=canvas.create_tween().set_trans(Tween.TRANS_SINE)
		motion.tween_property(old,"scale:x",.02,.085).set_ease(Tween.EASE_IN)
		motion.tween_callback(old.queue_free)
		motion.tween_property(next,"scale:x",1.,.13).set_ease(Tween.EASE_OUT)

func inspect_page()->void:
	var id:String=route.id
	var book:Dictionary=volume(id)
	var local:=id.begins_with("S")
	var sold:=not can_read(id)
	var back:bool=route.get("back",false)
	if local:
		var blurb:=L("本书特别适合没有读完本书的人推荐。","Especially recommended by those who haven’t finished it.") if id=="S06" else str(book.body.split("\n")[0])
		Print.cover(canvas,int(id.right(2)),book.title,byline(book),blurb if back else "",en)
	else:
		Print.edition_cover(canvas,book.merged({"id":id}),en,int(Editions.edition(edition_key(id)).get("year",0)),language_line(id) if not sold else "",sold)
	var right_edge:=Print.Jacket.frame(int(id.right(2))).end.x if local else 1050.
	if not local:
		var front:=canvas.get_node("EditionJacket") as Control
		right_edge=front.position.x+front.pivot_offset.x+(front.size.x-front.pivot_offset.x)*front.scale.x
	var tabs:=[]
	if sold:
		if lib.data.loans.has(id):tabs.append(["Borrow",w("loan.return"),"id",borrow.bind(id)])
		tabs.append(["Wish",L("移出想读","Remove from list") if lib.data.wishes.has(id) else w("book.wishlist"),"bookmark",wish.bind(id)])
	else:
		var open:=action("ReadSolmereEdition","",Rect2(540,60,510,710),read_book.bind(id))
		if local:
			var bounds:=Print.Jacket.frame(int(id.right(2)))
			open.position=bounds.position
			open.size=bounds.size
		else:
			var cover:Control=canvas.get_node("EditionJacket")
			open.position=cover.position+cover.pivot_offset*(Vector2.ONE-cover.scale)
			open.size=cover.size*cover.scale
		open.tooltip_text=w("book.open" if saved_place(id).is_empty() else "book.resume")
		open.accessibility_name=open.tooltip_text
		tabs.append(["ReadTab",open.tooltip_text,"book",read_book.bind(id)])
		tabs.append(["Borrow",w("loan.return" if lib.data.loans.has(id) else "loan.borrow"),"id",borrow.bind(id)])
		if local:tabs.append(["FlipCover",w("book.cover" if back else "book.backcover"),"refresh",flip_cover])
		if SLIPS.has(id) and int(lib.data.blind.get(id,0))==3:
			tabs.insert(1,["KeepSlip",w("rec.npc"),"mail-opened",open_slip.bind(id)])
	if id=="090":
		tabs.append(["AliceSlip",L("手稿题赠","Dedication slip"),"quote",go.bind("dedication")])
	tabs.append(["Recommend",w("rec.new"),"quote",go.bind("rec",{"id":id})])
	tabs.append(["PutBack",w("book.return"),"books",request_close])
	for j in tabs.size():
		var a:Array=tabs[j]
		var slip:=action(a[0],"",Rect2(right_edge+12.,(143 if tabs.size()>5 else 180)+99*j,300,72),a[3])
		slip.accessibility_name=a[1]
		Print.tab(slip,[Color("eeb887"),Color("c7d5ad"),Color("f8e3b6"),Color("e1c4ac"),Color("e7dfc7"),Color("f2e0b9")][j])
		Print.icon(slip,a[2],Rect2(23,17,36,36),GREEN)
		var caption_line:=Print.print_on(slip,a[1],Rect2(64,3,216,65),19,INK,false)
		caption_line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		caption_line.mouse_filter=MOUSE_FILTER_IGNORE
		var size_pt:=19
		var font:=caption_line.get_theme_font("font")
		while size_pt>15 and font.get_multiline_string_size(a[1],HORIZONTAL_ALIGNMENT_LEFT,210,size_pt).y>60:
			size_pt-=1
		caption_line.add_theme_font_size_override("font_size",size_pt)
		# Keep the hit area still. Only the print lifts under the pointer.
		slip.mouse_entered.connect(_lift_mark.bind(caption_line,0.))
		slip.mouse_exited.connect(_lift_mark.bind(caption_line,3.))

# Keep the shared work id for loans. Text positions belong to a language-specific edition.
static var labels:Dictionary={}
func volume(id:String)->Dictionary:
	if labels.is_empty():
		labels=JSON.parse_string(FileAccess.get_file_as_string(Editions.DIR+"locales.json"))
	var local:Dictionary=labels[id]
	var item:Dictionary=BOOKS[id].duplicate()
	if en:
		# The CJK serif sets a curly apostrophe a full em wide.
		item.title=local.title.replace("’","'") if not id.begins_with("S") else local.title
		item.author=local.author
		item.review=local.get("review","")
		if id.begins_with("S"):
			item.body=local.body
			item.edition="en-1"
			item.sha256=local.sha256
	else:
		item.title=local.get("zh_title",item.title)
		item.author=local.get("zh_author",item.author)
		if item.has("body"):item.body=item.body.replace("Solmere","小镇")
	return item

func edition_key(id:String)->String:
	if id.begins_with("S"):return id+"-en" if en else id
	return id+"-zh" if not en and Editions.translated(id) else id

func can_read(id:String)->bool:
	if not Library.readable(id):return false
	if id.begins_with("S"):
		var item:=volume(id)
		return not en or item.body.sha256_text()==item.sha256
	var binding:=edition_key(id)
	return Editions.available(binding) and Editions.edition(binding).lang==("en" if en else "zh")

func language_line(id:String)->String:
	if id.begins_with("S"):return L("小镇印本","Solmere Press")
	if not en and Editions.translated(id):
		var cn:=Editions.edition(id+"-zh")
		return (cn.translator+"译 · " if cn.translator!="" else "")+cn.scope
	if id=="008":return L("传世四卷本","Four-volume edition")
	if id in ["074","077","083"]:return L("文字本","Text edition")
	return L("全文","Full text")

func wish(id:String)->void:
	if ok(lib.store("wishes",id,null if lib.data.wishes.has(id) else true),"paper"):draw_page()

func borrow(id:String)->void:
	if lib.data.card.is_empty():go("card",{"id":id})
	else:register(id,lib.data.card)

func register(id:String,nick:String)->void:
	if nick.strip_edges().is_empty():
		notice(w("loan.name"))
		return
	var take:bool=not lib.data.loans.has(id)
	if ok(lib.loan(id,nick,take),"stamp"):
		if route.screen=="card":request_close()
		else:draw_page()
		notice(w("loan.done" if take else "loan.returned"))

func card()->void:
	var base:=Print.stock_leaf(canvas,Rect2(344,179,912,530))
	base.name="BorrowersCard"
	Print.print_on(base,w("loan.card"),Rect2(64,67,416,54),29,GREEN,false)
	Print.print_on(base,L("小镇书店","SOLMERE     /     LIBRARY"),Rect2(509,67,348,54),18,GREEN)
	label(w("loan.name"),Rect2(408,322,340,49),21,RUST)
	var nick:=input("Nickname",Rect2(403,381,472,66),L("安妮","Anne"),L("安妮","Anne"))
	nick.max_length=40
	var book_line:=label(volume(route.id).title,Rect2(408,477,525,105),26)
	book_line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	book_line.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	label(w("loan.free"),Rect2(408,611,426,60),21,GREEN)
	var stamp:=action("Stamp","",Rect2(965,340,206,222),func():register(route.id,nick.text))
	stamp.accessibility_name=w("loan.stamp")
	art(preload("res://modules/letter_office/wax_stamp.png"),Rect2(67,0,72,130),stamp).mouse_filter=MOUSE_FILTER_IGNORE
	Print.print_on(stamp,w("loan.stamp"),Rect2(0,132,206,65),21,RUST)
	if not lib.data.settings.get("reduce",false):
		stamp.mouse_entered.connect(_lift_stamp.bind(stamp,334.))
		stamp.mouse_exited.connect(_lift_stamp.bind(stamp,340.))

func _lift_stamp(stamp:Button,y:float)->void:
	if stamp.has_meta("touch"):
		var previous:Tween=stamp.get_meta("touch")
		if previous.is_valid():previous.kill()
	var motion:=stamp.create_tween()
	stamp.set_meta("touch",motion)
	motion.tween_property(stamp,"position:y",y,.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

# Fictional notes from the town’s residents, kept separate from the edition and from player writing.
const TRAYS:=[["S06","S02","S04"],["S03","S01","S10"]]
const SLIPS:={
	"S06":["这本指南教你怎么聊一本\n没读过的书。第三章列了\n六个词，够应付一桌人。\n读到这里，我也有点心虚。","How do you talk about a book you’ve never read? Chapter three gives you six words to get through a dinner party. I felt a little guilty reading that bit."],
	"S02":["开会前，先让浣熊发言。\n读到这里，我想起了上周\n那场会。我们花了一个钟头\n才定下下次开会的日子。","Let the raccoon speak first. That took me back to last week’s meeting. We spent an hour picking a date for the next one."],
	"S04":["读到第五条，我把烤焦的\n午饭换了个法国名字。\n我妹妹问，是不是还得\n给我付小费。","After tip five, I gave my burnt lunch a fancy French name. My sister asked if she was supposed to tip me."],
	"S03":["一只海鸥，一份薯条。\n研究员做了三次实验，\n总算找到了防盗的办法。\n他写得越严谨，我越想笑。","A gull and a portion of chips. Three experiments later, the researcher has a way to prevent theft. The more precise his prose, the funnier it gets."],
	"S01":["我爸养了半辈子猪，\n头一回见人这么算账。\n他把算成本那一页折了角，\n说要拿给我妈看看。","Dad’s kept pigs half his life. He’d never seen anyone do the sums quite like this. He turned down the page on costs to show Mum."],
	"S10":["我最喜欢这篇日记里那半叠\n没收拾的纸。搁着也不碍事，\n那就搁着吧。读到这里，\n我也想给自己放一天假。","My favourite bit in this diary is the pile of unsorted papers. They’re doing no harm, so there they stay. It made me want to take a day off too."]
}

func open_slip(id:String)->void:
	go("slip",{"id":id,"key":"slip_"+id,"back":false})

func flip_slip()->void:
	if not checkpoint_for_quit():return
	route.back=not route.back
	cue.emit("letter_fold")
	draw_page()

func slip()->void:
	var id:String=route.id
	var key:String=route.key
	var note:=Print.stock_leaf(canvas,Rect2(431,182,738,500))
	note.name="InsertedSlip"
	note.flip_h=route.back
	var text:String=SLIPS[id][int(en)]
	var number:=TRAYS.find_custom(func(tray):return tray.has(id))
	var ref_no:int=number*3+TRAYS[number].find(id)+1
	Print.print_on(note,L("第 %02d 张","No. %02d")%ref_no,Rect2(518,20,131,68),22,RUST)
	if route.back:
		Print.print_on(note,L("背面    ·    仅自己可见","On the back    ·    Only me"),Rect2(51,20,455,68),24,GREEN,false)
		var body:String=lib.data.marks.get(key,{}).get("body","")
		var pencil:=input("ReplyText",Rect2(501,301,598,252),body,L("写几行，夹回书里。","Write a few lines to keep in the book."),true)
		pencil.text_changed.connect(changed)
		save_draft=func():
			var entry:Variant=null
			if not pencil.text.strip_edges().is_empty():
				entry={"id":id,"kind":"verso","body":pencil.text,"quote":"","anchor":lib.data.anchors.get(edition_key(id),anchor_at(id,0))}
			return lib.store("marks",key,entry)
		pencil.grab_focus()
	else:
		Print.print_on(note,w("rec.npc"),Rect2(51,20,497,68),23,GREEN,false)
		var pen:=Print.print_on(note,text,Rect2(64,102,604,282),25 if en else 31,INK,false)
		pen.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		pen.add_theme_font_override("font",preload("res://modules/restaurant/assets/fonts/lxgw_wenkai_lite.ttf"))
	var flip:=L("翻回正面","Turn over") if route.back else (L("看背面","Read the back") if lib.data.marks.has(key) else L("写在背面","Write on the back"))
	action("TurnSlip",flip,Rect2(493,594,290,62),flip_slip)
	action("TuckSlip",L("夹回书里","Tuck it back"),Rect2(829,594,246,62),request_close)

func blind()->void:
	var tray:=int(route.get("tray",0))
	var choices:Array=TRAYS[tray]
	var heading:=label(w("blind.title"),Rect2(353,78,894,78),33,Print.STOCK,true)
	heading.add_theme_color_override("font_shadow_color",Color("251712"))
	heading.add_theme_constant_override("shadow_offset_y",3)
	var more:=action("ChangeTray",L("再看三本","Three more books"),Rect2(651,787,298,60),func():
		route.tray=1-tray
		cue.emit("journal_turn")
		draw_page(),true)
	more.accessibility_name=more.text
	Print.icon(more,"refresh",Rect2(17,16,27,27),GREEN)
	for j in choices.size():
		var id:String=choices[j]
		var note:String=SLIPS[id][int(en)]
		var step:=clampi(int(lib.data.blind.get(id,0)),0,3)
		var x:=198+j*420
		var y:int=[219,201,225][j]
		var parcel:=action("Parcel"+id,"",Rect2(x,y,366,457),unwrap.bind(id,mini(3,step+1)))
		var caption:=w(["blind.string","blind.tape","blind.open","book.open"][step])
		if step<3:
			parcel.accessibility_name=w("rec.npc")+"   "+note+"   "+caption
			Print.wrapper(parcel,j,step,w("rec.npc"),note,caption,en,tray*3+j+1)
		else:
			parcel.accessibility_name=volume(id).title+"   "+caption
			var n:=int(id.right(2))
			var extent:=Print.Jacket.frame(n).size
			var ratio:=minf(354./extent.x,445./extent.y)
			parcel.size=extent*ratio
			parcel.position+=Vector2((366-parcel.size.x)*.5,0)
			var book:=volume(id)
			Print.sample(parcel,n,book.title,byline(book),en,ratio)
			Print.print_on(parcel,caption,Rect2(0,parcel.size.y+3,parcel.size.x,49),21,Print.STOCK)
			parcel.size.y+=52
		parcel.mouse_entered.connect(_lift_mark.bind(parcel,float(y)-7.0))
		parcel.mouse_exited.connect(_lift_mark.bind(parcel,float(y)))
		if step<2:
			var fast:=action("Quick"+id,L("直接拆开","Unwrap now"),Rect2(x+79,711,208,57),unwrap.bind(id,3))
			for state in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
				fast.add_theme_color_override(state,GOLD if state=="font_hover_color" else Print.STOCK)



func unwrap(id:String,step:int)->void:
	if ok(lib.store("blind",id,step),["","cord_release","letter_lift","letter_fold"][step]):
		if step==3:inspect(id)
		else:
			draw_page()
			var parcel:=canvas.get_node("Parcel"+id) as Button
			parcel.grab_focus()
			if not lib.data.settings.get("reduce",false):
				parcel.pivot_offset=parcel.size*.5
				parcel.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT).tween_property(parcel,"rotation",0.,.16).from(-.022 if step==1 else .016)


func place_matches(place:Dictionary,first:Dictionary)->bool:
	return place.has("paragraph") and place.get("edition")==first.edition and place.get("language",first.language)==first.language

func saved_place(id:String)->Dictionary:
	var place:Variant=lib.data.anchors.get(edition_key(id))
	if place is Dictionary and place_matches(place,anchor_at(id,0)):return place
	return {}

func read_book(id:String,target:Dictionary={})->void:
	var binding:=edition_key(id)
	if not can_read(id):return
	if not id.begins_with("S") and not Editions.open(binding):
		notice(w("book.catalog_only"))
		return
	var first:=anchor_at(id,0)
	if not target.is_empty() and not place_matches(target,first):
		notice(L("这条笔记对应的是另一个版本。","This note belongs to a different edition."))
		return
	var anchor:=saved_place(id) if target.is_empty() else target
	if anchor.is_empty():anchor=first
	if not ok(lib.remember(id,anchor),"journal_cover"):return
	go("reader",{"id":id,"anchor":anchor})

func chapters(id:String)->PackedStringArray:
	var lines:PackedStringArray=volume(id).body.split("\n",false)
	if id=="S06" and not en:
		lines.insert(1,"作者读过许多书的简介。\n未经阅读，亦可引用。")
		lines.append("勘误\n初版曾误印为《如何读完一本名著》，现已更正。本社对因此真正阅读了名著的顾客深表歉意。")
		lines.append("阅读完成证明\n兹证明 ______ 已具备谈论本书的资格。\n签名 ______")
	return lines

func anchor_at(id:String,n:int,offset:=0)->Dictionary:
	if not id.begins_with("S"):return Editions.anchor(edition_key(id),n+offset)
	return {"edition":volume(id).edition,"language":"en" if en else "zh","paragraph":n,"offset":offset}

func chapter_heading(text:String)->bool:
	if en:return text=="Afterword" or (text.length()>3 and text.left(1).is_valid_int() and text.substr(1,2)==". ")
	return text.begins_with("第") or text=="结语"

func paginate_book(id:String,pt:int,spacing:int)->Array:
	if not id.begins_with("S"):return Editions.spreads(edition_key(id),pt,spacing)
	var font:=get_theme_default_font()
	# Keep only the current read-only edition. Marks and selections live on
	# the text controls and are painted again on every turn.
	var key:=[id,pt,spacing,en,font]
	if pagination.get("key")==key:return pagination.spreads
	var lines:=chapters(id)
	var spreads:Array=[]
	var layout:Dictionary={}
	var used:=[0,0]
	var side:=0
	for n in lines.size():
		var text:=lines[n]
		var h:=ceili(font.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,414,pt,-1,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE).y)
		h+=ceili(h/font.get_height(pt))*(spacing+2)+15
		var new_chapter:=id=="S06" and (chapter_heading(text) or text in ["Correction","Certificate of Completion"] or text.begins_with("勘误") or text.begins_with("阅读完成证明"))
		if used[side]+h>442 or (n>=ceili(lines.size()/2.0) and side==0 and spreads.size()==1 and id!="S06"):
			side+=1
		if id=="S06" and new_chapter and side==0 and n!=0 and n!=2:
			new_chapter=false
			side=1
		if n==0 or new_chapter or side>1:
			side=0
			used=[0,0]
			layout={"anchor":anchor_at(id,n),"parts":[]}
			spreads.append(layout)
		layout.parts.append({"side":side,"y":used[side],"index":n,"text":text,"height":h})
		used[side]+=h
	if id!="S06":balance_ending(id,spreads)
	pagination={"key":key,"spreads":spreads}
	return spreads

# Keep a short booklet's closing lines opposite the previous paragraph.
# Only move whole paragraphs into empty columns. Saved paragraph indices stay valid.
func balance_ending(id:String,spreads:Array)->void:
	if spreads.size()<2:return
	var tail:Array=spreads.back().parts
	if tail.back().side==1:return
	if tail.size()==1:
		var prior:Array=spreads[-2].parts
		if prior.size()<=2:return
		var penultimate:Dictionary=prior.pop_back()
		if prior.back().side==0:
			prior.back().side=1
			prior.back().y=0
		penultimate.side=0
		penultimate.y=0
		tail.push_front(penultimate)
		spreads.back().anchor=anchor_at(id,penultimate.index)
	var split:=ceili(tail.size()/2.0)
	var top:int=tail[split].y
	for i in range(split,tail.size()):
		tail[i].side=1
		tail[i].y-=top

func spread_at(pages:Array,anchor:Dictionary)->int:
	var low:=0
	var high:=pages.size()
	while low+1<high:
		var mid:=(low+high)>>1
		if pages[mid].anchor.paragraph<=int(anchor.paragraph):low=mid
		else:high=mid
	return low

func contents(pages:Array)->void:
	# Link the type on this spread to paragraph anchors, including two
	# chapters that share a spread. Page numbers follow the reader's font.
	var line:=0
	for p in pages.size():
		for part:Dictionary in pages[p].parts:
			var title:String=part.text
			if not chapter_heading(title):continue
			var y:=235+line*62
			var dest:=anchor_at("S06",part.index)
			var entry:=action("Chapter"+str(line),title,Rect2(885,y,450,58),jump.bind(dest))
			entry.alignment=HORIZONTAL_ALIGNMENT_LEFT
			entry.accessibility_name=title+"   "+str(p+1)
			Print.print_on(entry,"%02d"%(p+1),Rect2(382,0,66,58),21,INK)
			for x in range(240,380,11):
				Print.card(entry,Rect2(x,33,3,2),Color("80543485"),1)
			line+=1
	Print.icon(canvas,"building-bank",Rect2(443,485,86,86),GREEN)
	label(byline(volume("S06")),Rect2(279,577,404,48),23,GREEN,true).name="TitlePageAuthor"
	label(L("小镇印本  ·  第六册","SOLMERE PRESS    /    VI"),Rect2(279,627,404,45),18,RUST,true)

func caption(copy:String,r:Rect2,pt:int,ink:Color)->Label:
	var c:=label(copy,r,pt,ink,true)
	while pt>16 and Editions.FACE.get_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>r.size.x-3:pt-=1
	c.add_theme_font_size_override("font_size",pt)
	c.add_theme_font_override("font",Editions.FACE)
	c.add_theme_constant_override("outline_size",0)
	c.autowrap_mode=TextServer.AUTOWRAP_OFF
	c.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	c.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return c

# Some renderers break Chinese text at a closing mark even when the
# typesetter did not. Try the available margin before accepting a bad break.
# Leave the stored text and the selection's character offsets untouched.
func fit_chinese(text:RichTextLabel,source:String)->void:
	var best:=420
	var score:=1000
	for width:int in [420,432,411,438,405,425,415,400]:
		text.size.x=width
		if text.get_content_height()>text.size.y:continue
		var penalty:=0
		for line in range(1,text.get_line_count()):
			var start:=text.get_line_range(line).x
			if start>=source.length() or start<=0:continue
			if "。，、？！；：）〉》】」』”’".contains(source[start]):penalty+=2
			if "（〈《【「『“‘".contains(source[start-1]):penalty+=1
		if penalty<score:
			best=width
			score=penalty
		if score==0:break
	text.size.x=best
	text.position.x+=(420-best)*text.scale.x*.5

# With fractional window scaling, font hinting can add a line to an
# indexed page. Use the margin first and keep every character on its leaf.
func fit_leaf(text:RichTextLabel)->void:
	var height:=text.get_content_height()
	if height<=text.size.y:return
	var center:=text.position.x+text.size.x*text.scale.x*.5
	if text.size.x<435:
		text.size.x=435
		height=text.get_content_height()
	if height>text.size.y:
		var foot:=text.position.y+text.size.y*text.scale.y
		# Use any space above a vertically centered short poem first.
		text.position.y=maxf(151.0,foot-height*text.scale.y)
		text.size.y=height
		text.scale=Vector2.ONE*minf(text.scale.y,(foot-text.position.y)/height)
	text.position.x=center-text.size.x*text.scale.x*.5

func change_type(pt:int)->void:
	if ok(lib.store("settings","pt",pt)):draw_page()

func section_name(id:String,section:Array,index:int)->String:
	if id=="097":return "Series %d  ·  "%(floori(index/4.0)+1)+str(section[0]).get_slice(". ",1).trim_suffix(".").capitalize()
	if id=="096":
		var number:=str(section[0]).get_slice("　",0).get_slice(" ",0)
		return L("第 %s 首","Poem %s")%number
	return section[0]

# The pointer can leave the line to cancel. Do not move the saved anchor
# (including an exact search hit on this spread) until a different page is chosen.
func progress_at(point:Vector2)->int:
	var rail:Button=drag.rail
	var local:=rail.get_global_transform().affine_inverse()*point
	if not Rect2(Vector2.ZERO,rail.size).has_point(local):return -1
	# Each printed position ends at (p + 1) / count, including the first spread.
	var fraction:=clampf((local.x-3)/298.,0.,1.)
	return maxi(0,roundi(fraction*route.pages.size())-1)

func show_progress(index:int)->void:
	var p:int=route.p if index<0 else index
	var count:int=route.pages.size()
	drag.number.text="%d   /   %d"%[p+1,count]
	drag.fill.size.x=298.*(p+1)/count

func reader_pages(book:Dictionary)->Array:
	# Type settings can change in another book opened through a note.
	var pt:=int(lib.data.settings.get("pt",24))
	var spacing:=int(lib.data.settings.get("spacing",4))
	if book.get("layout",0)!=pt*10+spacing:
		book.pages=paginate_book(book.id,pt,spacing)
		book.layout=pt*10+spacing
	return book.pages

func reader()->void:
	var id:String=route.id
	var settings:Dictionary=lib.data.settings
	var pt:=int(settings.get("pt",24))
	var spacing:=int(settings.get("spacing",4))
	var classic:=not id.begins_with("S")
	var pages:=reader_pages(route)
	if pages.is_empty():
		notice(w("book.catalog_only"))
		return
	var p:=spread_at(pages,route.anchor)
	if classic:
		pages[route.get("p",0) if int(route.get("p",0))<pages.size() else 0].parts=[]
		pages[p].parts=Editions.leaves(edition_key(id),pt,spacing,pages[p])
	route.p=p
	canvas.get_node("OpenVolume").open_at(p)
	var facsimile:=classic and Editions.edition(edition_key(id)).has("folio")
	if facsimile and route.has("focused_leaf"):
		focused_page(edition_key(id))
		return
	var has_contents:=id=="S06" and p==0
	var running:=L("目   录","Contents") if has_contents else L("小镇印本   /   %02d","Solmere   /   %02d")%[p+1]
	if classic:
		var binding:=edition_key(id)
		running=Editions.language(binding,en)
		if binding.ends_with("-zh"):
			var who:String=Editions.edition(binding).translator
			running+=" · "+(who+"译" if who!="" else "原文")
		var year:=int(Editions.edition(binding).year)
		if year>0 and id!="008":running+="     ·     "+str(year)
	var binding_art:=canvas.get_node("OpenVolume")
	var accent:Color=binding_art.accent
	var head_y:=91 if binding_art.top>=62 else 80
	var title:String=volume(id).title
	if classic and p>0:
		var here:=int(pages[p].anchor.paragraph)
		if pages[p].parts.size()==2:here=pages[p].parts[1].index
		var chapters_here:Array=Editions.edition(edition_key(id)).sections
		for ix in chapters_here.size():
			var chapter:Array=chapters_here[ix]
			if int(chapter[1])>here:break
			running=section_name(id,chapter,ix)
		if id=="096":
			var numbers:=PackedStringArray()
			for half:Dictionary in pages[p].parts:
				var number:=str(half.text).get_slice("\n",0).get_slice("　",0).get_slice(" ",0)
				if number.is_valid_int():numbers.append(number)
			running=byline(volume(id)) if numbers.is_empty() else L("第 %s 首","Poems %s" if numbers.size()>1 else "Poem %s")%"–".join(numbers)
	for j in 2:
		var copy:=title if j==0 else running
		var width:int=binding_art.header_width()
		var r:=Rect2(480+j*640-width*.5,head_y,width,44)
		caption(copy,r,21,accent)
		if classic:
			var toc:=action("Contents"+str(j),"",r,go.bind("sections",{"id":id}))
			toc.tooltip_text=copy+"   ·   "+L("目录","Contents")
			toc.accessibility_name=toc.tooltip_text
	if has_contents:contents(pages)
	if facsimile:
		var binding:=edition_key(id)
		var meta:=Editions.edition(binding)
		for side in 2:
			var n:=p*2+side
			if n>=meta.length:break
			var x:=855 if bool(meta.rtl)==(side==0) else 215
			var rect:=Rect2(x,146,530,575)
			place_ink(binding,n,rect,canvas)
			var tap:=action("Leaf"+str(n),"",rect,focus_leaf.bind(n))
			tap.accessibility_name="放大第%d页"%(n+1)
			tap.tooltip_text=tap.accessibility_name
		label(("从右往左读" if meta.rtl else "从左往右读")+"　·　轻点书页放大",Rect2(926,834,380,46),18,Print.STOCK,true)
	for part:Dictionary in pages[p].parts:
		var text:=RichTextLabel.new()
		text.name="Paragraph"+str(part.index)
		text.add_theme_font_size_override("normal_font_size",pt)
		text.add_theme_color_override("default_color",RUST if id=="S06" and chapter_heading(part.text) else binding_art.ink)
		text.add_theme_color_override("selection_color",Color("c0a05c77"))
		text.add_theme_constant_override("line_separation",spacing)
		text.selection_enabled=true
		text.mouse_filter=Control.MOUSE_FILTER_STOP
		text.deselect_on_focus_loss_enabled=false
		text.scroll_active=false
		text.text=part.text
		text.add_theme_font_override("normal_font",Editions.FACE if classic else get_theme_default_font())
		if classic:text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		text.set_meta("original",part.text)
		text.set_meta("paragraph",part.index)
		paint_marks(text,id)
		var zoom:=1.23 if classic else (1.04 if has_contents else 1.15)
		var y:float=151.0+part.y*zoom
		if has_contents:y+=58
		if id in ["096","097","098","099"]:
			var rows:=Editions.FACE.get_multiline_string_size(part.text,HORIZONTAL_ALIGNMENT_LEFT,407,pt,-1,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE).y
			y+=maxf(0,(430.0-rows*(1.0+spacing/Editions.FACE.get_height(pt)))*.46)
		if id=="096" and en and str(part.text).begins_with("To\nT. HARA"):
			text.set_meta("title_page",true)
			paint_marks(text,id)
		if id=="096" and not en and part.index==0:
			y=424
			text.add_theme_constant_override("line_separation",12)
			text.set_meta("title_page",true)
			paint_marks(text,id)
		UI.place(text,canvas,Rect2(480+part.side*640-210*zoom,y,420,part.height if y<160 or not classic else minf(part.height,(733-y)/zoom)))
		text.scale=Vector2.ONE*zoom
		if classic and not en:fit_chinese(text,part.text)
		if classic:fit_leaf(text)
		text.gui_input.connect(func(event:InputEvent):
			if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
				if event.canceled:return
				if event.pressed:text.set_meta("start",event.position)
				else:capture_selection.call_deferred(text,id,part.index,event.position))
	if id=="096" and not en and p==0:
		var plate:=preload("res://scripts/bookshop/plates.gd").load_plate(id)
		var vignette:=art(plate,Rect2(313,210,334,180),canvas)
		vignette.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		vignette.mouse_filter=MOUSE_FILTER_IGNORE
	if id=="S06" and pages[p].parts.any(func(part):return part.text.begins_with(L("第三章","3. Discussion"))):
		row("OldNotes",L("页边的两行字","Two notes in the margin"),682,func():notice(L("旧读者    什么是异化？     /     你还没到那个层次。","Previous readers    What is alienation?    /    You’re not at that level yet.")),true)
	if id=="S04" and p==0:
		row("ChefNote",L("咸鱼留了一张纸条","A note from Xianyu"),682,func():notice(L("咸鱼    请不要让作者进入我的厨房。","Xianyu    Please keep the author out of my kitchen.")),true)
	if p>0:turn_target("Prev", -1)
	if p+1<pages.size():turn_target("Next",1)
	var progress:=Rect2(324,742,298,42)
	var number_label:=caption("%d   /   %d"%[p+1,pages.size()],progress,19,binding_art.ink)
	number_label.name="ReadPageNumber"
	var rail:=action("ReadProgress","",Rect2(321,775,304,25),reader_tools)
	rail.button_mask=0 # Pointer input below. Keyboard activation still opens the page field.
	rail.tooltip_text=L("按住选页，松手跳转。移开可取消。","Hold to choose a page. Move off the line to cancel.")
	rail.accessibility_name=w("read.page")
	Print.card(rail,Rect2(3,9,298,3),Color(accent,.2))
	var fill:=Print.card(rail,Rect2(3,9,298.0*(p+1)/pages.size(),3),accent)
	rail.gui_input.connect(func(e:InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and not e.canceled:
			rail.accept_event()
			drag={"rail":rail,"number":number_label,"fill":fill}
			show_progress(progress_at(rail.get_global_transform()*e.position)))
	var keys:=["ReadTools","ReadBookmark","ReadLoan"]
	var names:=[L("笔记与设置","Tools"),w("personal.bookmarks"),w("loan.return" if lib.data.loans.has(id) else "loan.borrow")]
	var callbacks:=[reader_tools,go.bind("box",{"id":id,"anchor":route.anchor}),borrow.bind(id)]
	if en:
		names[1]="Bookmarks"
		names[2]="Return" if lib.data.loans.has(id) else "Borrow"
	var symbols:=["notes","bookmarks","id"]
	if classic or id=="S06":
		keys.push_front("ReadContents")
		names.push_front(L("目录","Contents"))
		callbacks.push_front(go.bind("sections",{"id":id}) if classic else jump.bind(pages[0].anchor))
		symbols.push_front("books")
	for j in keys.size():
		var b:=action(keys[j],"",Rect2(9,173+114*j,120,94),callbacks[j])
		Print.tab(b,Color("ebdbbb"))
		Print.icon(b,symbols[j],Rect2(42,11,36,36),accent)
		Print.print_on(b,names[j],Rect2(1,48,118,40),16,INK)
		b.accessibility_name=names[j]
	if not facsimile:
		for j in 2:
			var next_pt:=pt+(-3 if j==0 else 3)
			var b:=action("Smaller" if j==0 else "Larger",L("小","a") if j==0 else L("大","A"),Rect2(1457+j*59,709,55,60),change_type.bind(next_pt),true)
			b.add_theme_font_size_override("font_size",19+j*8)
			b.tooltip_text=L("缩小字号","Smaller type") if j==0 else L("放大字号","Larger type")
			b.accessibility_name=b.tooltip_text
			b.disabled=next_pt<21 or next_pt>27
			if b.disabled:
				b.add_theme_color_override("font_disabled_color",Print.STOCK)
				b.modulate.a=.56
	if SLIPS.has(id) and int(lib.data.blind.get(id,0))==3:
		action("ReadSlip",L("纸条","Note"),Rect2(1452,629,118,58),open_slip.bind(id),true)
	var index:=0
	for key:String in lib.data.bookmarks:
		var bookmark:Dictionary=lib.data.bookmarks[key]
		if bookmark.get("book")!=id:continue
		if bookmark.anchor.get("edition")!=route.anchor.edition:continue
		if index<5:
			var b:=action("Ribbon"+str(index),str(spread_at(pages,bookmark.anchor)+1),Rect2(1420,194+82*index,88,64),jump.bind(bookmark.anchor),true)
			b.tooltip_text=bookmark.title
		index+=1
	if timer_active:
		duration=label("",Rect2(1446,794,150,48),20,Print.STOCK,true)
		duration.name="ReadingTime"
	var bed:String=settings.get("sound","")
	if bed!="" and not sound_bed.playing:
		sound_bed.stream=preload("res://assets/audio/foley/sea_bed.ogg")
		sound_bed.volume_db=float(settings.get("volume",-22))
		sound_bed.play()
	if p==0 and canvas.has_node("Next") and not lib.data.seen.get("turn",false):
		preload("res://scripts/bookshop/guide.gd").turn_hint(self,canvas.get_node("Next"))

func place_ink(binding:String,n:int,box:Rect2,parent:Control)->void:
	var texture:=Editions.imprint(binding,n)
	if texture==null:
		notice(w("book.catalog_only"))
		return
	var pic:=art(texture,box,parent)
	pic.name="Imprint"+str(n)
	pic.mouse_filter=MOUSE_FILTER_IGNORE
	pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var mat:=CanvasItemMaterial.new()
	mat.blend_mode=CanvasItemMaterial.BLEND_MODE_MUL
	pic.material=mat
	pic.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func focus_leaf(n:int,turned:=false)->void:
	if not ok(lib.remember(route.id,anchor_at(route.id,n),turned),"journal_turn"):return
	var button:=turn_focus()
	route.focused_leaf=n
	route.anchor=anchor_at(route.id,n)
	draw_page()
	Leaf.restore_button(canvas,button)

func turn_focus()->NodePath:
	var focused:=get_viewport().gui_get_focus_owner()
	if focused and focused.get_parent()==canvas and focused.name in [&"Next",&"Prev"]:
		return canvas.get_path_to(focused)
	return NodePath()

func focused_page(binding:String)->void:
	var n:=int(route.focused_leaf)
	var count:=int(Editions.edition(binding).length)
	var enlarged:bool=route.get("enlarged",false)
	var shade:=ColorRect.new()
	shade.color=Color("36231aed")
	UI.place(shade,canvas,Rect2(0,0,1600,900))
	canvas.move_child(canvas.get_node("CloseLeaf"),-1)
	var scroll:=ScrollContainer.new()
	scroll.name="PageView"
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	UI.place(scroll,canvas,Rect2(231,23,1138,854))
	var sheet:=ColorRect.new()
	var book:=canvas.get_node("OpenVolume") as Binding
	sheet.color=book.paper
	var extent:=Vector2(1100,1540 if enlarged else 854)
	sheet.custom_minimum_size=extent
	scroll.add_child(sheet)
	book.apply_stock(sheet,n)
	place_ink(binding,n,Rect2(Vector2(18,18),extent-Vector2(36,36)),sheet)
	label("%d  /  %d"%[n+1,count],Rect2(1385,220,186,60),22,Color("ffefce"),true)
	action("Magnify","整页" if enlarged else "再放大",Rect2(1402,309,154,62),func():route.enlarged=not enlarged;draw_page(),true)
	action("FoldBack","回到书里",Rect2(1402,645,154,64),request_close,true)
	var rtl:=reading_direction()<0
	if n>0:action("Prev","上一页",Rect2(1402 if rtl else 45,419,150,66),turn.bind(-1),true)
	if n+1<count:action("Next","下一页",Rect2(45 if rtl else 1402,419,154,66),turn.bind(1),true)
	if enlarged:label("滚动查看全页",Rect2(1379,535,200,62),18,Color("ffefce"),true)

func prepare_turn(side:int)->void:
	if lib.data.settings.get("reduce",false):return
	var p:int=route.p+side
	if p<0 or p>=route.pages.size():return
	# Typeset the facing spread just once. The classic reader populates and
	# clears parts in place, so isolate the two changed records until release.
	var current:=route
	var previous:=canvas
	var clock:=duration
	route=current.duplicate()
	route.anchor=current.pages[p].anchor
	route.erase("quote")
	route.erase("source")
	if not str(route.id).begins_with("S"):
		route.pages=current.pages.duplicate()
		for index in [current.p,p]:route.pages[index]=current.pages[index].duplicate()
	build_canvas()
	turning=Leaf.new()
	add_child(turning)
	turning.begin(previous,canvas,route,side*reading_direction())
	route=current
	canvas=previous
	duration=clock

func finish_turn()->void:
	if not turning:return
	var sheet:=turning
	turning=null
	sheet.finish(canvas)

func return_leaf()->void:
	if turning:turning.release(false,finish_turn)

func turn(side:int)->void:
	if route.screen!="reader" or not drag.is_empty():return
	if Time.get_ticks_msec()<next_turn:
		if turning and not turning.settle:return_leaf()
		return
	if turning and turning.settle:finish_turn()
	if route.has("focused_leaf"):
		var n:=int(route.focused_leaf)+side
		if n>=0 and n<Editions.edition(edition_key(route.id)).length:
			next_turn=Time.get_ticks_msec()+130
			focus_leaf(n,true)
		return
	var p:int=route.p+side
	if p<0 or p>=route.pages.size():return
	next_turn=Time.get_ticks_msec()+130
	if not turning:prepare_turn(side)
	if not turning:
		jump(route.pages[p].anchor,true)
		return
	if not ok(lib.remember(route.id,turning.pending.anchor,true),"journal_turn"):
		return_leaf()
		return
	route=turning.pending
	canvas=turning.incoming
	last_text=null
	duration=canvas.get_node_or_null("ReadingTime")
	if is_instance_valid(alert):alert.queue_free()
	turning.release(true,finish_turn)

func jump(anchor:Dictionary,turned:=false)->bool:
	finish_turn()
	var depth:=history.size()
	while depth>0 and route.screen!="reader":
		depth-=1
		if history[depth].screen=="reader":break
	if route.screen!="reader" and (history.is_empty() or history[depth].screen!="reader"):return false
	if not ok(lib.remember(route.id,anchor,turned),"journal_turn"):return false
	var button:=turn_focus() if turned else NodePath()
	while history.size()>depth:route=history.pop_back()
	route.anchor=anchor
	route.erase("quote")
	route.erase("source")
	draw_page()
	Leaf.restore_button(canvas,button)
	return true

func paint_marks(text:RichTextLabel,id:String,selection:=Vector2i(-1,-1))->void:
	var original:String=text.get_meta("original")
	var spans:Array=[]
	var boundaries:Array[int]=[0,original.length()]
	for mark:Dictionary in lib.data.marks.values():
		if mark.id!=id or mark.kind not in ["underline","highlight"] or mark.quote.is_empty():continue
		var at:=int(mark.anchor.offset)
		if id.begins_with("S"):
			if mark.anchor.get("edition")!=volume(id).edition:continue
			if int(mark.anchor.paragraph)!=text.get_meta("paragraph"):continue
		else:
			if mark.anchor.get("edition")!=Editions.edition(edition_key(id)).sha256:continue
			at+=int(mark.anchor.paragraph)-int(text.get_meta("paragraph"))
		var end:=mini(original.length(),at+mark.quote.length())
		var skip:=maxi(0,-at)
		at=maxi(at,0)
		if end<=at or original.substr(at,end-at)!=mark.quote.substr(skip,end-at):continue
		spans.append([at,end,mark.kind])
		boundaries.append(at)
		boundaries.append(end)
	if selection.x>=0 and selection.y>selection.x:
		spans.append([selection.x,selection.y,"select"])
		boundaries.append(selection.x)
		boundaries.append(selection.y)
	# Colour only exact ranges of the source so selection offsets survive.
	if not id.begins_with("S"):
		var start:=0
		var base:=int(text.get_meta("paragraph"))
		for line in original.split("\n"):
			var count:=0
			if start>0 or base==0 or Editions.body[base-1]=="\n":
				if id=="096":
					var num:=line.get_slice("　",0).get_slice(" ",0)
					if num.is_valid_int():count=num.length()
				if id in ["097","098","099"] and line==line.to_upper() and line.length()<46:count=line.length()
				if id in ["028","029","040"]:
					var name_end:=line.find(" ")
					if en and line==line.to_upper() and line.length()<38:count=line.length()
					elif not en and name_end>0 and name_end<8:count=name_end
				if (base+start==0 or line.begins_with("Chapter ") or line.begins_with("ACT ") or line.begins_with("SCENE ") or line=="剧中人物" or (line.begins_with("第") and line.length()<24)) and line.length()<65:count=line.length()
			if count>0:
				spans.append([start,start+count,"ink"])
				boundaries.append(start)
				boundaries.append(start+count)
			start+=line.length()+1
	boundaries.sort()
	text.clear()
	if text.has_meta("title_page"):text.push_paragraph(HORIZONTAL_ALIGNMENT_CENTER)
	for i in range(1,boundaries.size()):
		var a:=boundaries[i-1]
		var b:=boundaries[i]
		if a==b:continue
		var tags:=0
		for span:Array in spans:
			if a<span[0] or b>span[1]:continue
			if span[2]=="ink":text.push_color(canvas.get_node("OpenVolume").accent)
			elif span[2]=="underline":text.push_underline()
			else:text.push_bgcolor(Color("f7c34f77") if span[2]=="highlight" else Color("ac704c66"))
			tags+=1
		text.add_text(original.substr(a,b-a))
		for j in tags:text.pop()
	if text.has_meta("title_page"):text.pop()

# Some window backends report the full pointer drag but no native selection.
# In that case measure the actual shaped, wrapped line under each endpoint.
func offset_at(text:RichTextLabel,pos:Vector2)->int:
	var original:String=text.get_meta("original")
	var line:=0
	for i in range(1,text.get_line_count()):
		if text.get_line_offset(i)>pos.y:break
		line=i
	var bounds:Vector2i=text.get_line_range(line)
	var font:=text.get_theme_font("normal_font")
	var pt:=text.get_theme_font_size("normal_font_size")
	var previous:=0.0
	for i in range(bounds.x,mini(bounds.y,original.length())):
		var width:=font.get_string_size(original.substr(bounds.x,i-bounds.x+1),HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
		if pos.x<(width+previous)*.5:return i
		previous=width
	return mini(bounds.y,original.length())

func capture_selection(text:RichTextLabel,id:String,n:int,pos:Vector2)->void:
	if not is_instance_valid(text) or not text.is_inside_tree():return
	if route.screen!="reader" or not canvas.is_ancestor_of(text):return
	if is_instance_valid(last_text) and text!=last_text:
		last_text.deselect()
		paint_marks(last_text,id)
	last_text=text
	var quote:=text.get_selected_text()
	var start:=text.get_selection_from()
	if quote.is_empty():
		var first:Vector2=text.get_meta("start",pos)
		var a:=offset_at(text,first)
		var b:=offset_at(text,pos)
		if first.distance_to(pos)>5 and a!=b and Rect2(Vector2.ZERO,text.size).has_point(pos):
			start=mini(a,b)
			quote=String(text.get_meta("original")).substr(start,absi(a-b))
			paint_marks(text,id,Vector2i(start,maxi(a,b)))
		else:paint_marks(text,id)
	route.quote=quote
	route.source=anchor_at(id,n,maxi(start,0))

func section_list()->void:
	var id:String=route.id
	var spreads:Array=history.back().pages
	var edition:=Editions.edition(edition_key(id))
	var sections:Array=edition.sections
	var style:=canvas.get_node("OpenVolume")
	var width:int=style.header_width()
	for j in 2:
		var title:String=volume(id).title if j==0 else w("read.contents")
		caption(title,Rect2(480+j*640-width*.5,91 if style.top>=62 else 80,width,44),21,style.accent)
	row("BookStart",L("从头读","First page"),185,jump.bind(spreads.front().anchor))
	# The start of the last spread may move when the type changes.
	row("BookEnd",L("翻到最后","Last page"),250,jump.bind(anchor_at(id,int(edition.length)-1)))
	var quick:=sections.is_empty()
	var steps:=mini(10,spreads.size()) if quick else sections.size()
	var start:=paginate(steps,7)
	var info:=preload("res://scripts/bookshop/plates.gd").info(id)
	var credit:String=info.artwork.left(72)+"\n"+info.collection+"  ·  CC0" if en else "克利夫兰艺术博物馆\n开放馆藏 · 公共领域"
	var plate:=preload("res://scripts/bookshop/plates.gd").load_plate(id)
	var frame:=Rect2(300,334,360,220)
	Print.card(canvas,frame.grow(6),canvas.get_node("OpenVolume").accent)
	Print.card(canvas,frame.grow(4),Print.STOCK)
	var pic:=art(plate,frame,canvas)
	pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter=MOUSE_FILTER_IGNORE
	label(credit,Rect2(262,578,438,147),17,INK,true)
	for j in mini(7,steps-start):
		var ix:=start+j
		var loc:Dictionary
		var name_line:String
		if quick:
			var n:=roundi(ix*(spreads.size()-1.0)/maxi(steps-1,1))
			loc=spreads[n].anchor
			name_line=L("第 %s 页","Page %s")%(n+1)
		else:
			loc=anchor_at(id,int(sections[ix][1]))
			name_line=section_name(id,sections[ix],ix)
		var dest:=spread_at(spreads,loc)
		var short:=name_line if name_line.length()<=24 else name_line.left(23)+"…"
		var btn:=row("Section"+str(ix),short,181+68*j,jump.bind(loc),true)
		btn.tooltip_text=name_line
		btn.add_theme_font_size_override("font_size",19)
		if not quick:
			btn.size.x=365
			label(str(dest+1),Rect2(1250,181+68*j,89,50),17,RUST,true)

func reader_tools()->void:
	go("tools",{"id":route.id,"anchor":route.anchor,"quote":route.get("quote",""),"source":route.get("source",{})})

func setting(key:String,value:Variant)->void:
	if ok(lib.store("settings",key,value)):request_close()

func tools()->void:
	head(w("read.contents"),w("personal.notes"))
	var pages:=reader_pages(history.back())
	var id:String=route.id
	var num:=input("PageNumber",Rect2(265,225,126,55),"","1–%d"%pages.size())
	action("GoPage",w("read.page"),Rect2(416,225,224,55),func():
		if num.text.is_valid_int() and int(num.text)>0 and int(num.text)<=pages.size():jump(pages[int(num.text)-1].anchor)
		else:notice(w("read.invalid_page").format({"max":pages.size()})))
	var s:Dictionary=lib.data.settings
	var facsimile:=Editions.edition(edition_key(id)).has("folio")
	if facsimile:
		label("这本保留了原书的版式。\n轻点书页可以放大，翻到想记下的地方，\n就能在这一页留一条笔记。",Rect2(266,307,455,145),21)
	else:
		var query:=input("FindText",Rect2(266,303,296,51),"",L("正文","Search the text"))
		action("Find",L("查找","Find"),Rect2(572,300,132,54),func():
			if not query.text.strip_edges().is_empty():
				if not id.begins_with("S") and Editions.open(edition_key(id)):
					var found:=Editions.body.findn(query.text.strip_edges())
					if found>=0:
						jump(anchor_at(id,found))
						if route.screen=="reader":
							for part:Dictionary in route.pages[route.p].parts:
								var pos:int=found-part.index
								if pos>=0 and pos<part.text.length():
									var target:RichTextLabel=canvas.get_node("Paragraph"+str(part.index))
									paint_marks(target,id,Vector2i(pos,mini(pos+query.text.strip_edges().length(),part.text.length())))
						return
				for spread:Dictionary in pages:
					for part:Dictionary in spread.parts:
						if part.text.containsn(query.text):jump(anchor_at(id,part.index,part.text.findn(query.text)));return
			notice(L("正文中没有找到。","No matches in this edition.")))
		var pt:=int(s.get("pt",24))
		for j in 3:
			var n:int=[21,24,27][j]
			action("Size"+str(n),("• " if pt==n else "")+str(n),Rect2(398+99*j,369,88,46),setting.bind("pt",n))
		label(w("read.font"),Rect2(268,367,121,48),21)
		row("Spacing",w("read.spacing")+"   "+str(s.get("spacing",4)),428,setting.bind("spacing",8 if s.get("spacing",4)==4 else 4))
	row("Simple",w("read.simple")+("    ✓" if s.get("simple",false) else ""),482,setting.bind("simple",not s.get("simple",false)))
	row("Reduce",L("减少动效","Reduce motion")+("    ✓" if s.get("reduce",false) else ""),536,setting.bind("reduce",not s.get("reduce",false)))
	row("Sea",w("read.sound")+"   ·   "+w("read.sea" if s.get("sound","")!="" else "read.quiet"),590,setting.bind("sound","sea" if s.get("sound","")=="" else ""))
	row("Timer",w("read.timer")+"   ·   "+w("read.pause" if timer_active else "read.start"),644,func():timer_active=not timer_active;request_close())
	action("ResetTimer",w("read.reset"),Rect2(1195,652,147,47),func():seconds=0;request_close())
	if not id.begins_with("S"):action("OpenSections",L("目录与跳页","Browse pages"),Rect2(881,652,258,47),func():
		request_close()
		go("sections",{"id":id}))
	if id=="S06":action("BackToContents",L("回目录","Contents"),Rect2(881,652,212,47),jump.bind(pages[0].anchor))
	label(L("影印本可按页作笔记。","You can leave a note on each facsimile page.") if facsimile else route.quote.left(52) if route.quote!="" else L("选中一段文字后，可以划线或摘录。","Select text on a page to underline or save it."),Rect2(883,223,439,142),21)
	for j in 4:
		var kind:String=["underline","highlight","quote","note"][j]
		if facsimile and kind!="note":continue
		var b:=row("Mark"+kind,w("read."+kind),384+50*j,mark.bind(kind),true)
		b.disabled=route.quote=="" and kind!="note"
	row("ViewNotes",w("personal.notes"),588,personal.bind("marks"),true)

func mark(kind:String)->void:
	var item:Dictionary={"id":route.id,"quote":route.quote,"anchor":route.source if route.quote!="" else route.anchor,"kind":kind,"body":""}
	if kind=="note":go("note",item)
	elif ok(lib.store("marks",Library.uid(),item),"paper"):request_close()


func dedication()->void:
	head(L("手稿里的题赠","A dedication"),L("选一句做书签","Choose a line"))

	caption("Alice's Adventures Under Ground",Rect2(276,260,417,61),24,RUST)
	caption("A Christmas Gift to a Dear Child",Rect2(277,366,414,41),23,INK)
	caption("in Memory of a Summer Day",Rect2(277,411,414,41),23,INK)
	if not en:
		caption("送给亲爱的孩子的圣诞礼物，纪念夏天的那一天。",Rect2(277,475,414,44),18,GREEN)
	caption("Lewis Carroll   ·   1864",Rect2(278,547,411,38),20,RUST)
	caption("British Library   ·   Add MS 46700",Rect2(278,586,411,42),17,INK)
	for i in 2:
		var part:String=[Craft.SUMMER,Craft.WINTER][i]
		var sample:=Craft.new()
		sample.design=Craft.make(9)
		sample.design.imprint=part
		sample.design.inscription=Craft.line_from(part,en)
		sample.design.plate=Craft.ART[i]
		sample.design.paper=[5,1][i]
		sample.design.hole=[90,25]
		sample.design.thread=true
		sample.english=en
		sample.mouse_filter=MOUSE_FILTER_IGNORE
		var pick:=action(["Summer","Winter"][i],"",Rect2(897+244*i,196,197,585),start_extract.bind(part))
		pick.accessibility_name=sample.design.inscription
		UI.place(sample,pick,Rect2(10,6,177,531))
		var word:=Print.print_on(pick,L("夏日","Summer") if i==0 else L("圣诞","Christmas"),Rect2(0,540,197,43),21,GREEN)
		word.mouse_filter=MOUSE_FILTER_IGNORE
		word.add_theme_font_override("font",UI.ACTION_FONT)
		pick.mouse_entered.connect(_lift_mark.bind(sample,-8.0))
		pick.mouse_exited.connect(_lift_mark.bind(sample,6.0))

func _lift_mark(sample:Control,y:float)->void:
	if lib.data.settings.get("reduce",false):return
	var prev:Tween=sample.get_meta("hover_motion",null) if sample.has_meta("hover_motion") else null
	if prev and prev.is_valid():prev.kill()
	var motion:=sample.create_tween().set_trans(Tween.TRANS_SINE)
	sample.set_meta("hover_motion",motion)
	motion.tween_property(sample,"position:y",y,.14)

func start_extract(part:String)->void:
	cue.emit("letter_lift")
	var design:=Craft.make(9)
	design.imprint=part
	design.inscription=Craft.line_from(part,en)
	design.plate=Craft.ART[0 if part==Craft.SUMMER else 1]
	design.paper=5 if part==Craft.SUMMER else 1
	design.hole=[90,25]
	design.thread=true
	go("craft",{"key":Library.uid(),"title":design.inscription,"initial_design":design,
		"id":route.get("id",""),"anchor":route.get("anchor",{})})

func box()->void:
	head(w("craft.pick"),w("personal.bookmarks"))
	var start:=paginate(24,6)
	for j in 6:
		var n:=j+start
		var title:String=L(Craft.TYPES[n],Craft.NAMES[n])
		row("Design"+str(n),title,220+j*65,start_craft.bind(n,title))
	var keys:Array=lib.data.bookmarks.keys()
	if keys.is_empty():label(w("craft.hint"),Rect2(885,256,442,158))
	for j in mini(5,keys.size()):
		var key:String=keys[keys.size()-1-j]
		var item:Dictionary=lib.data.bookmarks[key]
		var title:String=item.get("title","")
		if title.strip_edges().is_empty():title=w("craft.untitled")
		var saved:=row("Owned"+str(j),title,223+63*j,edit_craft.bind(key),true)
		_shelf_mark(saved,item)
	row("Make",w("craft.make"),628,start_craft.bind(20,""))
	if route.get("id","")=="090":
		row("AliceSlip",L("手稿里的题赠","Dedication slip"),634,go.bind("dedication",{"id":"090","anchor":route.anchor}),true)
	row("AllMarks",w("personal.bookmarks")+"   ›",574,personal.bind("bookmarks"),true)

func _shelf_mark(entry:Button,item:Dictionary)->void:
	# The slip belongs to its row: it opens the same copy, never edits it.
	var design:Dictionary=item.get("design",{})
	if design.is_empty():return
	for state in ["normal","hover","pressed","disabled","focus"]:
		var style:=entry.get_theme_stylebox(state).duplicate() as StyleBox
		style.content_margin_left=46
		entry.add_theme_stylebox_override(state,style)
	var proof:=Craft.new()
	proof.name="SavedPrint"
	proof.mouse_filter=MOUSE_FILTER_IGNORE
	proof.english=en
	proof.design=design.duplicate(true)
	proof.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	UI.place(proof,entry,Rect2(10,-3,18,54))
	entry.tooltip_text=entry.text

func start_craft(style:int,title:String)->void:
	go("craft",{"key":Library.uid(),"title":title,"style":style,"id":route.get("id",""),"anchor":route.get("anchor",{})})

func edit_craft(key:String)->void:
	go("craft",{"key":key,"id":route.get("id",""),"anchor":route.get("anchor",{})})

func craft()->void:
	head(w("shop.workshop"))
	var side:=caption(w("craft.front"),Rect2(878,94,484,76),32,GREEN)
	side.name="CraftFace"
	side.add_theme_font_override("font",UI.ACTION_FONT)
	var key:String=route.key
	draft=lib.data.bookmarks.get(key,{"title":route.get("title",""),"design":route.get("initial_design",Craft.make(route.get("style",20))),"draft":true}).duplicate(true)
	if draft.has("book") and not BOOKS.has(draft.book):
		draft.erase("book")
		draft.erase("anchor")
	sketch=Craft.new()
	sketch.english=en
	sketch.reduced=lib.data.settings.get("reduce",false)
	sketch.name="BookmarkPaper"
	sketch.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bench_sound=CraftAudio.new()
	bench_sound.name="WorkshopFoley"
	canvas.add_child(bench_sound)
	sketch.handled.connect(_work_sound)
	sketch.design=draft.design
	sketch.tool="pen"
	sketch.mouse_default_cursor_shape=CURSOR_CROSS
	UI.place(sketch,canvas,Rect2(993,199,190,570))
	sketch.pivot_offset=sketch.size*.5
	sketch.invalid.connect(func(kind):
		notice(w(kind))
		cue.emit("paper_touch"))
	# The two rulings are independent. The catalogue title stays off the print.
	caption(L("名称","Name"),Rect2(224,184,91,46),20,RUST)
	caption(L("落字","Write"),Rect2(224,239,91,46),20,RUST)
	var title:=input("BookmarkName",Rect2(326,184,409,46),draft.title,w("craft.untitled"))
	title.max_length=32
	title.text_changed.connect(func(s):draft.title=s;changed())
	var words:=input("BookmarkText",Rect2(326,239,409,46),sketch.design.words[sketch.face],w("craft.text"))
	words.max_length=28
	words.text_changed.connect(func(s):sketch.write_words(s))
	for box:LineEdit in [title,words]:
		box.add_theme_font_override("font",Craft.HAND)
		box.add_theme_font_size_override("font_size",23)
	var paper_names:=[L("牛皮纸","Kraft"),L("奶油","Cream"),L("亚麻","Linen"),L("薄荷","Mint"),L("桃粉","Peach"),L("海沫","Sea glass")]
	var tones:=[L("朱红","Brick red"),L("松绿","Pine"),L("紫藤","Wisteria"),L("墨黑","Soot")]
	for i in 2:
		var kind:String=["paper","ink"][i]
		var tab:=action("Tool"+kind,L("换纸","Paper") if i==0 else L("蘸墨","Ink"),Rect2(220,307+i*78,101,56),choose_tool.bind(kind))
		tab.add_theme_font_override("font",UI.ACTION_FONT)
	for i in 6:
		var paper:=action("Paper%d"%i,"",Rect2(331+69*i,303,58,58),sketch.stock.bind(i))
		paper.tooltip_text=paper_names[i]
		paper.accessibility_name=paper.tooltip_text
		paper.draw.connect(_paint_stock.bind(paper,i))
	for i in 4:
		var pad:=action("Ink%d"%i,"",Rect2(328+59*i,382,54,54),_dip.bind(i))
		pad.tooltip_text=tones[i]
		pad.accessibility_name=pad.tooltip_text
		pad.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		pad.draw.connect(_paint_pad.bind(pad,i))
	caption(L("印章","Stamps"),Rect2(875,185,96,44),21,RUST)
	var motifs:=[L("花","Flower"),L("羽毛","Feather"),L("灯塔","Lighthouse"),L("信封","Envelope")]
	for i in 4:
		var press:=action("Block%d"%i,"",Rect2(888,244+i*86,68,70),_select_block.bind(i))
		press.accessibility_name=motifs[i]
		press.tooltip_text=motifs[i]
		press.draw.connect(_paint_block.bind(press,i))
	caption(L("小镇风景","Town scenes"),Rect2(1203,184,196,44),22,RUST)
	for i in Craft.ART.size():
		var id:String=Craft.ART[i]
		var plate:Texture2D=sketch.plate(id)
		if plate==null:continue
		var piece:=action("Plate"+id,"",Rect2(1216+97*(i%2),244+112*(i/2),85,98),_paste.bind(id))
		piece.accessibility_name=Craft.VIEWS[id][3 if en else 2]
		piece.tooltip_text=piece.accessibility_name
		piece.draw.connect(_paint_piece.bind(piece,plate,id))
		piece.texture_filter=TEXTURE_FILTER_LINEAR
	# A short, tool-specific hint sits below the tools instead of over the paper.
	var kinds:=["pen","eraser","hole","thread","cut","stamp"]
	for j in kinds.size():
		var kind:String=kinds[j]
		var button:=action("Tool"+kind,"",Rect2(229+j*86,462,79,85),choose_tool.bind(kind))
		button.accessibility_name=w("craft."+kind)
		button.tooltip_text=button.accessibility_name
		button.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		button.draw.connect(_tool_ink.bind(button,kind,j))
	var guidance:=caption("",Rect2(220,562,526,52),22,GREEN)
	guidance.name="InHand"
	guidance.add_theme_font_override("font",Craft.HAND)
	action("Undo",w("common.undo"),Rect2(568,381,83,58),sketch.undo).add_theme_font_size_override("font_size",18)
	action("Redo",w("common.redo"),Rect2(657,381,85,58),sketch.undo.bind(true)).add_theme_font_size_override("font_size",18)
	action("Flip",L("翻面","Turn over"),Rect2(862,633,117,56),_turn_mark).add_theme_font_size_override("font_size",19)
	action("ArtExport",w("export.title"),Rect2(862,697,117,56),export_bookmark).add_theme_font_size_override("font_size",19)
	# Only the old shelf copies lack a matching thumbnail to tap again.
	if sketch.design.get("plate","") in Craft.LEGACY_ART:
		action("LiftLegacy",L("取下旧画","Lift old print"),Rect2(1208,568,198,46),func():_paste(sketch.design.plate))
	action("LiftSlip",L("取下题赠","Lift quote"),Rect2(1208,617,198,52),sketch.remove_imprint)
	if draft.get("book","")!="":
		action("Detach",L("从书中取出","Unclip"),Rect2(1208,683,198,52),detach)
	row("Finish",w("craft.finish"),640,finish_craft.bind(false))
	if route.id!="" and route.has("anchor") and not route.anchor.is_empty():
		row("Place",w("read.bookmark"),706,finish_craft.bind(true))
	else:row("Copy",w("common.copy"),706,copy_craft)
	for id:String in ["LiftSlip","Detach","ArtExport","Flip","Undo","Redo"]:
		var b:=canvas.get_node_or_null(id) as Button
		if b:
			b.add_theme_font_override("font",UI.ACTION_FONT)
			b.add_theme_font_size_override("font_size",19)
	for tag in ["Finish","Copy","Place"]:
		var entry:=canvas.get_node_or_null(tag) as Button
		if entry:entry.add_theme_font_override("font",UI.ACTION_FONT)
	sketch.edited.connect(func():
		draft.design=sketch.design
		_mark_sync()
		changed())
	save_draft=func():return lib.store("bookmarks",key,draft.duplicate(true))
	_mark_sync()

func _work_sound(action_name:String)->void:
	# This is the action that actually committed, independent of what tool
	# happens to be selected during paste, stock changes or undo.
	match action_name:
		"draw":bench_sound.play("PENCIL_DRAW",.68)
		"writing":bench_sound.play("WRITE_INK",.48)
		"eraser":bench_sound.play_pen("erase",.42)
		"cut":bench_sound.play("KNIFE_SLICE",1.)
		"stamp":cue.emit("stamp")
		"hole":cue.emit("letter_wood")
		"tie":cue.emit("cord_friction")
		"untie":cue.emit("cord_release")
		"stock","mount","redo":cue.emit("letter_slide")
		"undo","lift":cue.emit("letter_lift")
		"miss":
			cue.emit("paper_touch")
			var hint:=canvas.get_node("InHand") as Label
			hint.text=L("点一下绳结，就能解开。","Tap the knot to untie it.") if sketch.design.thread else L("线头要穿进小孔里。","Bring the ribbon to the punched hole.")
		_:cue.emit("paper_touch")

func _paint_stock(b:Button,i:int)->void:
	var active:=i==int(sketch.design.paper)
	var sheet:=Rect2(3,1 if active or b.is_hovered() else 5,52,48)
	var cut:=Craft.PAPER
	cut.size.y=524.
	b.draw_texture_rect_region(Craft.PAPERS,Rect2(sheet.position+Vector2(2,3),sheet.size),cut,Color("4b301636"))
	b.draw_texture_rect_region(Craft.PAPERS,sheet,cut,Craft.tint(i))
	if active:b.draw_texture_rect(Print.Cuts.icon("check"),Rect2(14,10,31,31),false,GREEN)

func _paint_pad(b:Button,i:int)->void:
	var active:bool=i==sketch.ink
	# Preserve the glass and paper highlights while changing the cap and ink.
	var y:=0 if active or b.is_hovered() else 4
	var dye:=Color(Craft.INKS[i])/Color("33565b")
	b.draw_texture_rect_region(Craft.TOOLS,Rect2(6,y,42,13),Rect2(60,869,305,94),dye)
	b.draw_texture_rect_region(Craft.TOOLS,Rect2(6,y+13,42,34),Rect2(60,963,305,247))
	b.draw_texture_rect_region(Craft.TOOLS,Rect2(11,y+25,32,18),Rect2(94,1050,237,130),dye)
	if active:b.draw_texture_rect(Print.Cuts.icon("check"),Rect2(16,23,22,22),false,Color("fff5da"))

func _paint_block(b:Button,i:int)->void:
	var active:bool=sketch.tool=="stamp" and sketch.block==i
	var lift:float=5. if active or b.is_hovered() else 0.
	b.draw_texture_rect(Print.Cuts.icon(Craft.BLOCKS[i]),Rect2(10,10-lift,48,48),false,Color(Craft.INKS[sketch.ink]))
	if active:b.draw_texture_rect(Print.Cuts.icon("check"),Rect2(44,50,24,24),false,GREEN)

func _paint_piece(b:Button,picture:Texture2D,id:String)->void:
	var active:bool=sketch.design.get("plate","")==id
	var mount:=Rect2(1,-2 if b.is_hovered() or active else 2,83,96)
	var stock:=Craft.PAPER
	stock.size.y=308.
	b.draw_texture_rect_region(Craft.PAPERS,mount,stock)
	var inset:=mount.grow(-5)
	b.draw_texture_rect_region(picture,inset,Craft.Plates.crop(picture,inset.size,false,id))
	if active:
		var tick:=Print.Cuts.icon("check")
		b.draw_texture_rect(tick,Rect2(57,67,25,25),false,INK)
		b.draw_texture_rect(tick,Rect2(57,65,25,25),false,Color("fff9de"))

func _tool_ink(b:Button,kind:String,index:int)->void:
	var selected:bool=sketch.tool==kind
	var ink:=RUST if b.is_hovered() else GREEN if selected else INK
	var cut:Rect2=Craft.TOOL_CUTS[index]
	var extent:=cut.size*(48./maxf(cut.size.x,cut.size.y))
	var center:=Vector2(38,20 if selected or b.is_hovered() else 25)
	b.draw_texture_rect_region(Craft.TOOLS,Rect2(center-extent*.5,extent),cut)
	var name_en:String=["Pen","Eraser","Punch","Ribbon","Cut","Stamp"][index]
	b.draw_string(UI.ACTION_FONT,Vector2(0,71),name_en if en else w("craft."+kind),HORIZONTAL_ALIGNMENT_CENTER,79,18,ink)
	if selected:b.draw_texture_rect(Print.Cuts.icon("check"),Rect2(56,1,22,22),false,GREEN)

func _swap_mark()->void:
	if not turn_pending:return
	turn_pending=false
	sketch.face=1-sketch.face
	sketch.last_input=-1000
	_mark_sync()

func _settle_mark()->void:
	if flip_motion and flip_motion.is_valid():flip_motion.kill()
	flip_motion=null
	if not is_instance_valid(sketch):return
	_swap_mark()
	sketch.scale=Vector2.ONE

func _turn_mark()->void:
	_settle_mark()
	sketch.cancel()
	turn_pending=true
	cue.emit("journal_turn")
	if sketch.reduced:
		_swap_mark()
		return
	flip_motion=sketch.create_tween().set_trans(Tween.TRANS_SINE)
	flip_motion.tween_property(sketch,"scale:x",.06,.074).set_ease(Tween.EASE_IN)
	flip_motion.tween_callback(_swap_mark)
	flip_motion.tween_property(sketch,"scale:x",1.,.11).set_ease(Tween.EASE_OUT)

func _paste(id:String)->void:
	_settle_mark()
	if sketch.face!=0:
		turn_pending=true
		_swap_mark()
	sketch.mount_print(id)

func _dip(i:int)->void:
	sketch.cancel()
	sketch.ink=i
	if sketch.tool not in ["pen","stamp","thread"]:sketch.tool="pen"
	_mark_sync()
	cue.emit("paper_touch")

func _select_block(i:int)->void:
	sketch.cancel()
	sketch.tool="stamp"
	sketch.block=i
	_mark_sync()
	cue.emit("letter_wood")

func _mark_sync()->void:
	if canvas.has_node("LiftLegacy"):
		canvas.get_node("LiftLegacy").visible=sketch.design.get("plate","") in Craft.LEGACY_ART
	canvas.get_node("LiftSlip").visible=sketch.design.has("imprint")
	canvas.get_node("ArtExport").tooltip_text=L("正反两面存成一张图","Save both sides in one image") if sketch.design.has("imprint") else L("保存这一面","Save this side")
	for tag in ["Undo","Redo"]:
		var entry:=canvas.get_node(tag) as Button
		entry.disabled=sketch.before.is_empty() if tag=="Undo" else sketch.after.is_empty()
		entry.visible=not entry.disabled
	var words:=canvas.get_node("BookmarkText") as LineEdit
	var content:String=sketch.design.words[sketch.face]
	if words.text!=content:words.text=content
	var face_name:=canvas.get_node_or_null("CraftFace") as Label
	if face_name:face_name.text=w("craft.front" if sketch.face==0 else "craft.reverse")
	var notes:={
		"pen":L("按住画一笔，或从右边选一张小画。","Drag to draw, or pick a scene on the right."),
		"stamp":L("选一枚印章，按在纸面上。","Pick a stamp and press it onto the paper."),
		"eraser":L("点一下擦一笔，拖动可以连着擦。","Tap one mark, or drag across several."),
		"hole":L("在纸上打孔，离边缘留一点距离。","Punch a hole a little way in from the edge."),
		"thread":L("点孔眼，解下丝带。","Tap the eyelet to untie the ribbon.") if sketch.design.thread else L("点孔眼，把丝带穿进去。","Tap the eyelet to thread the ribbon."),
		"cut":L("在书签下沿，顺着虚线横着剪。","Cut across the dotted line near the foot.")}
	if sketch.design.get("plate","") in Craft.ART:
		notes.pen=L("按住画一笔。再点选中的小画就能揭下。","Drag to draw. Tap the chosen print again to lift it.")
	var hint:=canvas.get_node("InHand") as Label
	if not sketch.cut_allowed(390 if sketch.design.hole.is_empty() else maxi(390,int(sketch.design.hole[1])+20)):
		notes.cut=L("剪到头了。撤销可以把纸接回来。","No room left to cut. Undo to restore the paper.")
	if sketch.design.hole.is_empty():
		notes.thread=L("先用打孔器在纸上打个孔。","Punch a hole before threading.")
	hint.text=notes[sketch.tool]
	var pt:=22
	while pt>15 and Craft.HAND.get_string_size(hint.text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>516:pt-=1
	hint.add_theme_font_size_override("font_size",pt)
	for b in canvas.get_children():
		if b is Button:b.queue_redraw()
	sketch.queue_redraw()

func choose_tool(kind:String)->void:
	if kind=="paper":sketch.cycle_paper();return
	if kind=="ink":_dip((sketch.ink+1)%4);return
	if kind=="thread" and sketch.design.hole.is_empty():
		notice(w("craft.no_hole"))
		cue.emit("paper_touch")
		return
	sketch.cancel()
	sketch.tool=kind
	_mark_sync()
	cue.emit("paper_touch")

func finish_craft(place:bool)->void:
	if place and draft.get("book","") not in ["",route.id]:
		notice(w("read.bookmark_used"))
		return
	var result:=draft.duplicate(true)
	result.draft=false
	if result.title.strip_edges()=="":result.title=w("craft.untitled")
	if place:
		result.book=route.id
		result.anchor=route.anchor
	if not ok(lib.store("bookmarks",route.key,result),"letter_slot"):return
	dirty=false
	idle.stop()
	if place:
		while not history.is_empty() and history.back().screen!="reader":history.pop_back()
	request_close()
	notice(w("craft.saved"))

func detach()->void:
	draft.erase("book")
	draft.erase("anchor")
	canvas.get_node("Detach").hide()
	changed()
	cue.emit("letter_lift")

func copy_craft()->void:
	if not checkpoint_for_quit():return
	var copy:=draft.duplicate(true)
	copy.erase("book")
	copy.erase("anchor")
	copy.title=(copy.title if copy.title!="" else w("craft.untitled"))+"  ·  2"
	if ok(lib.store("bookmarks",Library.uid(),copy),"paper"):
		request_close()
		notice(w("craft.saved"))

func export_bookmark()->void:
	_settle_mark()
	if not checkpoint_for_quit():return
	var button:Button=canvas.get_node("ArtExport")
	if button.disabled:return
	button.disabled=true
	var viewport:=SubViewport.new()
	viewport.transparent_bg=true
	var snapshot:Dictionary=sketch.design.duplicate(true)
	var sides:int=2 if snapshot.has("imprint") else 1
	var height:=ceili((540.-float(snapshot.cut))*591./180.)
	viewport.size=Vector2i(591 if sides==1 else 1212,height)
	add_child(viewport)
	for i in sides:
		var layer:=Craft.new()
		layer.english=en
		layer.design=snapshot
		layer.face=sketch.face if sides==1 else i
		layer.freeze=true
		viewport.add_child(layer)
		layer.size=Vector2(591,height)
		layer.position.x=i*621.
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if not is_inside_tree():return
	var img:=viewport.get_texture().get_image()
	viewport.queue_free()
	var hole:Array=snapshot.hole
	if not hole.is_empty():
		for i in sides:
			var center:=Vector2i(Vector2(hole[0],hole[1])*591/180)+Vector2i(i*621,0)
			var radius:=12 if snapshot.thread else 19
			for y in range(-radius,radius+1):
				for x in range(-radius,radius+1):
					if x*x+y*y<radius*radius:img.set_pixel(center.x+x,center.y+y,Color.TRANSPARENT)
	var path:=Export.image_file(img,"png")
	if not is_instance_valid(button) or not button.is_inside_tree():return
	button.disabled=false
	if not path.is_empty():cue.emit("letter_slot")
	result_path(path)


func items()->void:
	var table:String=route.table
	var key:String={"marks":"personal.notes","works":"personal.works","bookmarks":"personal.bookmarks","outbox":"shop.mail","recommendations":"shop.readers","history":"loan.history"}[table]
	head(w(key),w("common.private"))
	var source:Variant=lib.data[table]
	var keys:Array=range(source.size()) if table=="history" else source.keys()
	keys.reverse()
	# A withdrawn title can still have loans in an older profile. Keep the save intact.
	if table=="history":
		keys=keys.filter(func(k):return BOOKS.has(source[k].book))
	if table=="marks":
		keys=keys.filter(func(k):return source[k].get("kind")=="verso" or source[k].get("anchor",{}).get("language","zh")==("en" if en else "zh"))
	if table=="works":
		row("NewWork",w("write.new"),240,go.bind("writing"))
		keys.erase("101")
	elif table=="bookmarks":row("NewMark",w("craft.make"),239,go.bind("box"))
	elif table in ["outbox","recommendations"]:
		label(w("community.disabled"),Rect2(266,228,442,168),22)
		row("AddDraft",w("rec.new" if table=="recommendations" else "mail.title"),459,go.bind("index" if table=="recommendations" else "mail"))
	if keys.is_empty():label(w("common.empty"),Rect2(883,269,411,124))
	var start:=paginate(keys.size(),5)
	for j in mini(keys.size()-start,5):
		var k:Variant=keys[start+j]
		var item:Dictionary=source[k]
		var y:=222+j*90
		if table=="history":
			label(volume(item.book).title+"\n"+item.date+"  ·  "+w("loan.borrow" if item.borrow else "loan.return"),Rect2(886,y,442,87),20)
			continue
		var title:String=item.get("title","")
		if title=="":title=w("craft.untitled" if table=="bookmarks" else "write.untitled")
		if table in ["marks","outbox","recommendations"]:
			title=item.body if item.body!="" else item.get("quote","")
			if title=="":title=w("mail.local")
		var entry:=row("Item"+str(j),title.replace("\n"," ").left(29),y,open_item.bind(table,k),true)
		entry.tooltip_text=title.left(1000)
		var subtitle:String=w("common.draft") if item.get("draft",false) else w("common.private")
		if item.has("id") and BOOKS.has(item.id):subtitle=volume(item.id).title
		if table=="outbox":subtitle=w("mail.local")
		if table=="bookmarks":_shelf_mark(entry,item)
		label(subtitle,Rect2(931 if table=="bookmarks" else 885,y+48,401 if table=="bookmarks" else 447,39),16,RUST)

func open_item(table:String,k:String)->void:
	match table:
		"works":go("writing",{"key":k})
		"bookmarks":edit_craft(k)
		_:
			var item:Dictionary=lib.data[table][k].duplicate(true)
			if item.get("kind")=="verso" and SLIPS.has(item.id):
				go("slip",{"id":item.id,"key":k,"back":true})
				return
			item.key=k
			go({"marks":"note","recommendations":"rec","outbox":"mail"}[table],item)

func compose()->void:
	var table:String={"note":"marks","rec":"recommendations","mail":"outbox"}[route.screen]
	route.key=route.get("key",Library.uid())
	var key:String=route.key
	var book:String=route.get("id","")
	var title:String=volume(book).title if BOOKS.has(book) else w("mail.title" if book.is_empty() else "common.private")
	head(title,w("common.private"))
	var prompt:String=w({"note":"read.note","rec":"rec.why","mail":"mail.message"}[route.screen])
	label(route.get("quote","").left(128) if route.get("quote","")!="" else prompt,Rect2(266,242,447,271),21)
	draft=route.duplicate(true)
	draft.erase("screen")
	draft.body=route.get("body","")
	var box_edit:=input("Message",Rect2(882,237,438,314),draft.body,prompt,true)
	box_edit.text_changed.connect(func():draft.body=box_edit.text;route.body=draft.body;changed())
	save_draft=func():return lib.store(table,key,draft.duplicate(true))
	row("Include",w("personal.add101"),558,func():add_101(draft.body))
	row("Remove",w("common.delete"),618,go.bind("remove",{"table":table,"key":key}))
	if table=="marks" and can_read(book) and draft.has("anchor"):row("ReturnToMark",w("read.bookmark_jump"),678,func():
		if not checkpoint_for_quit():return
		read_book(book,draft.anchor))
	row("SaveMessage",w("common.draft"),570,func():
		if table=="recommendations" and (draft.body.strip_edges()=="" or draft.body.length()>500):
			notice(L("推荐语请写 1–500 字。","Write 1–500 characters."))
			return
		changed()
		if checkpoint_for_quit():
			request_close()
			notice(w("mail.local" if table=="outbox" else "common.saved")),true)
	row("ExportNote",w("export.title"),634,func():go("formats",{"title":w("personal.notes"),"author":"","pages":[draft.body]}),true)

func confirm_remove()->void:
	head(w("common.delete_q"))
	row("Confirm",w("common.confirm"),321,func():
		if ok(lib.store(route.table,route.key,null)):
			history.pop_back()
			request_close())
	row("Cancel",w("common.cancel"),419,request_close)

func add_101(body:String)->void:
	if body.strip_edges().is_empty():notice(w("common.empty"));return
	var work:Dictionary=lib.data.works.get("101",new_work(w("shop.101"))).duplicate(true)
	if work.pages==[""]:work.pages=[]
	work.pages.append(body)
	if ok(lib.store("works","101",work),"paper"):notice(w("common.saved"))


func new_work(title:String)->Dictionary:
	return {"title":title,"author":"","pages":[""],"versions":[],"draft":true,"genre":0}

func writing()->void:
	route.key=route.get("key",Library.uid())
	var key:String=route.key
	var title:=w("shop.101") if key=="101" else ""
	if route.get("zine",false):title=w("shop.voices")
	draft=lib.data.works.get(key,new_work(title)).duplicate(true)
	var p:=clampi(int(route.get("p",0)),0,draft.pages.size()-1)
	route.p=p
	head(w("write.title"),L("第 %d 页","Page %d")%(p+1))
	var name_field:=input("WorkName",Rect2(267,225,432,56),draft.title,w("write.untitled"))
	name_field.max_length=72
	var author:=input("Byline",Rect2(267,301,432,55),draft.author,w("write.author"))
	author.max_length=48
	var editor:=input("Manuscript",Rect2(878,228,454,392),draft.pages[p],w("write.text"),true)
	name_field.text_changed.connect(func(s):draft.title=s;changed())
	author.text_changed.connect(func(s):draft.author=s;changed())
	editor.text_changed.connect(func():route.erase("confirm");draft.pages[p]=editor.text;changed())
	save_draft=func():return lib.store("works",key,draft.duplicate(true))
	var genres:=L("小说,随笔,诗歌,信件,漫画,图文书,独立小志,菜谱,旅行手记,幽默读物,生活指南,日记,自由创作,科普,攻略","Fiction,Essays,Poetry,Letters,Comics,Illustrated books,Zines,Recipes,Travel notes,Humour,Guides,Journal,Freeform,Science,Walkthroughs").split(",")
	row("Genre",w("write.type")+"   ·   "+genres[int(draft.genre)],367,func():
		draft.genre=(int(draft.genre)+1)%genres.size()
		changed()
		redraw())
	row("Keep",w("common.draft"),419,func():
		changed()
		if checkpoint_for_quit():notice(w("common.saved")))
	row("Preview",w("write.preview"),469,show_work.bind("preview"))
	row("Export",w("export.title"),519,show_work.bind("formats"))
	row("Bind",w("write.print"),569,show_work.bind("binding"))
	if key!="101":row("Add101",w("personal.add101"),619,func():add_101(draft.pages[p]))
	if draft.versions.size()>0:row("Revisions",L("已装订版本","Bound editions"),671,show_work.bind("preview",0))
	if p>0:
		action("BackPage","◀",Rect2(860,641,70,48),page_edit.bind(-1))
		action("Reorder",L("前移","Move up"),Rect2(930,642,124,48),page_edit.bind(-2))
	if p+1<draft.pages.size():action("ForwardPage","▶",Rect2(1264,641,70,48),page_edit.bind(1))
	action("NewPage",w("write.addpage"),Rect2(1055,641,190,48),page_edit.bind(2))
	action("Duplicate",w("write.duplicate"),Rect2(865,694,209,46),page_edit.bind(3))
	if draft.pages.size()>1:action("DeletePage",w("write.deletepage"),Rect2(1086,694,244,46),page_edit.bind(4))

func page_edit(op:int)->void:
	var p:int=route.p
	if p<0 or p>=draft.pages.size():return
	if (op in [-1,-2] and p==0) or (op==1 and p+1>=draft.pages.size()):return
	if op==4 and draft.pages.size()<=1:return
	var previous:Array=draft.pages.duplicate()
	var unsaved:=dirty
	match op:
		-1,1:route.p+=op
		-2:
			draft.pages.insert(p-1,draft.pages.pop_at(p))
			route.p-=1
		2,3:
			draft.pages.insert(p+1,draft.pages[p] if op==3 else "")
			route.p+=1
		4:
			if not route.get("confirm",false):
				route.confirm=true
				notice(L("再按一次删除这一页。","Press again to delete this page."))
				return
			draft.pages.remove_at(p)
	route.erase("confirm")
	changed()
	if not checkpoint_for_quit():
		# The editor still has a callback for the original page index.
		draft.pages=previous
		route.p=p
		dirty=unsaved
		return
	draw_page()

func show_work(screen:String,version:=-1)->void:
	changed()
	if not checkpoint_for_quit():return
	var args:=draft.duplicate(true)
	args.key=route.key
	args.version=version
	go(screen,args)

func preview()->void:
	var version:=int(route.version)
	var doc:Dictionary=route if version<0 else route.versions[version]
	var p:=paginate(doc.pages.size(),1)
	head(doc.title if doc.title!="" else w("write.untitled"),str(p+1))
	label(doc.author,Rect2(266,233,435,150),22)
	var text:=RichTextLabel.new()
	text.text=doc.pages[p]
	text.selection_enabled=true
	text.add_theme_color_override("default_color",INK)
	text.add_theme_font_size_override("normal_font_size",24)
	UI.place(text,canvas,Rect2(885,234,443,423))
	if version>=0:
		row("Version",L("第 %d 版   ›","Edition %d   ›")%(version+1),436,func():route.version=(version+1)%route.versions.size();route.p=0;draw_page())
	else:row("BindNow",w("write.bind"),445,save_edition)
	row("SaveAs",w("export.title"),530,go.bind("formats",doc))

func bind_pages()->void:
	var count:int=route.pages.size()
	var total:=count+posmod(-count,4)
	var step:=int(route.get("step",0))
	head(L("骑马订","Saddle stitch"),L("印张","Printer’s sheets") if step<2 else L("封面","Cover"))
	label(route.title if route.title!="" else w("write.untitled"),Rect2(268,224,446,88),26,GREEN)
	var caption:=L("%d 页正文，%d 张纸。","%d pages on %d sheets.")%[count,total/4]
	if total>count:caption+="\n"+w("write.blank").format({"count":total-count})
	label(caption,Rect2(268,316,444,111),20)
	label([L("对折","Folding"),L("套页","Nesting"),L("装订","Stitching"),L("成册","Bound")][step]+"   ·   %d / 4"%(step+1),Rect2(273,428,411,41),19,RUST)
	var verbs:=[w("write.fold"),L("按页码套好","Nest the sheets"),L("沿书脊钉两针","Staple the spine"),L("收进我的作品","Save this edition")]
	var take:=action("BindStep",str(verbs[step]),Rect2(269,481,418,74),func():
		if step==3:save_edition()
		else:
			route.step=step+1
			cue.emit(["letter_fold","letter_slide","stamp"][step])
			draw_page())
	Print.tab(take,Color("bdd1b3"))
	if step<3:row("SkipBind",L("直接装订成册","Bind in one step"),600,save_edition)
	if step<2:
		label(L("纸张","Sheet"),Rect2(878,221,79,51),17,RUST,true)
		label(L("正面","Front"),Rect2(969,221,160,51),18,RUST,true)
		label(L("背面","Back"),Rect2(1164,221,160,51),18,RUST,true)
		var start:=paginate(total/4,4)
		for i in range(start,mini(start+4,total/4)):
			var a:=total-2*i
			var b:=1+2*i
			var y:=277+(i-start)*96
			label("%02d"%(i+1),Rect2(875,y,79,73),20,INK,true)
			for face in 2:
				var x:=963+face*194
				var pair:Array=[a,b] if face==0 else [b+1,a-1]
				var board:=_print_sheet(step,Rect2(x+7,y-6,142,87))
				for n in 2:
					var f:=L("空白","Blank") if pair[n]>count else str(pair[n])
					Print.print_on(board,f,Rect2(n*65+6,0,64,78),16,RUST if pair[n]>count else GREEN)
	else:
		var face:=_print_sheet(step,Rect2(951,230,310,416))
		face.name="StitchedCover"
		_impress(face,route.title if route.title!="" else w("write.untitled"),Rect2(62,88,210,145),26)
		_impress(face,route.author,Rect2(62,242,208,56),18)
		if step==3:
			# A second fastener, tied to this page so leaving it stops the sound.
			var staple:=face.create_tween()
			staple.tween_interval(.144)
			staple.tween_callback(func():
				if face.is_inside_tree():cue.emit("stamp"))

func _print_sheet(step:int,box:Rect2)->TextureRect:
	var region:=AtlasTexture.new()
	if step<2:
		region.atlas=Craft.TOOLS
		region.region=Rect2(841,898,394,306)
	else:
		region.atlas=Binding.Jacket.TOWN
		region.region=Binding.Jacket.BOARDS[0]
	region.filter_clip=true
	var page:=art(region,box)
	if step==3:
		for y:int in [76,261]:
			var stitch:=AtlasTexture.new()
			stitch.atlas=preload("res://scripts/rebuild/authored_bitmap.gd").texture("res://assets/authoring/grandmother_letter/cord_layers.png")
			stitch.region=Rect2(6,58,23,150)
			var thread:=art(stitch,Rect2(20,y,9,55),page)
			thread.mouse_filter=MOUSE_FILTER_IGNORE
			thread.self_modulate=Color("fff1dc")
	page.mouse_filter=MOUSE_FILTER_IGNORE
	if step>0 and not lib.data.settings.get("reduce",false):
		page.pivot_offset=page.size*.5
		var seat:=page.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if step<3:
			seat.set_parallel()
			seat.tween_property(page,"position",box.position,.21).from(box.position+Vector2(6,-10))
			seat.tween_property(page,"rotation",0.,.18).from(.034)
		else:
			for i in 2:
				seat.tween_property(page,"scale",Vector2.ONE*.989,.044)
				seat.tween_property(page,"scale",Vector2.ONE,.1)
	return page

func _impress(parent:Control,copy:String,box:Rect2,pt:int)->void:
	var line:=Print.print_on(parent,copy,box,pt,GOLD)
	line.add_theme_font_override("font",Editions.FACE)
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	while pt>12 and Editions.FACE.get_multiline_string_size(copy,HORIZONTAL_ALIGNMENT_CENTER,box.size.x-4,pt).y>box.size.y-6:
		pt-=1
	line.add_theme_font_size_override("font_size",pt)
	line.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	line.size=box.size

func save_edition()->void:
	var work:Dictionary=lib.data.works[route.key].duplicate(true)
	work.versions.append({"title":work.title,"author":work.author,"pages":work.pages.duplicate(),"date":Time.get_date_string_from_system()})
	work.draft=false
	if ok(lib.store("works",route.key,work),"letter_slot" if int(route.get("step",0))==3 else "letter_fold"):
		request_close()
		notice(L("小册子做好了。","Your booklet is ready."))

func formats()->void:
	head(w("export.title"),w("export.format"))
	label(w("export.rights")+"\n\n"+w("export.txt_loss"),Rect2(263,246,442,276),22)
	for j in 4:
		var fmt:String=["txt","md","html","docx"][j]
		row("Export"+fmt,fmt.to_upper(),236+78*j,write_export.bind(fmt),true)

func write_export(fmt:String)->void:
	var title:String=route.title if route.title!="" else w("write.untitled")
	result_path(Export.generate(title,route.author,route.pages,fmt))

func result_path(path:String)->void:
	if path=="":notice(w("export.failed"),true)
	else:notice(w("export.done").format({"path":path}),true)
