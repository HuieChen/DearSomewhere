extends "../postal_desk.gd"
const Folio=preload("folio.gd")
const Leaves=preload("leaves.gd")
const PAGE=Rect2(578,143,400,562)
const PAPER=preload("res://extensions/collage_letter/scripts/letter_paper.gd")
var session
var ending:=false
var original:Dictionary={}
var folio
var front
var back
var sheet:SubViewport
var sheet_frame:SubViewportContainer
var editor:TextEdit
var address:LineEdit
var paper:Control
var controls:Control
var history:Array=[]
var future:Array=[]
var review:=false
var reading:=false
var shelf_index:=-1
var reading_page:=0
var busy_save:=false
var text_time:=0
var menu:="main"
var changed_since_save:=false
var timer_notice:=0
var bottle
var box
var scene_copy
var private_note:=""
var first_open:=true

func _ready()->void:
	ending=session.context=="ending_compose"
	if ending:
		original=session.story.journey.work("somewhere").get("answer",{}).duplicate(true)
		state.draft=original.get("workbench",{}).duplicate(true)
		private_note=session.story.journey.state.get("private_sheet","")
		Text.locale=str(get_meta("workshop_locale","zh"))
		audio=preload("res://extensions/collage_letter/scripts/audio_manager.gd").new()
		add_child(audio)
		delay=Timer.new();delay.one_shot=true;delay.wait_time=.7;add_child(delay);delay.timeout.connect(save_game)
		load_page()
	else:super._ready()

func load_page()->void:
	history.clear();future.clear()
	review=false;reading=false;menu="main"
	super.load_page()

func is_story_job()->bool:return Source.CASES.has(active_letter())

func work()->Dictionary:
	return state.archive[shelf_index].work if reading else draft()
func leaf()->Dictionary:return work().pages[page_index()]
func page_index()->int:return reading_page if reading else int(draft().get("current",0))
func fresh(words:="")->Dictionary:return {"text":words,"layers":[],"point":21,"paper":1}
func initialize()->void:
	if draft().has("pages"):return
	var words:String=original.get("text",draft().get("typed_body",""))
	draft().pages=[fresh(words)]
	draft().pages[0].paper=draft().get("paper_style",1)
	draft().current=0
	draft().recipient=original.get("address",original.get("recipient",""))
	draft().myself=original.get("self_addressed",false)
	draft().format_version=2

func _draw()->void:
	if is_story_job():super._draw();return
	Desk.draw_surface(self,is_instance_valid(packing))
	if is_instance_valid(packing):return
	for i in 3:
		var r:=Rect2(0,159+186*i,1440,183)
		draw_rect(r,Color(["914d2b","8d4927","894526"][i]))
		draw_line(r.position,r.position+Vector2(1440,0),Color("ab6237"),2)
		for j in 5:
			var x:=posmod(j*321+i*118,1390)
			draw_line(r.position+Vector2(x,22+28*j),r.position+Vector2(x+91+13*j,22+28*j),Color("6a381c44"),2)
	if is_instance_valid(bottle):return
	Ink.shadow(self,PAGE,2.0)
	for i in mini(3,work().get("pages",[]).size()-1):
		draw_rect(Rect2(PAGE.position+Vector2(7,4)*(i+1),PAGE.size),Color("dec495"))
	for id:String in ["beads","spoon","candle","seal"]:Tools.paint(self,id,Tools.AREAS[id])
	Supplies.paint_envelope(self,Desk.OUTGOING,str(work().get("envelope_stock","cream")))

func surface_tools()->void:
	if is_story_job():super.surface_tools();return
	if is_instance_valid(ui):remove_child(ui);ui.queue_free()
	ui=Control.new();ui.size=Desk.SURFACE.size;ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	if is_instance_valid(packing):return
	initialize()
	composer.hide();tape_work.hide()
	folio=Folio.new();folio.name="MaterialFolio";folio.office=self;ui.add_child(folio)
	sheet_frame=SubViewportContainer.new()
	sheet_frame.position=PAGE.position;sheet_frame.size=PAGE.size
	ui.add_child(sheet_frame)
	sheet=SubViewport.new()
	sheet.size=Vector2i(PAGE.size);sheet.disable_3d=true
	sheet.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	sheet_frame.add_child(sheet)
	paper=Control.new();paper.size=PAGE.size;sheet.add_child(paper)
	paper.draw.connect(func():PAPER.sheet(paper,Rect2(Vector2.ZERO,PAGE.size),int(leaf().paper)))
	back=Leaves.new();back.before_text=true;back.office=self;back.size=PAGE.size
	back.mouse_filter=Control.MOUSE_FILTER_IGNORE;sheet.add_child(back)
	editor=TextEdit.new();editor.name="LetterText";editor.position=Vector2(25,27);editor.size=PAGE.size-Vector2(50,54)
	editor.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	for id in ["normal","focus","read_only"]:editor.add_theme_stylebox_override(id,StyleBoxEmpty.new())
	editor.add_theme_font_override("font",FONT)
	editor.add_theme_color_override("font_color",Color("46372d"))
	editor.add_theme_color_override("font_readonly_color",Color("46372d"))
	editor.add_theme_color_override("caret_color",Ink.RED)
	editor.add_theme_color_override("selection_color",Color("b88c7555"))
	editor.add_theme_constant_override("line_spacing",4)
	sheet.add_child(editor)
	editor.text_changed.connect(typed)
	front=Leaves.new();front.name="PaperLayers";front.office=self;front.size=PAGE.size;sheet.add_child(front)
	front.tool="type"
	address=LineEdit.new();address.name="LetterRecipient"
	address.position=Vector2(1110,485);address.size=Vector2(236,44)
	address.add_theme_font_override("font",FONT);address.add_theme_font_size_override("font_size",21)
	address.add_theme_color_override("font_color",Color("58372d"))
	address.add_theme_color_override("font_uneditable_color",Color("58372d"))
	address.add_theme_color_override("font_placeholder_color",Color("875b43"))
	address.placeholder_text=t("写给…","To…")
	address.alignment=HORIZONTAL_ALIGNMENT_CENTER
	for id in ["normal","focus","read_only"]:address.add_theme_stylebox_override(id,StyleBoxEmpty.new())
	ui.add_child(address)
	address.text_changed.connect(func(value):
		if not reading:
			draft().recipient=value
			edited())
	status=label(ui,"",Rect2(376,106,688,37),20,Ink.IVORY)
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_constant_override("outline_size",4)
	status.add_theme_color_override("font_outline_color",Color("653721"))
	bind_page()
	if first_open:
		first_open=false
		if ending:editor.grab_focus()

func bind_page()->void:
	front.selected=-1;front.active=false;front.pending={};front.stroke.clear()
	editor.text=leaf().text
	editor.add_theme_font_size_override("font_size",int(leaf().point))
	editor.scroll_vertical=0
	editor.set_caret_line(editor.get_line_count()-1)
	editor.set_caret_column(editor.get_line(editor.get_caret_line()).length())
	if is_instance_valid(scene_copy):sheet.remove_child(scene_copy);scene_copy.queue_free()
	if page_index()==0 and (not work().get("pieces",[]).is_empty() or not work().get("studio_png","").is_empty()):
		scene_copy=Composer.new()
		scene_copy.read_only=true;scene_copy.paper_style=leaf().paper
		scene_copy.custom_stock=int(work().get("custom_stock",-1))
		scene_copy.scale=PAGE.size/Composer.PAGE.size;scene_copy.position=-Composer.PAGE.position*scene_copy.scale
		sheet.add_child(scene_copy);sheet.move_child(scene_copy,1)
		scene_copy.install_studio(work().get("studio_png",""));scene_copy.restore(work().get("pieces",[]))
	address.text=t("自己","Myself") if work().myself else work().recipient
	paper.queue_redraw()
	refresh()
	queue_redraw()

func message(value:String)->void:
	status.text=value
	timer_notice+=1
	var ticket:=timer_notice
	await get_tree().create_timer(3.2).timeout
	if is_inside_tree() and is_instance_valid(status) and ticket==timer_notice:status.text=""

func record()->void:
	if reading:return
	history.append(draft().duplicate(true))
	if history.size()>40:history.pop_front()
	future.clear()
	text_time=0

func undo(redo:=false)->void:
	var src:=future if redo else history
	if src.is_empty() or reading:return
	var dst:=history if redo else future
	dst.append(draft().duplicate(true))
	state.draft=src.pop_back()
	text_time=0
	bind_page();edited()

func typed()->void:
	if reading or review or leaf().text==editor.text:return
	if Time.get_ticks_msec()-text_time>650 or text_time==0:record()
	text_time=Time.get_ticks_msec()
	leaf().text=editor.text
	edited()

func edited()->void:
	draft().erase("folding")
	changed_since_save=true
	defer_save()
	queue_redraw()

func answer()->Dictionary:
	var a:=original.duplicate(true)
	var words:=PackedStringArray()
	for page in draft().pages:words.append(page.text)
	a.text="\n".join(words)
	a.self_addressed=draft().myself
	a.address=draft().recipient
	a.recipient="Myself" if a.self_addressed else a.address
	a.workbench=draft().duplicate(true)
	a.picked=a.self_addressed or not a.address.is_empty()
	return a

func save_game()->bool:
	if is_story_job():return super.save_game()
	if busy_save:return false
	delay.stop()
	var ok:bool
	if ending:
		if session.story.journey.token()!="somewhere:0":return false
		ok=session.story.journey.remember("somewhere","answer",answer())
	else:ok=write_state()
	if not ok:message(t("未能保存，请重试。","Save failed. Try again."))
	else:changed_since_save=false
	return ok

func insert(id:String,at:Vector2)->void:
	if review:return
	var tex:Texture2D=folio.texture(id)
	if not tex:return
	record()
	var dims:=tex.get_size()*175/maxf(tex.get_width(),tex.get_height())
	leaf().layers.append({"id":id,"at":[at.x,at.y],"dims":[dims.x,dims.y],"zoom":1.0,"angle":0.0,"masks":[]})
	var recent:Array=state.get("recent",[])
	recent.erase(id);recent.push_front(id);state.recent=recent.slice(0,30)
	front.selected=leaf().layers.size()-1
	menu="main";front.use("move");edited();audio.play("PAPER_SLIDE")

func page_change(delta:int,extra:=false)->void:
	if editor.has_ime_text():return
	if extra:
		record()
		draft().pages.insert(page_index()+1,fresh())
	var dest:=clampi(page_index()+delta,0,work().pages.size()-1)
	if reading:reading_page=dest
	else:draft().current=dest;defer_save()
	bind_page();audio.play("PAPER_SLIDE")

func change_size()->void:
	record()
	leaf().point={18:21,21:25,25:18}[int(leaf().point)]
	bind_page();edited()

func action(id:String,caption:String,r:Rect2,fn:Callable,light:=true)->Button:
	var b:=button(controls,caption,r,fn,true)
	b.name=id;b.accessibility_name=caption
	if light:_wood_caption(b)
	b.add_theme_font_size_override("font_size",19)
	return b

func row(items:Array,y:float,x:float,w:float)->void:
	for i in items.size():
		var a:Array=items[i]
		var b:=action(a[0],t(a[1],a[2]),Rect2(x+i*w,y,w,45),a[3])
		if a[0]==front.tool or a[0]==menu:
			b.add_theme_color_override("font_color",Color("ffc977"))
			b.draw.connect(func():b.draw_line(Vector2(14,41),Vector2(w-14,41),Color("ffc977"),2))

func mode(id:String)->void:
	menu=id
	front.use("move")
func pick_tool(id:String)->void:
	menu="main"
	front.use(id)
	if id=="type":editor.grab_focus()
	if id=="tape":message(t("在纸上拉出胶带，松手贴下。","Drag across the page to lay tape."))

func refresh()->void:
	if not is_instance_valid(front) or not is_instance_valid(ui):return
	back.selected=front.selected;back.travel=front.travel;back.active=front.active;back.tool=front.tool
	front.queue_redraw();back.queue_redraw()
	var typing:bool=front.tool=="type" and not review
	editor.editable=typing;editor.mouse_filter=Control.MOUSE_FILTER_STOP if typing else Control.MOUSE_FILTER_IGNORE
	front.mouse_filter=Control.MOUSE_FILTER_IGNORE if typing or review else Control.MOUSE_FILTER_STOP
	address.editable=not review and not work().myself
	if is_instance_valid(controls):controls.get_parent().remove_child(controls);controls.queue_free()
	controls=Control.new();controls.size=Desk.SURFACE.size;controls.mouse_filter=Control.MOUSE_FILTER_IGNORE;ui.add_child(controls)
	action("PreviousPage","◀",Rect2(610,709,50,46),page_change.bind(-1))
	action("NextPage","▶",Rect2(837,709,50,46),page_change.bind(1))
	var num:=label(controls,"%d / %d"%[page_index()+1,work().pages.size()],Rect2(686,718,128,36),20,Ink.IVORY)
	num.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	if review:
		review_controls()
		return
	action("NewPage","＋",Rect2(900,709,58,46),page_change.bind(1,true))
	action("ForSelf",t("写给别人","Someone") if draft().myself else t("写给自己","To myself"),Rect2(1140,575,174,42),func():
		record();draft().myself=not draft().myself;bind_page();edited())
	if not ending:
		row([["Mail","私人信箱","My mail",archive],["ResidentLetters","委托","Requests",_read_incoming]],647,1024,183)
	elif not private_note.is_empty():
		action("UsePrivateSheet",t("带入阁楼草稿","Use loft draft"),Rect2(1060,643,295,46),func():
			editor.insert_text_at_caret(private_note);typed();pick_tool("type"))
	action("DeskSeal","",Tools.AREAS.seal,preview_work).accessibility_name=t("预览与封装","Review and pack")
	action("StationeryDrawer",t("换信纸 / 信封","Stationery"),Desk.DRAWER_PULL,open_stationery)
	row([["Undo","撤销","Undo",undo],["Redo","重做","Redo",undo.bind(true)],["SaveDraft","保存","Save",func():
		if save_game():message(t("草稿已保存","Draft saved"))]],750,56,125)
	action("CampaignFinish",t("完成","Done"),Rect2(1163,749,182,54),preview_work)
	if not front.pending.is_empty():
		row([["Inside","剪下","Keep",front.confirm.bind(false,false)],["Outside","挖空","Hole",front.confirm.bind(true,false)],["Both","两片","Both",front.confirm.bind(false,true)],["Cancel","取消","Cancel",pick_tool.bind("move")]],111,30,124)
	elif menu=="cut":
		row([["box","矩形","Box",front.use.bind("box")],["free","轮廓","Trace",front.use.bind("free")],["line","直切","Split",front.use.bind("line")],["tear","撕开","Tear",front.use.bind("tear")],["reset","还原","Reset",front.change.bind("reset")],["Exit","返回","Back",pick_tool.bind("move")]],111,21,89)
	elif menu=="layers":
		row([["up","向上","Up"],["down","向下","Down"],["back","字后","Text"],["opacity","透明","Fade"],["copy","复制","Copy"],["lock","锁定","Lock"],["group","编组","Pair"]].map(func(a):return a+[front.change.bind(a[0])]),111,18,76)
		action("ExitLayer","×",Rect2(540,110,38,44),pick_tool.bind("move"))
	elif front.selected>=0:
		row([["smaller","－","−",front.change.bind("smaller")],["larger","＋","+",front.change.bind("larger")],["left","左旋","Left",front.change.bind("left")],["right","右旋","Right",front.change.bind("right")],["cut","剪裁","Cut",mode.bind("cut")],["layers","图层","Layer",mode.bind("layers")],["delete","删除","Del",front.change.bind("delete")]],111,20,76)
		action("Deselect","×",Rect2(550,114,34,39),pick_tool.bind("type"))
	else:
		row([["type","写字","Write",pick_tool.bind("type")],["move","移动","Move",pick_tool.bind("move")],["ink","画笔","Draw",pick_tool.bind("ink")],["tape","胶带","Tape",pick_tool.bind("tape")],["Size","字号","Size",change_size]],111,28,103)
	if front.tool=="ink":
		for i in 4:
			var tint:String=["364556","a03e2d","587757","dda340"][i]
			var b:=action("Ink"+str(i),"",Rect2(1035+i*54,114,50,44),func():front.color=tint;refresh())
			b.draw.connect(func():
				b.draw_circle(b.size*.5,15,Ink.IVORY)
				b.draw_circle(b.size*.5,12 if front.color==tint else 9,Color(tint)))
		action("Width",str(front.width)+" px",Rect2(1260,112,98,45),func():front.width={3:6,6:10,10:3}[front.width];refresh())


func take_supply(kind:String)->void:
	if is_story_job():super.take_supply(kind);return
	record()
	if kind in Supplies.PAPER_STYLES:leaf().paper=Supplies.PAPER_STYLES[kind]
	else:draft().envelope_stock=kind
	close_modal();bind_page();edited();audio.play("PAPER_PICK")

func close_modal()->void:
	super.close_modal()
	if not is_story_job():
		composer.hide();tape_work.hide()

func _unhandled_key_input(event:InputEvent)->void:
	if is_story_job():super._unhandled_key_input(event);return
	if not event is InputEventKey or not event.pressed or event.echo or review or is_instance_valid(modal) or is_instance_valid(packing):return
	if editor.has_focus() or address.has_focus() or folio.query.has_focus():return
	if event.keycode==KEY_DELETE:front.change("delete")
	elif event.ctrl_pressed and event.keycode in [KEY_Z,KEY_Y]:undo(event.keycode==KEY_Y or event.shift_pressed)
	else:return
	get_viewport().set_input_as_handled()

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(front) and not is_story_job() and is_inside_tree():
		folio.cancel();front.cancel()
		if changed_since_save:save_game()

func step_back()->bool:
	if is_story_job():return super.step_back()
	if busy or busy_save:return true
	if is_instance_valid(bottle):close_bottle();return true
	if is_instance_valid(packing):
		draft().folding=packing.snapshot()
		remove_child(packing);packing.queue_free();packing=null
		ui.show();queue_redraw();defer_save()
		return true
	if is_instance_valid(modal):close_modal();return true
	if editor.has_ime_text() or address.has_ime_text():return true
	if not front.pending.is_empty() or front.active or folio.held!="":
		folio.cancel();pick_tool("move");return true
	if review:back_to_edit();return true
	if menu!="main" or front.selected>=0:pick_tool("type");return true
	return false

func preview_work()->void:
	if editor.has_ime_text() or address.has_ime_text() or review:return
	if not save_game():return
	review=true;menu="main"
	editor.release_focus();address.release_focus()
	editor.deselect();address.deselect()
	folio.closed=true;folio.query.hide();folio.layout()
	pick_tool("type")
	audio.play("PAPER_SLIDE")

func back_to_edit()->void:
	reading=false;review=false
	folio.closed=false;folio.layout()
	bind_page()

func review_controls()->void:
	action("Edit",t("返回","Back"),Rect2(31,743,146,56),back_to_edit)
	if reading:
		action("Reply",t("回信","Reply"),Rect2(1110,740,248,57),reply)
		action("Export",t("导出","Export"),Rect2(215,746,155,52),export_work)
	elif ending:
		action("ConfirmFlight",t("折成纸飞机","Fold and fly"),Rect2(1093,740,283,57),finish_story)
	else:
		row([["Envelope","装信封","Envelope",pack],["Bottle","装漂流瓶","Bottle",open_bottle],["Keep","收藏","Keep",keep.bind("letter")],["Future","明年今天","In a year",keep.bind("future")],["Export","导出","Export",export_work]],746,205,198)
		action("NewLetter",t("另写一封","New letter"),Rect2(1213,742,184,51),new_letter)
		action("QuickSeal",t("直接封好","Quick seal"),Rect2(1102,617,262,50),keep.bind("sealed",{"wax":"plain"}))

func has_content()->bool:
	for p in work().pages:
		if not p.text.strip_edges().is_empty() or not p.layers.is_empty():return true
	return not work().get("pieces",[]).is_empty() or not work().get("studio_png","").is_empty()

func ready_to_pack()->bool:
	if has_content():return true
	message(t("先写点什么，或贴一片素材。","Write a line or add a clipping first."))
	return false

func finish_story()->void:
	if busy_save or not ending or not review or session.story.journey.token()!="somewhere:0":return
	var a:=answer()
	if a.text.length()>2000 or a.address.length()>80:
		message(t("正文最多 2000 字，称呼最多 80 字。","Limit 2,000 characters and an 80-character name."));return
	if a.self_addressed:a.address=""
	a.paper_flight=true
	busy_save=true;delay.stop()
	var error:String=await session.story.complete_last_letter(session,a,"post_office")
	if not error.is_empty():
		busy_save=false
		message(session.story.localized_error(error))

func open_bottle()->void:
	if is_instance_valid(bottle) or not ready_to_pack():return
	bottle=preload("bottle.gd").new()
	bottle.office=self;bottle.opening=reading
	bottle.image=sheet.get_texture()
	if reading:
		bottle.kind=int(state.archive[shelf_index].meta.kind)
		bottle.tag=state.archive[shelf_index].meta.tag
	ui.hide()
	add_child(bottle)
	queue_redraw()

func close_bottle()->void:
	remove_child(bottle);bottle.queue_free();bottle=null;ui.show();queue_redraw()

func keep(kind:String,details:Dictionary={})->bool:
	if ending or reading or not ready_to_pack():return false
	if not state.has("archive"):state.archive=[]
	var stamp:=int(Time.get_unix_time_from_system())
	var entry:={"kind":kind,"meta":details,"created":stamp,"work":draft().duplicate(true)}
	if kind=="future":entry.due=stamp+365*86400
	entry.work.erase("folding")
	if not state.archive.is_empty():
		var prev:Dictionary=state.archive.back()
		if prev.kind==kind and prev.work==entry.work and prev.meta==details:
			message(t("已在私人信箱里","Already in your mailbox"));return true
	state.archive.append(entry)
	if not save_game():state.archive.pop_back();return false
	audio.play("PAPER_SLIDE")
	message(t("收在私人信箱里了。","Kept in your private mailbox."))
	return true

func new_letter()->void:
	if has_content() and not keep("draft"):return
	state.draft={}
	initialize();history.clear();future.clear()
	back_to_edit();edited()

func reply()->void:
	var entry:Dictionary=state.archive[shelf_index]
	back_to_edit();new_letter()
	if has_content():return
	draft().reply_to=entry.created
	draft().recipient=entry.work.recipient
	bind_page();edited()

func archive()->void:
	if not save_game():return
	modal=Control.new();modal.name="PrivateMailbox";modal.size=Desk.SURFACE.size;add_child(modal)
	modal.draw.connect(func():
		modal.draw_rect(Desk.SURFACE,Color("25171187"))
		Ink.shadow(modal,Rect2(324,111,796,594),3)
		modal.draw_rect(Rect2(324,111,796,594),Color("f8e9cd")))
	label(modal,t("私人信箱","Private mailbox"),Rect2(383,149,553,46),30)
	button(modal,"×",Rect2(1014,145,56,53),close_modal,true)
	var scroll:=ScrollContainer.new();scroll.position=Vector2(377,216);scroll.size=Vector2(690,364)
	modal.add_child(scroll)
	var stack:=VBoxContainer.new();scroll.add_child(stack)
	var entries:Array=state.get("archive",[])
	for i in range(entries.size()-1,-1,-1):
		var entry:Dictionary=entries[i]
		var title:String={"letter":t("信纸","Letter"),"draft":t("草稿","Draft"),"bottle":t("漂流瓶","Bottle"),"sealed":t("拆信","Unseal"),"future":t("未来信","Future")}[entry.kind]
		var when:String=Time.get_date_string_from_unix_time(int(entry.get("due",entry.created)))
		if entry.get("due",0)>Time.get_unix_time_from_system():title+=t(" · 提前打开"," · Open early")
		var b:=button(stack,title+"    "+when+"    "+str(entry.work.recipient).left(12),Rect2(),read_entry.bind(i),true)
		b.custom_minimum_size=Vector2(665,58);b.name="Read"+str(i)
	if entries.is_empty():label(modal,t("还没有收藏的信。","No saved letters yet."),Rect2(392,271,540,58))
	label(modal,t("线上收发暂不可用。可以先存草稿。","Online mail is unavailable. You can save a draft."),Rect2(380,614,692,59),19)

func read_entry(i:int)->void:
	close_modal()
	reading=true;review=true;shelf_index=i;reading_page=0
	folio.closed=true;folio.query.hide();folio.layout();bind_page()
	if state.archive[i].kind=="bottle":
		await RenderingServer.frame_post_draw
		if is_inside_tree() and reading:open_bottle()

func pack()->void:
	if not ready_to_pack() or is_instance_valid(packing):return
	preview=ImageTexture.create_from_image(sheet.get_texture().get_image())
	packing=Packing.new();packing.name="FoldAndSeal";packing.audio=audio;packing.preview=preview
	packing.paper_style=int(leaf().paper);packing.envelope_stock=draft().get("envelope_stock","cream")
	packing.finished.connect(filed_private)
	ui.hide();add_child(packing)
	packing.restore(draft().get("folding",{}))
	packing.checkpoint.connect(func():draft().folding=packing.snapshot();defer_save())
	queue_redraw()

func filed_private(mark:String)->void:
	var details:={"stamp":mark,"wax":"sprig" if packing.working.impression_good else "partial","depth":packing.working.impression_depth}
	remove_child(packing);packing.queue_free();packing=null
	ui.show();queue_redraw()
	draft().erase("folding")
	keep("sealed",details)

func export_work()->void:
	if busy:return
	if not work().get("pieces",[]).is_empty() or not work().get("studio_png","").is_empty():
		message(t("旧剪贴的许可尚未核实。","Older clippings need a rights check."));return
	busy=true
	controls.hide()
	var old:=page_index()
	var frames:=[]
	for i in work().pages.size():
		if reading:reading_page=i
		else:draft().current=i
		bind_page();controls.hide()
		await RenderingServer.frame_post_draw
		if not is_inside_tree():return
		frames.append(sheet.get_texture().get_image())
	if reading:reading_page=old
	else:draft().current=old
	bind_page()
	var path:=preload("export.gd").write(work(),frames,folio.catalogue)
	busy=false
	if path=="":message(t("导出失败，草稿已保留。","Export failed. Draft retained."))
	else:
		message(path)
		if not "--qa-workbench" in OS.get_cmdline_user_args():OS.shell_open(path)

