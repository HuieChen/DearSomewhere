extends "../postal_desk.gd"
const Coast=preload("tide.gd")
const Shore=preload("shore_mail.gd")
const Folio=preload("folio.gd")
const Leaves=preload("leaves.gd")
const PAGE=Desk.PAGE
const Post=preload("postage.gd")
const StockUI=preload("res://scripts/ui/paper_ui.gd")
const FACES=[preload("res://assets/fonts/grandma_20261205/Xiaolai-Regular.ttf"),preload("res://assets/fonts/handwriting/LXGWWenKaiTC-Regular.ttf"),preload("res://assets/fonts/handwriting/MaShanZheng-Regular.ttf"),preload("res://assets/fonts/ChillRoundF.ttf"),preload("res://assets/fonts/NotoSansSC.ttf")]
var session
var off_duty:=false
var suspended_request:=""
var original:Dictionary={}
var folio
var front
var back
var sheet:SubViewport
var sheet_frame:SubViewportContainer
var editor:TextEdit
var address:LineEdit
var paper:Control
var quill:Tools.Quill
var controls:Control
var history:Array=[]
var future:Array=[]
var review:=false
var reading:=false
var shelf_index:=-1
var reading_page:=0
var busy_save:=false
var save_before_proof:Callable
var text_time:=0
var menu:="main"
var changed_since_save:=false
var pending_sea_scrap:=""
var timer_notice:=0
var bottle
var coast
var sea_button:Button
var open_mail:Control
const Prints=preload("res://scripts/sharing/atelier.gd")
var sharing_print:=false
var other_history:Array=[]
var other_future:Array=[]

# Keep the active private draft and its undo history intact. The printing
# paper is a separate original in this same desk, never a resident's letter.
func draft()->Dictionary:
	return state.sharing_print if sharing_print else super.draft()

func may_print()->bool:
	if off_duty or session.context!="personal_compose" or active_letter()!="own":return false
	var take=session.get("sharing_copy")
	return take is Callable and take.is_valid()

func switch_paper()->void:
	if not may_print() or review or busy_save or is_instance_valid(modal) or unfinished_cut():return
	if front.active or folio.held!="" or folio.corner!=0 or not save_game():return
	if is_instance_valid(quill) and quill.held:quill.cancel()
	if not sharing_print:
		if not state.has("sharing_print"):
			state.sharing_print={"pages":[fresh()],"current":0,"recipient":"","myself":false,"format_version":2}
		if not state.sharing_print is Dictionary or not state.sharing_print.get("pages") is Array or state.sharing_print.pages.is_empty():return
		state.sharing_print.current=clampi(int(state.sharing_print.get("current",0)),0,state.sharing_print.pages.size()-1)
	sharing_print=not sharing_print
	var previous:=history
	history=other_history
	other_history=previous
	previous=future
	future=other_future
	other_future=previous
	text_time=0
	front.tool="type"
	folio.set_meta("sharing_print",sharing_print)
	folio.query.hide()
	folio.closed=true
	folio.layout()
	front.cache.clear()
	back.cache.clear()
	status.hide()
	bind_page()
	editor.clear_undo_history()
	audio.play("PAPER_SLIDE")
# Use the same printed labels as the address slip on the last letter.
# Changing the printed UI face never changes the player's handwriting.
func button(parent:Node,caption:String,r:Rect2,action:Callable,quiet:=false)->Button:
	var b:=super.button(parent,caption,r,action,quiet)
	if caption!="":
		StockUI.apply_button_style(b,quiet)
		b.add_theme_font_size_override("font_size",20)
	return b

func label(parent:Node,caption:String,r:Rect2,point:=20,color:=Color("473b31"))->Label:
	var l:=super.label(parent,caption,r,point,color)
	l.add_theme_font_override("font",StockUI.ACTION_FONT)
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return l

func _ready()->void:
	if session.context in ["bookshop","farewell"]:
		original=session.book_data.duplicate(true)
		state.draft=original.get("workbench",{}).duplicate(true)
		original.text=original.get("body",original.get("text",""))
		Text.locale=str(get_meta("workshop_locale","zh"))
		audio=preload("res://extensions/collage_letter/scripts/audio_manager.gd").new()
		add_child(audio)
		delay=Timer.new();delay.one_shot=true;delay.wait_time=.7;add_child(delay);delay.timeout.connect(save_game)
		load_page()
	else:
		off_duty=bool(session.get_meta("off_duty",false))
		super._ready()

func load_page()->void:
	history.clear();future.clear()
	text_time=0
	timer_notice+=1
	review=false;reading=false;menu="main"
	# Old saves predate the personal editor. A commission left open in
	# that version must not replace the chair's first writing session.
	if not is_instance_valid(ui) and is_story_job() and (off_duty or not state.get("shelved",{}).get("own",{}).has("pages")):
		if off_duty:suspended_request=active_letter()
		request_index=Source.CASES.keys().find(active_letter())
		if not state.has("shelved"):state.shelved={}
		state.shelved[active_letter()]=draft()
		state.draft=state.shelved.get("own",{})
		state.shelved.erase("own")
		state.active_letter="own"
	# Commission and personal saves keep distinct document models on one desk.
	_reset_stock()
	_reset_drawer_drag()
	for old in [composer,tape_work]:
		if is_instance_valid(old):
			remove_child(old)
			old.queue_free()
	composer=null;tape_work=null
	stocks.clear()
	set_process_input(is_story_job())
	if is_story_job():
		front=null;editor=null;quill=null;folio=null;controls=null
		prepare_commission()
	surface_tools()
	queue_redraw()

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
	if session.context=="farewell":
		if original.get("cutout","") in ["leaf","star"]:draft().pages[0].legacy_piece=original.cutout
		var target:=str(draft().recipient)
		draft().to_kind="self" if draft().myself else ("grandma" if target in ["外婆","Grandma"] else ("somewhere" if target=="Somewhere" else "other"))
		if target=="" and not draft().myself and not original.get("picked",false):
			draft().to_kind="somewhere"
			draft().recipient="Somewhere"
	draft().format_version=2
	if session.bookmarks.has(original.get("attachment","")):
		draft().attachment=original.attachment
		draft().bookmark=session.bookmarks[original.attachment].duplicate(true)

func attach_mark()->void:
	var choices:Array=session.bookmarks.keys()
	if choices.is_empty():message(t("还没有做好的书签。","No bookmarks yet."));return
	var next:=choices.find(draft().get("attachment",""))+1
	record()
	if next>=choices.size():
		draft().erase("attachment");draft().erase("bookmark")
		message(t("已取下书签","Bookmark removed"))
	else:
		draft().attachment=choices[next]
		draft().bookmark=session.bookmarks[choices[next]].duplicate(true)
		message(t("已附书签 · ","Bookmark · ")+str(draft().bookmark.get("title","")).left(22))
	edited()

const Light=preload("res://scripts/ui/lamplight.gd")

func _draw()->void:
	Desk.draw_surface(self,is_instance_valid(packing),true)
	if is_instance_valid(packing):return
	# The window falls across the wood, below the letter and the user's ink.
	# Neither the drawer nor the sealed contents receive an extra overlay.
	if not is_instance_valid(bottle) and not is_instance_valid(coast):
		Light.pool(self,Vector2(201,776),Vector2(960,801),Color("231630",.41))
		Light.pool(self,Vector2(933,167),Vector2(908,751),Color("ffc372",.22))
		draw_set_transform(Vector2(892,169),-.97)
		for x in [-282,52]:
			Light.pool(self,Vector2(x,0),Vector2(727,109),Color("ffd584",.115))
		draw_set_transform(Vector2.ZERO)
	if is_story_job():draw_commission();return
	if is_instance_valid(bottle) or is_instance_valid(coast):return
	# Until the envelope opens, the pages (including their shadow) stay inside.
	var sealed:=is_instance_valid(open_mail)
	if not sealed and sheet_frame.visible:
		var corner:=sheet_frame.position
		draw_texture_rect_region(Desk.STOCK,Rect2(corner+Vector2(-5,8),PAGE.size),Desk.STOCK_REGION,Color("331b116e"))
		for i in range(mini(3,work().get("pages",[]).size()-1),0,-1):
			Desk.sheet(self,Rect2(corner+Vector2(-4,3)*i,PAGE.size),true)
	if choosing():return
	if review and not sealed:Tools.pen(self)
	desk_tools()
	if sealed:return
	if sharing_print:return
	var kraft:bool=work().get("envelope_stock","cream")=="kraft"
	var name_on_proof:=controls.get_node_or_null("ProofRecipient") as Label if is_instance_valid(controls) else null
	if name_on_proof:
		Desk.envelope_face(self,name_on_proof.get_rect().grow(16),kraft,false)
		return
	Desk.envelope_face(self,Desk.OUTGOING,kraft)
	var stamp:=Rect2(1300,444,48,48)
	var selected_stamp:String=work().get("postage","")
	if selected_stamp!="":Post.paint(self,stamp,selected_stamp)
	elif not review and session.context!="farewell":
		var edge:=stamp.grow(-3)
		for point:Vector2 in [Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]:
			var start:=edge.get_center()-point*edge.size*.5
			draw_polyline(PackedVector2Array([start+point*Vector2(0,10),start,start+point*Vector2(10,0)]),Color("94735596"),1.35,true)

func surface_tools()->void:
	if is_instance_valid(ui):remove_child(ui);ui.queue_free()
	controls=null
	ui=Control.new();ui.size=Desk.SURFACE.size;ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	if is_instance_valid(packing):return
	if is_story_job():
		controls=ui
		strip(Rect2(41,729,488,57))
		strip(Rect2(1073,647,312,59))
		commission_tools()
		action("PersonalLetter",t("写自己的信","My letter"),Rect2(1081,653,148,45),switch_letter.bind("own"),false)
		action("CampaignFinish",t("折信封缄","Fold and seal"),Rect2(1087,729,284,58),begin_packaging)
		var nameplate:=label(ui,Text.show(Source.CASES[active_letter()].recipient),Rect2(1120,479,218,49),20)
		nameplate.mouse_filter=Control.MOUSE_FILTER_IGNORE
		initialize_job_actions()
		return
	initialize()
	folio=Folio.new();folio.name="MaterialFolio";folio.office=self;ui.add_child(folio)
	# Restore the selected word from pre-atelier replies without instantiating an old desk.
	if draft().has("shared_word") and not draft().get("word_attached",false):
		var key:String=folio.received_word(draft().shared_word)
		leaf().layers.append({"id":key,"at":[118,114],"dims":[156,101],"zoom":1.0,"angle":0.0,"masks":[]})
		draft().word_attached=true
	sheet_frame=SubViewportContainer.new()
	sheet_frame.position=PAGE.position;sheet_frame.size=PAGE.size
	ui.add_child(sheet_frame)
	sheet=SubViewport.new()
	sheet.size=Vector2i(PAGE.size);sheet.disable_3d=true;sheet.transparent_bg=true
	sheet.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	sheet_frame.add_child(sheet)
	var writing_stock:=TextureRect.new()
	var crop:=AtlasTexture.new()
	crop.atlas=Desk.STOCK;crop.region=Desk.STOCK_REGION;crop.filter_clip=true
	writing_stock.texture=crop
	writing_stock.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	writing_stock.size=PAGE.size
	writing_stock.mouse_filter=Control.MOUSE_FILTER_IGNORE
	paper=writing_stock
	sheet.add_child(paper)
	var finish:=ShaderMaterial.new()
	finish.shader=preload("res://scripts/campaign/paper_surface.gdshader")
	finish.set_shader_parameter("sheet_bounds",Vector4(0,0,PAGE.size.x,PAGE.size.y))
	paper.material=finish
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
	editor.accessibility_name=t("在信纸上写字","Write on the letter")
	editor.focus_entered.connect(release_desk_focus)
	editor.text_changed.connect(typed)
	front=Leaves.new();front.name="PaperLayers";front.office=self;front.size=PAGE.size;sheet.add_child(front)
	front.tool="type"
	address=LineEdit.new();address.name="LetterRecipient"
	address.position=Vector2(1124,485);address.size=Vector2(171,44)
	address.add_theme_font_override("font",FONT);address.add_theme_font_size_override("font_size",21)
	address.add_theme_color_override("font_color",Color("58372d"))
	address.add_theme_color_override("font_uneditable_color",Color("58372d"))
	address.add_theme_color_override("font_placeholder_color",Color("875b43"))
	address.placeholder_text=t("写给…","To…")
	address.alignment=HORIZONTAL_ALIGNMENT_LEFT
	for id in ["normal","focus","read_only"]:address.add_theme_stylebox_override(id,StyleBoxEmpty.new())
	if session.context=="farewell":
		address.size.x=208
		address.position.y=491
		address.placeholder_text=t("收信人姓名","Their name")
		address.accessibility_name=t("信封上的收信人","Name on the envelope")
		address.add_theme_color_override("caret_color",Color("71392b"))
		address.draw.connect(func():
			if address.editable and (address.has_focus() or address.text.is_empty()):
				address.draw_line(Vector2(3,40),Vector2(200,40),Color("9c4a36"),2.0,true))
		address.text_submitted.connect(func(value:String):
			if not address.has_ime_text() and not value.strip_edges().is_empty():pick_tool("type"))
	ui.add_child(address)
	address.focus_entered.connect(editor.release_focus)
	folio.query.focus_entered.connect(editor.release_focus)
	folio.focus_entered.connect(editor.release_focus)
	address.text_changed.connect(func(value):
		if not reading and not sharing_print:
			draft().recipient=value
			edited())
	if session.context=="personal_compose":
		sea_button=Coast.badge(ui,Rect2(1174,9,128,116),day,Text.locale=="en",open_coast)
		sea_button.name="DeskSeaMail"
	status=label(ui,"",Rect2(606,58,548,56),19,Color("4d3827"))
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status.hide()
	status.add_theme_stylebox_override("normal",StockUI.Fittings.stock("paper",StockUI.STOCK_TINT,Vector2(9,4)))
	bind_page()
	paginate.call_deferred()

func initialize_job_actions()->void:
	preload("commission_cut.gd").install(self)
	action("SaveDraft",t("保存","Save"),Rect2(285,735,118,45),func():
		if save_game():message(t("草稿已保存","Draft saved")),false)
	action("ReturnPiece",t("放回原处","Put back"),Rect2(49,735,118,45),return_cut,false)
	action("KeepPiece",t("留存","Keep"),Rect2(167,735,118,45),func():
		if is_instance_valid(composer.selected):store_scrap(composer.selected)
		else:open_saved_scraps(),false)
	for id:String in ["spoon","candle","beads"]:
		action("Wax_"+id,"",Tools.AREAS[id],begin_packaging).accessibility_name=t("折信封缄","Fold and seal")

func bind_page()->void:
	menu="main"
	front.reset_page()
	editor.add_theme_font_override("font",FACES[clampi(int(leaf().get("face",0)),0,FACES.size()-1)])
	editor.text=leaf().text
	editor.add_theme_font_size_override("font_size",int(leaf().point))
	editor.scroll_vertical=0
	editor.set_caret_line(editor.get_line_count()-1)
	editor.set_caret_column(editor.get_line(editor.get_caret_line()).length())
	if session.context=="bookshop" and draft().has("bookmark"):
		message(t("已附书签 · ","Bookmark · ")+str(draft().bookmark.get("title","")).left(22))
	if session.context=="farewell" and work().get("to_kind","")=="grandma":work().recipient=t("外婆","Grandma")
	address.text=t("自己","Myself") if work().myself else work().recipient
	paper.self_modulate=Desk.stock_color(int(leaf().paper)==3)
	paper.queue_redraw()
	refresh()
	queue_redraw()

func message(value:String)->void:
	var hint:=controls.get_node_or_null("CutHint") if is_instance_valid(controls) else null
	if hint:hint.hide()
	status.text=value;status.show()
	timer_notice+=1
	var ticket:=timer_notice
	await get_tree().create_timer(3.2).timeout
	if is_inside_tree() and is_instance_valid(status) and ticket==timer_notice:
		# On a commission the roll and the knife reuse this label. A previous
		# save notice must not erase a newer hint or hide the next one.
		if status.text==value:
			status.text=""
			if not is_story_job():status.hide()
		if is_instance_valid(hint):hint.show()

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
	if sharing_print:state.sharing_print=src.pop_back()
	else:state.draft=src.pop_back()
	text_time=0
	bind_page();edited()

func typed()->void:
	if reading or review or leaf().text==editor.text:return
	if Time.get_ticks_msec()-text_time>650 or text_time==0:record()
	text_time=Time.get_ticks_msec()
	leaf().text=editor.text
	edited(false)
	if not editor.has_ime_text():paginate.call_deferred()

func paginate()->void:
	if is_story_job() or reading or review or not is_instance_valid(editor) or editor.has_ime_text():return
	# Use the editor's own shaped rows rather than a character budget.
	var rows:=maxi(1,floori((editor.size.y-5)/float(editor.get_line_height())))
	if editor.get_total_visible_line_count()<=rows:return
	# Shape the paste once. Replacing TextEdit with the shrinking remainder
	# after every split used to lay out the same paragraphs many times.
	var text:=editor.text
	var offset:=0
	var used:=0
	var caret:=editor.get_caret_column()
	var cuts:=PackedInt32Array([0])
	for i in editor.get_line_count():
		var length:=editor.get_line(i).length()
		if i<editor.get_caret_line():caret+=length+1
		var count:=editor.get_line_wrap_count(i)+1
		if used+count>rows:
			var column:=0
			for part in editor.get_line_wrapped_text(i):
				var start:=offset+column
				if used>=rows and start>cuts[-1] and start<text.length():
					cuts.append(start)
					used=0
				column+=part.length()
				used+=1
		else:used+=count
		offset+=length+1
	if cuts.size()==1:return
	cuts.append(text.length())
	var source:=leaf()
	var first:=page_index()
	var target:=first
	source.text=text.left(cuts[1])
	for i in range(1,cuts.size()-1):
		var next:=fresh(text.substr(cuts[i],cuts[i+1]-cuts[i]))
		# Manual page breaks still add a newline. Visual wraps never do.
		next.continuation=true
		next.point=source.point;next.paper=source.paper;next.face=source.get("face",0)
		draft().pages.insert(first+i,next)
		if caret>=cuts[i]:target=first+i
	draft().current=target
	bind_page()
	if caret<text.length():
		var prefix:=text.substr(cuts[target-first],caret-cuts[target-first])
		editor.set_caret_line(prefix.count("\n"))
		editor.set_caret_column(prefix.length()-1-prefix.rfind("\n"))
	edited()

func shift_page(delta:int)->void:
	var target:=page_index()+delta
	if target<0 or target>=work().pages.size():return
	record()
	for i in range(mini(target,page_index()),mini(work().pages.size(),maxi(target,page_index())+2)):
		work().pages[i].erase("continuation")
	var current=work().pages.pop_at(page_index())
	work().pages.insert(target,current)
	draft().current=target
	bind_page();edited()

func edited(redraw:=true)->void:
	if session.context=="farewell" and is_instance_valid(controls):
		var bring:=controls.get_node_or_null("UsePrivateSheet")
		if bring:bring.visible=not has_content()
	draft().erase("folding")
	changed_since_save=true
	defer_save()
	if redraw:queue_redraw()

func answer()->Dictionary:
	var a:=original.duplicate(true)
	a.text="\n".join(preload("export.gd").text_sections(draft().pages))
	a.self_addressed=draft().myself
	a.address=draft().recipient
	a.recipient="Myself" if a.self_addressed else a.address
	a.workbench=draft().duplicate(true)
	if a.has("cutout"):a.erase("cutout")
	a.picked=a.self_addressed or not a.address.is_empty()
	return a

# An off-duty visit can edit the personal letter on the shared desk.
# Keep the original commission selected on disk for the next shift.
func write_state()->bool:
	if suspended_request.is_empty():return super.write_state()
	var own:=state
	var saved:=own.duplicate()
	saved.shelved=own.shelved.duplicate()
	saved.active_letter=suspended_request
	saved.draft=saved.shelved[suspended_request]
	saved.shelved.erase(suspended_request)
	# The chair also edits a new bottle and each reply in its own slot.
	saved.shelved[active_letter()]=own.draft
	state=saved
	var ok:=super.write_state()
	state=own
	return ok

func save_game()->bool:
	if is_story_job():return super.save_game()
	if is_instance_valid(editor) and (editor.has_ime_text() or address.has_ime_text()):return false
	if busy_save:return false
	delay.stop()
	var ok:bool
	if session.context=="farewell":
		ok=session.save_parcel.call(answer())
	elif session.context=="bookshop":
		var parcel:=original.duplicate(true)
		parcel.body=answer().text
		parcel.workbench=draft().duplicate(true)
		parcel.attachment=draft().get("attachment","")
		ok=session.save_parcel.call(parcel)
	else:ok=write_state()
	if not ok:message(t("未能保存，请重试。","Save failed. Try again."))
	else:
		changed_since_save=false
		if not pending_sea_scrap.is_empty():
			var recorded:bool=draft().get("shared_word","")==pending_sea_scrap
			pending_sea_scrap=""
			if recorded:keepsake_action.emit("Exchange","sea_scrap")
	return ok

func insert(id:String,at:Vector2,trace:=PackedVector2Array())->void:
	if review:return
	if sharing_print and not folio.eligible(id):return
	var tex:Texture2D=folio.texture(id)
	if not tex:return
	var dims:Vector2=folio.clipping_size(id,tex)
	at=folio.page_center(at,dims)
	var print_layer:={"id":id,"at":[at.x,at.y],"dims":[dims.x,dims.y],"zoom":1.0,"angle":0.0,"masks":[]}
	if menu=="cut" and front.cutting() and not front.is_tape(front.item()):
		front.selected=-1
		front.loose=print_layer
		front.cancel()
		status.hide()
		if trace.size()>1:
			front.stroke=trace
			front.finish_cut()
		audio.play("PAPER_SLIDE")
		return
	record()
	leaf().layers.append(print_layer)
	remember_material(id)
	front.selected=leaf().layers.size()-1
	menu="main";front.use("move");edited();audio.play("PAPER_SLIDE")

func page_change(delta:int,extra:=false)->void:
	if editor.has_ime_text() or address.has_ime_text():return
	if extra:
		record()
		var next:=fresh()
		next.face=leaf().get("face",0);next.point=leaf().point;next.paper=leaf().paper
		if page_index()+1<draft().pages.size():draft().pages[page_index()+1].erase("continuation")
		draft().pages.insert(page_index()+1,next)
	var dest:=clampi(page_index()+delta,0,work().pages.size()-1)
	if reading:reading_page=dest
	else:
		draft().current=dest
		if extra:
			front.tool="type"
			edited()
		else:defer_save()
	bind_page()
	if not review and front.tool=="type":focus_writer()
	audio.play("PAPER_SLIDE")

func change_size()->void:
	record()
	leaf().point={18:21,21:25,25:18}[int(leaf().point)]
	bind_page();edited();paginate.call_deferred()

func action(id:String,caption:String,r:Rect2,fn:Callable,framed:=true)->Button:
	var b:=button(controls,caption,r,fn,true)
	b.name=id;b.accessibility_name=caption
	if framed and caption!="":
		StockUI.apply_button_style(b,false,id=="CampaignFinish")
	b.add_theme_font_size_override("font_size",20)
	return b

func strip(r:Rect2)->void:
	var panel:=Panel.new()
	panel.position=r.position;panel.size=r.size;panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel",StockUI.Fittings.stock("paper",StockUI.STOCK_TINT,Vector2(2,2)))
	panel.draw.connect(func():
		if r.size.y>100:panel.draw_line(Vector2(12,56),Vector2(r.size.x-12,56),Color("936d535a"),1.5,true))
	controls.add_child(panel)

func row(items:Array,y:float,x:float,w:float,backing_height:=57)->void:
	if backing_height>0:strip(Rect2(x-8,y-6,items.size()*w+16,backing_height))
	for i in items.size():
		var item:Array=items[i]
		var b:=action(item[0],t(item[1],item[2]),Rect2(x+i*w,y,w,45),item[3],false)
		if item[0] in ["up","down","group","back","opacity","copy","lock","smaller","larger","left","right","delete","reset"]:
			b.disabled=not front.can_change(item[0])
		if item[0]==front.tool or item[0]==menu:
			b.add_theme_color_override("font_color",Color("844227"))
			b.draw.connect(func():
				b.draw_line(Vector2(17,38),Vector2(w-16,37),Color("a25836"),2,true))
		if i>0:b.draw.connect(func():b.draw_line(Vector2(0,12),Vector2(0,33),Color("ad795655"),1.4))

func tray_panel(title:String,bounds:Rect2)->void:
	if is_instance_valid(modal):close_modal()
	if is_instance_valid(editor):editor.release_focus()
	modal=Control.new();modal.size=Desk.SURFACE.size;add_child(modal)
	modal.draw.connect(func():
		modal.draw_rect(Desk.SURFACE,Color("40211777"))
		Ink.shadow(modal,bounds,2.0)
		modal.draw_style_box(StockUI.Fittings.stock("paper",Color("fff4dc"),Vector2(8,6)),bounds))
	label(modal,title,Rect2(bounds.position+Vector2(44,25),Vector2(bounds.size.x-121,42)),25)
	button(modal,"×",Rect2(bounds.end.x-87,bounds.position.y+22,50,48),close_modal,true)

func typefaces()->void:
	tray_panel(t("选字体","Choose a typeface"),Rect2(466,120,510,545))
	var names:=[t("小赖体","Xiaolai"),t("霞鹜文楷","WenKai"),t("马善政","Ma Shan Zheng"),t("粉圆体","Chill Round"),t("思源黑体","Noto Sans")]
	for i in FACES.size():
		var b:=button(modal,names[i]+t("　 亲爱的你","   Dear friend"),Rect2(506,211+i*83,430,66),select_face.bind(i),true)
		b.name="SelectFace"+str(i)
		b.add_theme_font_override("font",FACES[i])
		b.add_theme_font_size_override("font_size",25)
		if i==int(leaf().get("face",0)):b.add_theme_stylebox_override("normal",StockUI.label_stock(Color("c8dfcc"),Vector2(3,3)))

func select_face(i:int)->void:
	record();leaf().face=i;close_modal()
	editor.add_theme_font_override("font",FACES[i])
	pick_tool("type");edited();paginate.call_deferred()

func set_postage(id:String)->void:
	record()
	draft().postage=id
	close_modal();edited()
	audio.play("STAMP_RELEASE")

func stamps(page:=0)->void:
	page=posmod(page,Post.PAGES.size())
	var names:=[t("早期邮票","Early issues"),t("经典选集","Classics"),t("画廊","Paintings"),t("印花","Patterns"),t("画廊 · 风物","Paintings · Views"),t("印花 · 花卉","Patterns · Flora")]
	tray_panel(t("邮票　","Postage   ")+names[page]+"       %d / %d"%[page+1,names.size()],Rect2(303,64,834,681))
	var choices:Array=Post.PAGES[page]
	for i in choices.size():
		var id:String=choices[i]
		var info:Dictionary=Post.stock[id]
		var b:=button(modal,"",Rect2(357+(i%4)*184,145+floori(i/4.0)*157,165,145),set_postage.bind(id),true)
		b.name="Postage"+str(i)
		b.set_meta("postage_id",id)
		b.tooltip_text=t(info.title,info.get("en",info.title))+" · "+info.creator+" · "+info.license
		b.accessibility_name=b.tooltip_text
		b.draw.connect(func():
			var frame:=Rect2(Vector2.ZERO,b.size)
			if id==draft().get("postage",""):b.draw_style_box(StockUI.label_stock(Color("bed9c6"),Vector2(2,2)),frame)
			Post.paint(b,frame.grow(-12 if b.is_hovered() else -17),id))
		b.mouse_entered.connect(b.queue_redraw);b.mouse_exited.connect(b.queue_redraw)
	button(modal,"‹",Rect2(369,648,92,58),stamps.bind(page-1)).name="PrevStamps"
	button(modal,"›",Rect2(976,648,92,58),stamps.bind(page+1)).name="NextStamps"
	button(modal,t("取下邮票","Remove stamp"),Rect2(587,648,266,58),set_postage.bind(""),true).name="RemoveStamp"

func mode(id:String)->void:
	if editor.has_ime_text() or address.has_ime_text():return
	menu=id
	if id=="cut" and not front.is_tape(front.item()):
		if front.selected<0:
			var targets:=0
			for i in leaf().layers.size():
				var piece:Dictionary=leaf().layers[i]
				if piece.has("ink") or piece.get("locked",false):continue
				targets+=1
				front.selected=i if targets==1 else -1
			if targets==0 and folio.closed:
				folio.closed=false
				folio.turn(0)
		front.use("box")
	elif id=="cut":
		front.use("tear")
		message(t("横着划过胶带。","Draw across the tape."))
	else:front.use("move")
func release_desk_focus()->void:
	address.release_focus()
	folio.query.release_focus()
	folio.release_focus()

func focus_writer()->void:
	release_desk_focus()
	editor.grab_focus()

func use_quill(at:Vector2)->void:
	if at!=Vector2.INF and not PAGE.has_point(at):return
	pick_tool("type")
	if at==Vector2.INF or editor.has_ime_text():return
	var spot:=Vector2i((at-PAGE.position-editor.position).clamp(Vector2.ZERO,editor.size-Vector2.ONE))
	var caret:=editor.get_line_column_at_pos(spot,true)
	if caret.y>=0:
		editor.deselect()
		editor.set_caret_line(caret.y)
		editor.set_caret_column(caret.x)

func pick_tool(id:String)->void:
	if editor.has_ime_text() or address.has_ime_text():return
	menu="main"
	status.hide()
	front.use(id)
	if id=="type" and not review:focus_writer()
	if id=="tape":message(t("往回拖可以收短，松手贴好。","Pull back to shorten. Release to stick."))

func refresh()->void:
	if not is_instance_valid(front) or not is_instance_valid(ui):return
	if session.context=="farewell":
		var old:=sheet.get_node_or_null("LetterCutout")
		if old:
			sheet.remove_child(old)
			old.queue_free()
		if leaf().get("legacy_piece","") in ["leaf","star"]:
			session.get_parent()._draw_cutout(sheet,Rect2(PAGE.size-Vector2(94,98),Vector2(70,74)),leaf().legacy_piece)
	back.selected=front.selected;back.travel=front.travel;back.active=front.active;back.tool=front.tool
	front.queue_redraw();back.queue_redraw()
	var typing:bool=front.tool=="type" and not review
	editor.editable=typing;editor.mouse_filter=Control.MOUSE_FILTER_STOP if typing else Control.MOUSE_FILTER_IGNORE
	if not typing:editor.release_focus()
	front.mouse_filter=Control.MOUSE_FILTER_IGNORE if review else Control.MOUSE_FILTER_STOP
	address.editable=not review and not work().myself and (session.context!="farewell" or draft().get("to_kind","other")=="other")
	sheet_frame.position=Vector2(223,111) if choosing() else PAGE.position
	address.visible=not choosing() and not sharing_print
	folio.visible=not choosing() and not (review and session.context=="farewell")
	if is_instance_valid(sea_button):sea_button.visible=not review and not sharing_print
	status.position=Vector2(149,30) if choosing() else Vector2(606,58)
	queue_redraw()
	if is_instance_valid(controls):controls.get_parent().remove_child(controls);controls.queue_free()
	controls=Control.new();controls.size=Desk.SURFACE.size;controls.mouse_filter=Control.MOUSE_FILTER_IGNORE;ui.add_child(controls)
	if work().pages.size()>1:
		strip(Rect2(584,730,394,56))
		action("PreviousPage","‹",Rect2(640,735,48,45),page_change.bind(-1),false)
		action("NextPage","›",Rect2(823,735,46,45),page_change.bind(1),false)
		var num:=label(controls,"%d / %d"%[page_index()+1,work().pages.size()],Rect2(688,735,132,45),20)
		num.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	if review:
		review_controls()
		return
	if work().pages.size()>1:
		action("Earlier","«",Rect2(593,735,43,45),shift_page.bind(-1),false).tooltip_text=t("把这页向前移","Move page earlier")
		action("Later","»",Rect2(874,735,44,45),shift_page.bind(1),false).tooltip_text=t("把这页向后移","Move page later")
	var single:bool=work().pages.size()==1
	var add:=action("NewPage","＋",Rect2(918,734,58,48),page_change.bind(1,true),false)
	add.tooltip_text=t("加一张信纸","Add a sheet")
	if single:StockUI.Fittings.surface(add,"corner",StockUI.STOCK_TINT,Vector2(2,1))
	add.add_theme_font_size_override("font_size",26)
	quill=Tools.Quill.new()
	quill.name="DeskPen"
	quill.position=Tools.PEN_REST.position
	quill.size=Tools.PEN_REST.size
	quill.accessibility_name=t("羽毛笔，写字","Write with the quill")
	quill.write_at.connect(use_quill)
	quill.draw.connect(func():
		Tools.pen(quill,quill.offset,quill.lift))
	controls.add_child(quill)
	if not sharing_print:action("PlacePostage","",Rect2(1298,441,56,51),stamps).accessibility_name=t("贴邮票","Add a stamp")
	if session.context=="farewell":
		recipient_tags()
	elif sharing_print:
		var note:=label(controls,t("分享周用纸\n画一张卡、贴一页画，或写几句话。请不要留下姓名或地址。","Sharing Week paper\nDraw, paste or write here. Leave out names and addresses."),Rect2(1085,403,282,212),21,Color("53351f"))
		note.name="SharingStock"
		note.add_theme_stylebox_override("normal",StockUI.Fittings.stock("paper",StockUI.STOCK_TINT,Vector2(17,14)))
		note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		action("PrivatePaper",t("回到自己的信","Back to my letter"),Rect2(1086,643,285,53),switch_paper)
	else:
		row([["ForSelf","写给别人" if draft().myself else "写给自己","Someone" if draft().myself else "To myself",func():
			record();draft().myself=not draft().myself;bind_page();edited()],["Stamps","邮票","Stamps",stamps]],599,1081,148,57 if session.context=="bookshop" else 113)
	if session.context=="bookshop":
		action("Bookmark",t("附上书签","Add bookmark"),Rect2(1075,659,310,51),attach_mark)
	elif session.context=="personal_compose" and not sharing_print:
		var incoming:=t("看回信","Read reply") if _pending_reply()>=0 else t("代写委托","Help write")
		if off_duty:row([["Mail","私人信箱","My mail",archive]],653,1081,310,0)
		else:row([["Mail","私人信箱","My mail",archive],["ResidentLetters",incoming,incoming,_read_incoming]],653,1081,148,0)
		if active_letter()!="own":
			action("PersonalLetter",t("写自己的信","My letter"),Rect2(1000,13,164,45),switch_letter.bind("own"))
		elif may_print():
			var paper_key:=action("SharingPaper",t("分享周","Sharing Week"),Rect2(986,11,177,48),switch_paper)
			paper_key.tooltip_text=t("另取一张纸，不会用到你的私信。","Use separate paper. Your letter stays private.")
	if session.context=="personal_compose" and not sharing_print:
		for tool in ["seal","spoon","candle","beads"]:
			action("DeskSeal" if tool=="seal" else "Wax_"+tool,"",Tools.AREAS[tool],start_seal).accessibility_name=t("折信并盖火漆","Fold and seal")
	row([["Undo","撤销","Undo",undo],["Redo","重做","Redo",undo.bind(true)],["SaveDraft","保存","Save",func():
		if not unfinished_cut() and save_game():message(t("草稿已保存","Draft saved"))],["StationeryDrawer","换纸","Stationery",open_stationery]],735,49,118)
	if session.context=="farewell":
		action("FinishWriting",t("写好了","Finish writing"),Rect2(1087,729,284,58),preview_work)
	elif sharing_print:
		action("ProofSharing",t("看看这一页","Review this page"),Rect2(1087,729,284,58),preview_work)
	elif draft().has("sea_source"):
		action("CampaignFinish",t("装进漂流瓶","Put in bottle"),Rect2(1087,729,284,58),preview_work)
	elif session.context=="bookshop":action("CampaignFinish",t("完成","Done"),Rect2(1128,731,202,54),preview_work)
	else:action("CampaignFinish",t("写好了，选去向","Choose how to send"),Rect2(1087,729,284,58),preview_work)
	if not front.pending.is_empty():
		row([["Inside","剪下","Keep",front.confirm.bind(false,false)],["Outside","挖空","Hole",front.confirm.bind(true,false)],["Both","两片","Both",front.confirm.bind(false,true)],["Redraw","重画","Redraw",front.use.bind(front.tool)],["Cancel","取消","Cancel",pick_tool.bind("move")]],66,35,108)
		controls.get_node("Inside").add_theme_stylebox_override("normal",StockUI.label_stock(Color("bed9c6"),Vector2(2,2)))
	elif menu=="cut" and front.is_tape(front.item()):
		row([["tear","撕开","Tear",front.use.bind("tear")],["Exit","返回","Back",pick_tool.bind("move")]],66,35,110)
	elif menu=="cut":
		var tools:=[["box","矩形","Box",front.use.bind("box")],["free","自由裁剪","Freehand",front.use.bind("free")],["line","直切","Split",front.use.bind("line")],["tear","撕开","Tear",front.use.bind("tear")]]
		if not front.item().get("masks",[]).is_empty():tools.append(["reset","还原","Reset",front.change.bind("reset")])
		tools.append(["Exit","返回","Back",pick_tool.bind("move")])
		row(tools,66,35,96)
		if not status.visible:
			var hint:=t("在画片上拖出一个框","Drag a box on a print")
			if front.tool=="free":hint=t("沿轮廓画一圈，或一划剪开","Trace a shape or slice across")
			elif front.tool!="box":hint=t("从画片上划过","Slice across the print")
			if front.item().is_empty():hint=t("在素材夹或信纸的画片上裁剪","Cut a print in the album or on the letter")
			var tip:=label(controls,hint,Rect2(624,66,450,45),18,Color("fff1d1"))
			tip.name="CutHint"
			tip.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			tip.add_theme_color_override("font_outline_color",Color("53351f"))
			tip.add_theme_constant_override("outline_size",4)
	elif menu=="layers":
		row([["up","向上","Up"],["down","向下","Down"],["back","字后","Text"],["opacity","透明","Fade"],["copy","复制","Copy"],["lock","锁定","Lock"],["group","编组","Pair"]].map(func(a):return a+[front.change.bind(a[0])]),66,35,76)
		action("ExitLayer","×",Rect2(586,66,49,45),pick_tool.bind("move"))
	elif front.selected>=0:
		row([["smaller","－","−",front.change.bind("smaller")],["larger","＋","+",front.change.bind("larger")],["left","左旋","Left",front.change.bind("left")],["right","右旋","Right",front.change.bind("right")],["cut","裁剪","Cut",mode.bind("cut")],["layers","图层","Layer",mode.bind("layers")],["delete","删除","Del",front.change.bind("delete")]],66,35,76)
		var cut:Button=controls.get_node("cut")
		var layer:Dictionary=front.item()
		if layer.get("locked",false) or (layer.has("ink") and not front.is_tape(layer)):
			cut.disabled=true
			cut.tooltip_text=t("先解锁这层","Unlock this layer first") if layer.get("locked",false) else t("笔迹不能剪","Ink cannot be cut")
		action("Deselect","×",Rect2(586,66,49,45),pick_tool.bind("type"))
	else:
		row([["type","写字","Write",pick_tool.bind("type")],["move","移动","Move",pick_tool.bind("move")],["cut","裁剪","Cut",mode.bind("cut")],["ink","画笔","Draw",pick_tool.bind("ink")],["tape","胶带","Tape",pick_tool.bind("tape")],["Typeface","字体","Font",typefaces],["Size","字号","Size",change_size]],66,35,80)
	if front.tool=="ink":
		for i in 4:
			var tint:String=["364556","a03e2d","587757","dda340"][i]
			var b:=action("Ink"+str(i),"",Rect2(757+i*54,66,50,44),func():front.color=tint;refresh())
			b.draw.connect(func():
				b.draw_circle(b.size*.5,15,Ink.IVORY)
				b.draw_circle(b.size*.5,12 if front.color==tint else 9,Color(tint)))
		action("Width",str(front.width)+" px",Rect2(1000,66,98,45),func():front.width={3:6,6:10,10:3}[front.width];refresh())


func open_stationery()->void:
	var heading:=t("选择信纸","Choose paper") if sharing_print else t("选择信封或信纸","Choose stationery")
	tray_panel(heading,Rect2(353,227,734,340))
	modal.name="EnvelopeDrawer"
	var options:=["cream","kraft","ivory_sheet","warm_sheet"]
	var names:=[t("暖白信封","Cream"),t("牛皮信封","Kraft"),t("象牙白信纸","Ivory"),t("淡杏信纸","Apricot")]
	for i in 4:
		if sharing_print and i<2:continue
		var stock:String=options[i]
		var slot:=i-1 if sharing_print else i
		var choice:=button(modal,"",Rect2(390+slot*167,312,150,194),take_supply.bind(stock),true)
		choice.name="Supply_"+stock
		choice.accessibility_name=names[i]
		choice.draw.connect(func():
			if i<2:Desk.envelope_face(choice,Rect2(7,44,136,73),stock=="kraft")
			else:
				Ink.shadow(choice,Rect2(30,14,90,126),1.8)
				Desk.sheet(choice,Rect2(30,14,90,126),stock=="warm_sheet"))
		var caption:=label(choice,names[i],Rect2(0,154,150,35),18)
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		caption.mouse_filter=Control.MOUSE_FILTER_IGNORE

func take_supply(kind:String)->void:
	if is_story_job():super.take_supply(kind);return
	record()
	if kind in Supplies.PAPER_STYLES:leaf().paper=Supplies.PAPER_STYLES[kind]
	else:draft().envelope_stock=kind
	close_modal();bind_page();edited();audio.play("PAPER_PICK")

func remember_material(id:String)->void:
	var recent:Array=state.get("recent",[])
	recent.erase(id)
	recent.push_front(id)
	state.recent=recent.slice(0,30)

func _find_reply(word:String)->void:
	if is_story_job():super._find_reply(word);return
	close_modal()
	# A resident's enclosure goes to the folio, never onto a private draft.
	remember_material(folio.received_word(word))
	folio.query.hide()
	folio.closed=false
	folio.section=5
	folio.spread=0
	folio.turn(0)
	folio.grab_focus()
	refresh()
	save_game()

func _unhandled_key_input(event:InputEvent)->void:
	if is_story_job():super._unhandled_key_input(event);return
	if not event is InputEventKey or not event.pressed or event.echo or review or is_instance_valid(modal) or is_instance_valid(packing) or is_instance_valid(coast):return
	if editor.has_focus() or address.has_focus() or folio.query.has_focus():return
	if front.active or folio.corner!=0 or folio.held!="" or quill.held:return
	if event.keycode==KEY_DELETE:front.change("delete")
	elif event.ctrl_pressed and event.keycode in [KEY_Z,KEY_Y]:undo(event.keycode==KEY_Y or event.shift_pressed)
	else:return
	get_viewport().set_input_as_handled()

func _notification(what:int)->void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT] and is_instance_valid(front) and not is_story_job() and is_inside_tree():
		if is_instance_valid(quill) and quill.held:quill.cancel()
		if folio.held!="" or folio.corner!=0:folio.cancel()
		if front.active:front.release_hand()
		if what==NOTIFICATION_APPLICATION_FOCUS_OUT and changed_since_save:save_game()

func step_back()->bool:
	if is_story_job():return super.step_back()
	if busy or busy_save:return true
	if is_instance_valid(coast):coast.request_close();return true
	if is_instance_valid(quill) and quill.held:quill.cancel();return true
	if is_instance_valid(open_mail):
		open_mail.queue_free();open_mail=null;ui.show();back_to_edit();archive();return true
	if is_instance_valid(bottle):
		if bottle.at_sea and not bottle.released:bottle.leave_shore();return true
		if bottle.at_sea and bottle.distance<1:return true
		close_bottle()
		if reading:back_to_edit();archive()
		return true
	if is_instance_valid(packing):
		draft().folding=packing.snapshot()
		remove_child(packing);packing.queue_free();packing=null
		ui.show();approach(ui);queue_redraw();defer_save()
		return true
	if is_instance_valid(modal):close_modal();return true
	if editor.has_ime_text() or address.has_ime_text():return true
	if folio.corner!=0 or folio.held!="":
		folio.cancel();return true
	if folio.query.visible:folio.query.hide();folio.layout();return true
	if not front.pending.is_empty() or front.active:
		folio.cancel();pick_tool("move");return true
	if review:back_to_edit();return true
	if menu!="main" or front.selected>=0:pick_tool("type");return true
	return false

func unfinished_cut()->bool:
	if front.pending.is_empty() and front.loose.is_empty():return false
	message(t("先剪下画片，或取消裁剪。","Finish or cancel the cut first."))
	return true

func recipient_tags()->void:
	if leaf().has("legacy_piece"):
		action("LiftCutout",t("取下旧贴纸","Lift sticker"),Rect2(608,7,200,44),func():
			record()
			leaf().erase("legacy_piece")
			edited()
			refresh())
	action("PersonalLetter",t("私人信件","Personal mail"),Rect2(820,7,206,44),session.personal_mail)
	var names:=[["ForMyself","自己","Myself","self"],["ForSomewhere","Somewhere","Somewhere","somewhere"],["ForGrandma","外婆","Grandma","grandma"],["ForSomeone","其他人","Someone","other"]]
	var kind:String=draft().get("to_kind","self" if draft().myself else "other")
	for i in names.size():
		var row_data:Array=names[i]
		var tag:=action(row_data[0],t(row_data[1],row_data[2]),Rect2(1067+165*(i%2),597+57*(i/2),159,50),choose_recipient.bind(row_data[3]))
		if kind==row_data[3]:
			tag.accessibility_name=t("已选 · ","Selected · ")+tag.text
			tag.add_theme_stylebox_override("normal",StockUI.label_stock(Color("f4d3a4")/StockUI.LABEL_FACE,StockUI.ACTION_INSET))
			for ink in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
				tag.add_theme_color_override(ink,Color("763421"))
			tag.draw.connect(func():
				tag.draw_line(Vector2(34,41),Vector2(125,40),Color("a25836"),2,true))
	if not session.loft_draft.is_empty() and not has_content():
		action("UsePrivateSheet",t("带入阁楼草稿","Use loft draft"),Rect2(1048,7,258,44),func():
			record()
			leaf().text=session.loft_draft
			bind_page()
			edited())

func choose_recipient(kind:String)->void:
	if editor.has_ime_text() or address.has_ime_text():return
	if kind==draft().get("to_kind",""):
		if kind=="other":address.grab_focus()
		else:pick_tool("type")
		return
	record()
	if not draft().myself and draft().get("to_kind","other")=="other":
		draft().custom_name=draft().recipient
	draft().to_kind=kind
	draft().myself=kind=="self"
	draft().recipient={"self":"","somewhere":"Somewhere","grandma":t("外婆","Grandma"),"other":draft().get("custom_name","")}[kind]
	bind_page()
	edited()
	if kind=="other":
		address.grab_focus()
		address.caret_column=address.text.length()
	else:focus_writer()

func preview_work()->void:
	if editor.has_ime_text() or address.has_ime_text() or review or unfinished_cut():return
	if sharing_print:
		if front.active or folio.held!="" or folio.corner!=0:return
		if not may_print() or Prints.choices(leaf()).is_empty():
			message(t("请在本页写字、画画或贴素材册里的画，别夹入私信剪条。","Add text, a drawing or a folio print. Leave out private clippings."))
			return
	if session.context=="farewell" and (answer().text.length()>2000 or draft().recipient.length()>80):
		message(t("正文最多两千字，称呼最多八十字。","Limit the letter to 2,000 characters and the name to 80."))
		if draft().recipient.length()>80:address.grab_focus()
		else:focus_writer()
		return
	if session.context=="farewell" and not draft().myself and draft().recipient.strip_edges().is_empty():
		message(t("在信封上写下收信人的名字。","Write a name on the envelope."))
		address.grab_focus()
		return
	if session.context!="bookshop" and not ready_to_pack():return
	if busy_save:return
	if session.context=="farewell" and save_before_proof.is_valid():
		delay.stop()
		busy_save=true
		var saved:bool=await save_before_proof.call(answer())
		busy_save=false
		if not is_inside_tree():return
		if not saved:
			message(t("未能保存，请重试。","Save failed. Try again."))
			return
		changed_since_save=false
	elif not save_game():return
	if draft().has("sea_source"):
		open_bottle()
		return
	status.hide()
	review=true;menu="main"
	editor.release_focus();address.release_focus()
	editor.deselect();address.deselect()
	folio.closed=true;folio.query.hide();folio.layout()
	pick_tool("type")
	if session.context=="farewell":session.show_proof.call(true)
	audio.play("PAPER_SLIDE")

func back_to_edit()->void:
	if session.context=="farewell":session.show_proof.call(false)
	reading=false;review=false
	folio.closed=false;folio.layout()
	bind_page()

func choosing()->bool:
	return review and not reading and session.context=="personal_compose"

func route_card(id:String,title:String,detail:String,y:float,callback:Callable)->void:
	var b:=action(id,"",Rect2(742,y,534,128),callback,false)
	b.accessibility_name=title+" · "+detail
	b.draw.connect(func():
		var hovered:=b.is_hovered() or b.has_focus()
		var shade:=Color("c1ded1") if hovered else (Color("cedfd3") if id=="Bottle" else Color("fff0d6"))
		var cell:=Rect2(Vector2.ZERO,b.size)
		b.draw_style_box(StockUI.Fittings.stock("paper",shade,Vector2.ZERO),cell)
		if id=="Bottle":
			Coast.glass(b,Vector2(84,64),.96,-.46)
		elif id=="Envelope":
			Supplies.paint_envelope(b,Rect2(33,37,102,57),str(work().get("envelope_stock","cream")))
			Post.paint(b,Rect2(106,39,26,27),work().get("postage",""))
		else:
			Desk.sheet(b,Rect2(47,28,70,82),true)
			Desk.sheet(b,Rect2(55,19,70,82))
			for n in 3:b.draw_line(Vector2(68,44+13*n),Vector2(100 if n==2 else 112,44+13*n),Color("ad8058"),2,true)
		b.draw_polyline(PackedVector2Array([Vector2(485,54),Vector2(496,64),Vector2(485,74)]),Coast.INK,3,true))
	var head:=label(b,title,Rect2(166,18,305,47),27,Coast.INK)
	var line:=label(b,detail,Rect2(166,65,309,44),18,Color("744b31"))
	for note in [head,line]:note.mouse_filter=Control.MOUSE_FILTER_IGNORE
	b.mouse_entered.connect(b.queue_redraw)
	b.mouse_exited.connect(b.queue_redraw)

func destinations()->void:
	if sharing_print:
		Prints.destinations(self)
		return
	var heading:=label(controls,t("这封信，想寄去哪里？","Where should it go?"),Rect2(741,76,550,68),34,Color("ffeed2"))
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	route_card("Envelope",t("装进信封","Seal in an envelope"),t("折好信，盖上火漆","Fold the letter and seal it in wax"),168,pack)
	route_card("Bottle",t("装进漂流瓶","Bottle the letter"),t("卷起信纸，去海边放流","Roll it up and go to the shore"),321,open_bottle)
	route_card("Keep",t("留给自己","Keep it"),t("收进私人信箱，随时再读","Save it in your private mailbox"),474,keep.bind("letter"))
	row([["Future","明年今天","In a year",keep.bind("future")],["Export","导出","Export",export_work],["NewLetter","另写一封","New letter",new_letter]],655,752,171)
	action("Edit",t("继续写","Keep writing"),Rect2(27,732,168,56),back_to_edit)
	Coast.paper(controls,t(Coast.OFFLINE,Coast.OFFLINE_EN),Rect2(806,729,394,45),17)

func open_coast()->void:
	if sharing_print:return
	if is_instance_valid(coast) or is_instance_valid(modal) or is_instance_valid(packing) or busy:return
	if editor.has_ime_text() or address.has_ime_text():return
	if is_instance_valid(bottle) and (not bottle.at_sea or (bottle.released and bottle.distance<1)):return
	if changed_since_save and not save_game():return
	if is_instance_valid(bottle):
		bottle.dragging=false
		if not bottle.released:bottle.distance=0
		bottle.hide()
		bottle.set_process(false)
	ui.hide()
	coast=Shore.new()
	coast.size=Desk.SURFACE.size
	add_child(coast)
	# A launched bottle is already archived. An unlaunched one still owns
	# the work surface and must survive a detour to read an incoming letter.
	if session.context=="personal_compose" and (not is_instance_valid(bottle) or bottle.released):
		coast.compose_requested.connect(compose_sea)
		coast.scrap_taken.connect(_reply_from_sea)
		coast.keepable=_available_scraps
	coast.letter_read.connect(func():keepsake_action.emit("Exchange","opened_bottle"))
	coast.open(Text.locale,day,close_coast,true,audio,state)
	queue_redraw()

func compose_sea(source:String)->void:
	if is_instance_valid(coast):close_coast()
	if not save_game():return
	_take_sea_sheet(source)
	pick_tool("type")
	if save_game():message(t("写一封漂流信","A letter to sea") if source.is_empty() else t("回信给第 %s 只瓶子","Reply to bottle %s")%source.right(2))

func _take_sea_sheet(source:String)->void:
	if is_instance_valid(bottle) and bottle.released:close_bottle()
	# A clipping and the reply button both resume the original letter ID.
	# Older saves already keep their borrowed word and artwork in that slot.
	select_draft("sea_personal" if source.is_empty() else source)
	if Shore.bottled(state,draft()):
		state.draft={}
		initialize()
		history.clear()
		future.clear()
	if not draft().has("sea_source"):
		draft().sea_source=source
		if not source.is_empty() and draft().recipient.is_empty() and not draft().myself:
			draft().recipient=t("海那边的你","Across the sea")
	bind_page()

func _available_scraps(key:String)->String:
	if not filed(key).is_empty():return ""
	var saved:Dictionary=draft() if active_letter()==key else state.get("shelved",{}).get(key,{})
	return saved.get("shared_word","*")

func _reply_from_sea(key:String,word:String)->void:
	if not is_instance_valid(coast) or _available_scraps(key) not in ["*",word]:return
	# The current letter was saved before entering the shore. Save the new
	# draft and its paper clipping together, without writing intermediate states.
	close_coast()
	_take_sea_sheet(key)
	if not draft().has("shared_word"):
		var material:String=folio.received_word(word)
		var dims:Vector2=folio.clipping_size(material,folio.texture(material))
		var rows:=0
		for line in editor.get_line_count():rows+=1+editor.get_line_wrap_count(line)
		var top:float=editor.position.y+editor.get_line_height()*rows+22
		if top+dims.y>PAGE.size.y-18:
			page_change(1,true)
			top=editor.position.y+22
		var count:int=leaf().layers.size()
		insert(material,Vector2(118,maxf(114,top+dims.y*.5)))
		if leaf().layers.size()>count:
			draft().shared_word=word
			draft().word_attached=true
			pending_sea_scrap=word
	# Picking up the pen clears old hints. Report a failed write afterwards
	# and keep the clipping on the paper for the next successful save.
	pick_tool("type")
	save_game()

func close_coast()->void:
	remove_child(coast)
	coast.queue_free()
	coast=null
	if is_instance_valid(bottle):
		bottle.show()
		bottle.set_process(true)
		bottle.update_tray()
	else:
		ui.show()
		if front.tool=="type" and not review:focus_writer()
	queue_redraw()

func review_controls()->void:
	if choosing():
		for c in controls.get_children():c.position+=Vector2(-355,-2)
		destinations()
		return
	if work().pages.size()>1:
		for c in controls.get_children():c.position.y-=664
	action("Edit",t("返回","Back"),Rect2(31,743,146,56),back_to_edit)
	if reading:
		action("Reply",t("回信","Reply"),Rect2(1110,740,248,57),reply)
		action("Export",t("导出","Export"),Rect2(215,746,155,52),export_work)
	elif session.context=="farewell":
		# A read-only LineEdit shows only the last few letters after typing.
		# Wrap directly on an unruled envelope before committing the ending.
		if FONT.get_string_size(address.text,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x>address.size.x-8:
			address.hide()
			var slip:=label(controls,"",Rect2(1093,446,274,120),20,Color("58372d"))
			slip.name="ProofRecipient"
			slip.add_theme_font_override("font",FONT)
			slip.resized.connect(queue_redraw)
			slip.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			slip.text=address.text
			slip.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			slip.mouse_filter=Control.MOUSE_FILTER_IGNORE
		action("CampaignFinish",t("折成纸飞机","Fold into a plane"),Rect2(1045,733,305,59),session.finish_letter)
	elif session.context=="bookshop":
		action("SaveParcel",t("收回书店草稿箱","Keep in bookshop"),Rect2(1032,739,331,59),session.leave)


func has_content()->bool:
	for p in work().pages:
		if p.has("legacy_piece") or not p.text.strip_edges().is_empty():return true
		for layer in p.layers:
			if not layer.has("id") or folio.eligible(layer.id):return true
	return false

func ready_to_pack()->bool:
	if has_content():return true
	message(t("先写点什么，或贴一片素材。","Write a line or add a clipping first."))
	return false

func approach(focus:Control)->void:
	focus.pivot_offset=Desk.SURFACE.get_center()
	focus.scale=Vector2.ONE*.94
	focus.modulate.a=0.0
	var motion:=focus.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	motion.tween_property(focus,"scale",Vector2.ONE,.24)
	motion.tween_property(focus,"modulate:a",1.0,.16)

func open_bottle()->void:
	if is_instance_valid(bottle) or not ready_to_pack():return
	bottle=preload("bottle.gd").new()
	bottle.office=self;bottle.opening=reading;bottle.pages=work().pages.size()
	bottle.image=sheet.get_texture()
	if reading:
		bottle.kind=int(state.archive[shelf_index].meta.kind)
		bottle.tag=state.archive[shelf_index].meta.tag
	ui.hide()
	add_child(bottle)
	approach(bottle)
	queue_redraw()

func close_bottle()->void:
	remove_child(bottle);bottle.queue_free();bottle=null;ui.show();approach(ui);queue_redraw()

func keep(kind:String,details:Dictionary={})->bool:
	if reading or not ready_to_pack():return false
	if not state.has("archive"):state.archive=[]
	var stamp:=int(Time.get_unix_time_from_system())
	var entry:={"kind":kind,"meta":details,"created":stamp,"work":draft().duplicate(true)}
	if kind=="future":entry.due=stamp+365*86400
	entry.work.erase("folding")
	if not state.archive.is_empty():
		var prev:Dictionary=state.archive.back()
		if prev.kind==kind and prev.meta==details:
			var same:bool=Shore.same_bottle_sheet(prev.work,entry.work) if kind=="bottle" else prev.work==entry.work
			if same:
				message(t("已在私人信箱里","Already in your mailbox"));return true
	state.archive.append(entry)
	if not save_game():state.archive.pop_back();return false
	audio.play("PAPER_SLIDE")
	message(t("收在私人信箱里了。","Kept in your private mailbox."))
	return true

func new_letter()->void:
	_open_mailbox_sheet({})

func reply()->void:
	_open_mailbox_sheet({},state.archive[shelf_index])

func _needs_draft(document:Dictionary)->bool:
	# Preserve even an unfinished collage or an addressed but unwritten letter.
	var started:bool=not document.has("sea_source") and (document.myself or not document.recipient.strip_edges().is_empty())
	for p in document.pages:
		if p.has("legacy_piece") or not p.text.strip_edges().is_empty() or not p.layers.is_empty():
			started=true
			break
	if not started:return false
	for entry in state.get("archive",[]):
		if entry.kind in ["draft","bottle"] and Shore.same_bottle_sheet(entry.work,document):return false
	return true

func _open_mailbox_sheet(document:Dictionary,answering:Dictionary={})->void:
	# A private reply starts on personal paper. Only a saved sea draft
	# can restore the independent bottle or its original incoming letter.
	var key:="own"
	if document.has("sea_source"):
		var source:String=document.sea_source
		key="sea_personal" if source.is_empty() else source
		if key=="own" or Source.CASES.has(key):return
	var previous:=state
	var current:=active_letter()
	# Stage the shelf, the displaced draft and the new paper in one write.
	# Do not swap controls, switch the page or clear undo until it succeeds.
	state=previous.duplicate()
	state.shelved=previous.get("shelved",{}).duplicate()
	state.shelved[current]=previous.draft
	state.active_letter=key
	state.draft=state.shelved.get(key,{}).duplicate()
	state.shelved.erase(key)
	initialize()
	if _needs_draft(draft()):
		state.archive=previous.get("archive",[]).duplicate()
		state.archive.append({"kind":"draft","meta":{},"created":int(Time.get_unix_time_from_system()),"work":draft().duplicate(true)})
	state.draft=document.duplicate(true)
	initialize()
	if not answering.is_empty():
		draft().reply_to=answering.created
		draft().recipient=answering.work.recipient
	if not save_game():
		state=previous
		return
	if current!=key:
		load_page()
	else:
		history.clear();future.clear();text_time=0
		status.hide()
		back_to_edit()

func archive()->void:
	if sharing_print:return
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
		if entry.get("meta",{}).get("adrift",false):title=t("漂流瓶 · 已放流","Bottle · Adrift")
		var when:String=Time.get_date_string_from_unix_time(int(entry.get("due",entry.created)))
		if entry.get("due",0)>Time.get_unix_time_from_system():title+=t(" · 提前打开"," · Open early")
		var b:=button(stack,title+"    "+when+"    "+str(entry.work.recipient).left(12),Rect2(),read_entry.bind(i),true)
		b.custom_minimum_size=Vector2(665,58);b.name="Read"+str(i)
	if entries.is_empty():label(modal,t("还没有收藏的信。","No saved letters yet."),Rect2(392,271,540,58))
	label(modal,t(Coast.OFFLINE,Coast.OFFLINE_EN),Rect2(380,614,692,59),19)

func read_entry(i:int)->void:
	close_modal()
	if state.archive[i].kind=="draft":
		_open_mailbox_sheet(state.archive[i].work)
		return
	reading=true;review=true;shelf_index=i;reading_page=0
	folio.closed=true;folio.query.hide();folio.layout();bind_page()
	if state.archive[i].kind in ["future","sealed"]:
		show_seal(state.archive[i])
	elif state.archive[i].kind=="bottle":
		await RenderingServer.frame_post_draw
		if is_inside_tree() and reading:open_bottle()

func show_seal(entry:Dictionary)->void:
	ui.hide()
	open_mail=Control.new();open_mail.size=Desk.SURFACE.size;open_mail.name="ReceivedEnvelope"
	add_child(open_mail)
	queue_redraw()
	var envelope:=Control.new()
	envelope.size=Vector2(588,322);envelope.position=Vector2(430,216)
	open_mail.add_child(envelope)
	var sealed:bool=entry.meta.get("wax","plain")!="plain"
	envelope.draw.connect(func():
		Supplies.paint_envelope(envelope,Rect2(Vector2.ZERO,envelope.size),entry.work.get("envelope_stock","cream"))
		Post.paint(envelope,Rect2(472,14,99,98),entry.work.get("postage",""))
		if sealed:
			# Older letters store only the depth. New off-centre impressions
			# also retain where the wax fell and where the die touched it.
			var seam:=Packing.Finish.SEAM
			var pool:=seam
			var contact:=seam
			var offsets:Array=entry.meta.get("wax_offsets",[])
			if offsets.size()==4:
				pool+=Vector2(offsets[0],offsets[1])
				contact+=Vector2(offsets[2],offsets[3])
			var scale_factor:=envelope.size.x/440.0
			envelope.draw_set_transform(envelope.size*.5-seam*scale_factor,0,Vector2.ONE*scale_factor)
			Packing.Finish.paint_wax(envelope,pool,contact,float(entry.meta.get("depth",1.0)))
			envelope.draw_set_transform(Vector2.ZERO))
	var seal:=button(open_mail,t("拆开","Unseal"),Rect2(577,580,301,58),func():
		audio.play("PAPER_SLIDE")
		var tween:=open_mail.create_tween()
		tween.tween_property(envelope,"position:y",740,.35)
		tween.tween_callback(func():
			open_mail.queue_free();open_mail=null;ui.show();queue_redraw()))
	seal.name="Unseal"
	var touch:=button(envelope,"",Rect2(Vector2.ZERO,envelope.size),seal.pressed.emit,true)
	touch.accessibility_name=seal.text
	seal.pressed.connect(func():seal.disabled=true;touch.disabled=true)

func start_seal()->void:
	if sharing_print:return
	if not ready_to_pack():return
	preview_work()
	if review:
		await RenderingServer.frame_post_draw
		if is_inside_tree() and review and not is_instance_valid(packing):pack()

func pack()->void:
	if not ready_to_pack() or is_instance_valid(packing):return
	preview=sheet.get_texture()
	packing=Packing.new();packing.name="FoldAndSeal";packing.audio=audio;packing.preview=preview
	packing.paper_style=int(leaf().paper);packing.envelope_stock=draft().get("envelope_stock","cream")
	packing.assigned_postage=true
	packing.postage_id=draft().get("postage","")
	packing.finished.connect(filed_private)
	ui.hide();add_child(packing)
	packing.restore(draft().get("folding",{}))
	approach(packing)
	packing.checkpoint.connect(func():draft().folding=packing.snapshot();defer_save())
	queue_redraw()

func filed_private(mark:String)->void:
	var details:={"stamp":mark,"wax":"sprig" if packing.working.impression_good else "partial","depth":packing.working.impression_depth}
	var pool:Vector2=packing.working.pool-Packing.Finish.SEAM
	var die:Vector2=packing.working.stamp_contact-Packing.Finish.SEAM
	if pool.length()>.5 or die.length()>.5:
		details.wax_offsets=[pool.x,pool.y,die.x,die.y]
	var sealed:Dictionary=packing.snapshot()
	remove_child(packing);packing.queue_free();packing=null
	ui.show();approach(ui);queue_redraw()
	draft().erase("folding")
	if keep("sealed",details):
		keepsake_action.emit("Make","sealed_letter")
	else:
		# A failed mailbox write must not force another fold and wax seal.
		draft().folding=sealed
		message(t("没存好。点「装进信封」再试，火漆还在。","Save failed. Choose the envelope to retry with this seal."))

func export_work()->void:
	if busy:return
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
	# A pre-atelier save may contain a flattened collage. Preserve it in the
	# user's original file, but never insert it into a new print or export.
	var clean:=work().duplicate(true)
	for key in ["pieces","studio_png","scrap_drawer","cuts"]:clean.erase(key)
	for page in clean.pages:
		page.layers=page.layers.filter(func(layer):return not layer.has("id") or folio.eligible(layer.id))
	var path:=preload("export.gd").write(clean,frames,folio.catalogue)
	busy=false
	if path=="":message(t("导出失败，草稿已保留。","Export failed. Draft retained."))
	else:
		message(path)
		if not "--qa-workbench" in OS.get_cmdline_user_args():OS.shell_open(path)

