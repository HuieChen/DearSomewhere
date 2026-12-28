extends Node2D
signal keepsake_action(word:String, source:String)

const Text=preload("res://extensions/collage_letter/scripts/v3/chinese.gd")
const Binder=preload("atelier/folio.gd")
const Composer=preload("res://extensions/collage_letter/scripts/v3/composer.gd")
const CutSheet=preload("res://extensions/collage_letter/scripts/v3/cut_sheet.gd")
const Packing=preload("res://modules/letter_office/folding_table.gd")
const Source=preload("res://extensions/collage_letter/scripts/v3/case_data.gd")
const Desk=preload("res://modules/letter_office/desk_view.gd")
const Supplies=preload("res://modules/letter_office/stationery_drawer.gd")
const Tools=preload("res://modules/letter_office/desk_tools.gd")
const Ink=preload("res://modules/letter_office/desk_ink.gd")
const FONT=preload("res://assets/fonts/grandma_20261205/Xiaolai-Regular.ttf")
const Letters=preload("res://modules/letter_office/desk_correspondence.gd")
const SAVE:="user://postal_writing_desk.json"
var request_index := 0
var day := 1
var audio
var composer
var modal:Control
var packing
var ui:Control
var status:Label
var state:Dictionary={"draft":{},"sent":[]}
var stocks:Array=[]
var postmarks:Array=[]
var heard_visits:Array=[]
var stock_index:=0
var drawer_page := 0
var lifted_scrap: Control
var pressed_scrap := -1
var scrap_press := Vector2.ZERO
var scrap_offset := Vector2.ZERO
var covered_stock: Array[CanvasItem] = []
var pressed_stock:CutSheet
var stock_cut:=-1
var stock_press:=Vector2.ZERO
var stock_grip:=Vector2.ZERO
var stock_preview:Control
var busy:=false
var delay:Timer
var preview:Texture2D
var tape_work

static func read_saved_desk()->Dictionary:
	if FileAccess.file_exists(SAVE):
		var saved=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if saved is Dictionary and saved.get("draft") is Dictionary and saved.get("sent") is Array:return saved
	return {}

func _ready()->void:
	Text.locale=str(get_meta("workshop_locale","zh"))
	var saved:=read_saved_desk()
	if not saved.is_empty():state=saved
	audio=preload("res://extensions/collage_letter/scripts/audio_manager.gd").new()
	add_child(audio)
	delay=Timer.new();delay.one_shot=true;delay.wait_time=.35;add_child(delay);delay.timeout.connect(save_game)
	load_page()

func t(zh:String,en:String)->String:return en if Text.locale=="en" else zh

func draft()->Dictionary:return state.draft

# Only public souvenirs, never the text or scans of someone else's mail.
# Add in delivery order so a saved cut keeps its index when another day opens.
func _round_sheet()->Dictionary:
	var sheet:=Source.item("on_my_round",t("沿路收来的小东西","Along my route"),"","printed","",2)
	sheet.cuts.append(Source.region(t("见字如面","With love")))
	sheet.notes={}
	for token:String in postmarks:
		if not Letters.ROUTE_NOTES.has(token):continue
		var notes:Array=Letters.ROUTE_NOTES[token]
		var line:Array=notes[int(notes.size()>1 and token in heard_visits)]
		sheet.body=t(line[0],line[1])
		# Store captions on the folio, never in a saved or sent clipping.
		sheet.notes[sheet.cuts.size()]=sheet.body
		match token:
			"mayor:4":
				sheet.cuts.append(Source.image_scrap(t("南星的爪印","A paw print"),"ornament","res://assets/ui/inspection/paw_seal.png",[0,0,1,1]))
			"theo:3":
				sheet.cuts.append(Source.image_scrap(t("唱片店","Record shop"),"photo","res://assets/authoring/coastal_shop_interiors_20261206/record_store.webp",[.11,.12,.78,.74]))
			"blank:2":
				var word:=Source.region(t("还记得","I remember"))
				word.print_variant=4
				sheet.cuts.append(word)
			"radio:3":
				sheet.cuts.append(Source.image_scrap(t("收音机","Radio"),"ornament","res://assets/authoring/arthur_radio_20261211/radio.png",[0,0,1,1]))
			"music_home:2":
				sheet.cuts.append(Source.image_scrap("Siri","ornament","res://assets/authoring/neighbours_20261109/siri.png",[0,0,1,1]))
		sheet.cuts.back().postmark=token
	return sheet

# In the four-stop build the radio and Siri used slots 3 and 4. Reconcile only
# the pieces we can identify, including those kept in the drawer. Never rewrite
# the actual artwork, words or positions on an existing letter.
func _align_postmarks(sheet:Dictionary)->void:
	var cuts:Dictionary=draft().get("cuts",{})
	if not cuts.has(sheet.id):return
	var replacements:Dictionary={}
	for record:Dictionary in draft().get("pieces",[])+draft().get("scrap_drawer",[]):
		var piece:Dictionary=record.get("data",{})
		if piece.get("source","")!=sheet.id:continue
		var token:String=piece.get("postmark","")
		if token.is_empty():
			match str(piece.get("asset_path","")).get_file():
				"radio.png":token="radio:3"
				"raccoon.webp","siri.png":token="music_home:2"
		if token.is_empty():continue
		var slot:int=sheet.cuts.find_custom(func(cut):return cut.get("postmark","")==token)
		var old:=int(piece.get("cut_index",-1))
		if slot>0 and old>0 and old!=slot:
			replacements[old]=slot
			piece.cut_index=slot
	if not replacements.is_empty():
		cuts[sheet.id]=cuts[sheet.id].map(func(index):return replacements.get(index,index))

func prepare_commission()->void:
	# JSON reopens numeric indices as floats. Keep hit tests and return_cut()
	# on the same integer slots, including when a shelved draft is restored.
	var used:Dictionary=draft().get("cuts",{})
	for source:String in used:
		used[source]=used[source].map(func(index):return int(index))
	stocks.clear()
	var who:=active_letter()
	var ids:Array=Source.CASES[who].ids if Source.CASES.has(who) else ["receipt","train","mic","record","literature"]
	for item:Dictionary in Source.objects():
		if item.id in ids:stocks.append(item)
	var catalogue := Source.library()
	if who=="own":
		stocks = catalogue + stocks
		if not postmarks.is_empty():
			var route:=_round_sheet()
			_align_postmarks(route)
			stocks.push_front(route)
	else:stocks.append_array(catalogue)
	for word in state.get("rewards",[]):
		stocks.append(_reply_sheet(str(word)))
	stock_index=0
	composer=Composer.new()
	composer.name="LetterOnWritingDesk"
	composer.typed_body=str(draft().get("typed_body",""))
	composer.typed_styles=str(draft().get("typed_styles",""))
	composer.paper_style=int(draft().get("paper_style",1))
	add_child(composer)
	var pose:=Desk.page_pose(Composer.PAGE)
	composer.position=pose.origin
	composer.scale=pose.get_scale()
	if not draft().get("seated_coordinates",false):
		var old:=Transform2D(-.055,Vector2(1,.48),0,Vector2(-125,318))
		var converted:Array=[]
		for xy:Array in draft().get("loose_tape",[]):
			var pt:Vector2=Transform2D(-.035,Vector2(.97,.84),0,Vector2(-120,122))*(old.affine_inverse()*Vector2(xy[0],xy[1]))
			converted.append([pt.x,pt.y])
		draft().loose_tape=converted
		draft().seated_coordinates=true
	if not draft().get("window_table_v2",false) and not draft().get("loose_tape",[]).is_empty():
		var previous:=Transform2D(-.035,Vector2(.97,.84),0,Vector2(-120,122))
		var moved:Array=[]
		for xy:Array in draft().loose_tape:
			var old_table:=Transform2D(-.035,Vector2(.94,.74),0,Vector2(-93,192))
			var point:Vector2=old_table*(previous.affine_inverse()*Vector2(xy[0],xy[1]))
			moved.append([point.x,point.y])
		draft().loose_tape=moved
	draft().window_table_v2=true
	if not draft().get("larger_window_page",false):
		var old_table:=Transform2D(-.035,Vector2(.94,.74),0,Vector2(-93,192))
		var remapped:Array=[]
		for coord in draft().get("loose_tape",[]):
			var desk_point:Vector2=Desk.OLD_LETTER_POSE*(old_table.affine_inverse()*Vector2(coord[0],coord[1]))
			remapped.append([desk_point.x,desk_point.y])
		draft().loose_tape=remapped
		draft().larger_window_page=true
	if not draft().get("single_surface_v1",false):
		var moved_tape:Array=[]
		for coord:Array in draft().get("loose_tape",[]):
			var point:Vector2=Desk.PRE_ATELIER_POSE*(Desk.OLD_LETTER_POSE.affine_inverse()*Vector2(coord[0],coord[1]))
			moved_tape.append([point.x,point.y])
		draft().loose_tape=moved_tape
		draft().single_surface_v1=true
	if not draft().get("atelier_page",false):
		var rebase:=pose*Desk.PRE_ATELIER_POSE.affine_inverse()
		var strip:Array=[]
		for xy:Array in draft().get("loose_tape",[]):
			var p:Vector2=rebase*Vector2(xy[0],xy[1])
			strip.append([p.x,p.y])
		draft().loose_tape=strip
		draft().atelier_page=true
	composer.custom_stock=int(draft().get("custom_stock",-1))
	composer.install_studio(str(draft().get("studio_png","")))
	composer.install_writer(bool(draft().get("handwritten",false)))
	composer.writer.accessibility_name=t("在委托信上写字","Write on the commissioned letter")
	composer.restore(draft().get("pieces",[]))
	composer.changed.connect(_edited_sheet)
	composer.fragment_released.connect(_drop_on_drawer)
	composer.picked.connect(func():audio.play("PAPER_PICK"))
	tape_work=preload("res://modules/letter_office/tape_work.gd").new()
	add_child(tape_work)

func load_page()->void:
	prepare_commission()
	surface_tools()

func desk_tools()->void:
	for id:String in ["beads","spoon","candle","seal"]:
		var r:Rect2=Tools.AREAS[id]
		var tilt:float={"seal":-.19,"spoon":-.13,"beads":.07,"candle":0.0}[id]
		draw_set_transform(r.get_center(),tilt)
		Tools.paint(self,id,Rect2(-r.size*.5,r.size))
		draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw()->void:
	Desk.draw_surface(self,is_instance_valid(packing))
	if not is_instance_valid(packing):draw_commission()

func draw_commission()->void:
	draw_texture_rect_region(Desk.STOCK,Rect2(Desk.PAGE.position+Vector2(-5,8),Desk.PAGE.size),Desk.STOCK_REGION,Color("331b116e"))
	desk_tools()
	Desk.envelope_face(self,Desk.OUTGOING,draft().get("envelope_stock","cream")=="kraft")
	Tools.paint(self,"tape",Tools.AREAS.tape)
	if is_instance_valid(tape_work) and tape_work.holding!="knife":
		Tools.paint(self,"knife",Tools.AREAS.knife)

func label(parent:Node,caption:String,r:Rect2,point:=20,color:=Color("473b31"))->Label:
	var l:=Label.new()
	l.text=Text.show(caption);l.position=r.position;l.size=r.size
	l.add_theme_font_override("font",FONT);l.add_theme_font_size_override("font_size",point)
	l.add_theme_color_override("font_color",color);l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(l);return l

func button(parent:Node,caption:String,r:Rect2,action:Callable,quiet:=false)->Button:
	var b:=Button.new();b.position=r.position;b.size=r.size;b.text=Text.show(caption)
	b.add_theme_font_override("font",FONT);b.add_theme_font_size_override("font_size",20)
	var theme_rules=load("res://scripts/ui/paper_ui.gd")
	if quiet:
		for style:String in ["normal","hover","pressed","hover_pressed","disabled"]:b.add_theme_stylebox_override(style,StyleBoxEmpty.new())
		b.add_theme_color_override("font_color",Color("594533"))
		b.add_theme_color_override("font_hover_color",Color("88492f"))
		b.add_theme_color_override("font_pressed_color",Color("402e23"))
		b.add_theme_color_override("font_focus_color",Color("594533"))
		b.add_theme_color_override("font_hover_pressed_color",Color("402e23"))
		b.add_theme_stylebox_override("focus",theme_rules.ink_focus())
	else:
		theme_rules.apply_button_style(b,false)
		theme_rules.apply_stationery_action(b,false)
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	theme_rules.NavigationMark.caption(b,b.text)
	b.pressed.connect(action);parent.add_child(b);return b

func surface_tools()->void:
	if is_instance_valid(ui):remove_child(ui);ui.queue_free()
	ui=Control.new();ui.size=Desk.SURFACE.size;ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	if not is_instance_valid(packing):commission_tools()

func commission_tools()->void:
	var printed:=CutSheet.new()
	for sheet:Dictionary in stocks:
		for clip:Dictionary in sheet.cuts:
			if clip.get("book_print",false):clip.reader_leaf=true
	printed.name="PrintedStock"
	printed.size=Binder.OPEN_SIZE
	printed.position=Binder.ORIGIN
	var binding:=Binder.furniture("rings")
	printed.binding=binding
	printed.inline_folio=true
	printed.scissors=true
	printed.focus_mode=Control.FOCUS_ALL
	ui.add_child(printed)
	printed.sound.connect(func(event):audio.play(event))
	printed.cut.connect(func(region:Dictionary,index:int):take_cut(printed,region,index))
	printed.pickup.connect(_press_stock.bind(printed))
	printed.gui_input.connect(_folio_key.bind(printed))
	_show_stock(0)

	var previous:=button(ui,"‹",Rect2(40,588,52,44),func():_turn_folio(-1),true)
	previous.name="PreviousMaterial"
	previous.accessibility_name=t("上一页素材","Previous material page")
	var next:=button(ui,"›",Rect2(426,588,52,44),func():_turn_folio(1),true)
	next.name="NextMaterial"
	next.accessibility_name=t("下一页素材","Next material page")
	var random:=button(ui,t("换一页","Shuffle"),Rect2(115,588,116,44),_random_material,true)
	random.name="RandomMaterial"
	var count:=label(ui,"",Rect2(277,588,135,44),17,Color("274e4e"))
	count.name="SourcePage"
	count.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	count.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_update_stock_number()
	for arrow in [previous,next]:arrow.add_theme_font_size_override("font_size",28)
	var material:=button(ui,t("委托","Job"),Rect2(497,218,65,49),_first_source.bind(false),true)
	material.name="JobMaterials"
	var books:=button(ui,t("选文","Texts"),Rect2(497,284,65,49),_first_source.bind(true),true)
	books.name="Literature"
	var stored:=button(ui,t("留存","Saved"),Rect2(497,350,65,49),open_saved_scraps,true)
	stored.name="SavedScraps"
	for tab:Button in [material,books,stored]:
		tab.add_theme_font_size_override("font_size",16)
		var style:=Binder.tab_style([material,books,stored].find(tab))
		for mode in ["normal","hover","pressed","hover_pressed"]:tab.add_theme_stylebox_override(mode,style)
	var pending:=_pending_reply()
	var requests:=button(ui,t("看回信","Read reply") if pending>=0 else t("代写委托","Help write"),Desk.LETTERS,_read_incoming,true)
	requests.name="ResidentLetters"
	if pending>=0:requests.add_theme_color_override("font_color",Color("873c2a"))
	for tool in [["knife","DeskKnife",t("拿起刻刀","Pick up the craft knife"),tape_work.take_knife],["tape","DeskTape",t("拉出胶带","Unroll the tape"),tape_work.start_strip],["seal","DeskSeal",t("火漆章 · 折信封缄","Wax seal · Fold and seal"),begin_packaging]]:
		var hit:=button(ui,"",Tools.AREAS[tool[0]],tool[3],true)
		hit.name=tool[1]
		hit.accessibility_name=tool[2]
	var pull:=button(ui,t("换纸","Stationery"),Desk.DRAWER_PULL,open_stationery,true)
	pull.name="StationeryDrawer"
	pull.accessibility_name=t("换信纸 / 信封","Change paper or envelope")
	status=label(ui,"",Rect2(511,54,800,42),20,Ink.IVORY)
	status.add_theme_color_override("font_outline_color",Color("643c28"))
	status.add_theme_constant_override("outline_size",4)
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	ui.accessibility_description=t("点击信纸写字，从左侧素材夹剪下纸片来拼贴。","Click the sheet to write. Add clippings from the folio on the left.")

func _first_source(literature:bool)->void:
	for i in stocks.size():
		var cuts:Array=stocks[i].cuts
		if not cuts.is_empty() and bool(cuts[0].get("book_print",false))==literature:
			stock_index=i
			_show_stock(0)
			audio.play("PAGE_TURN")
			return

func _show_stock(page:int)->void:
	var printed:=ui.get_node_or_null("PrintedStock") as CutSheet
	if printed==null or stocks.is_empty():return
	printed.show_stock(stocks[stock_index],draft().get("cuts",{}).get(stocks[stock_index].id,[]),page)
	printed.accessibility_name=t("素材夹 · 剪下素材","Material folio · Cut a piece")
	_update_stock_number()

func _update_stock_number()->void:
	var count:=ui.get_node_or_null("SourcePage") as Label
	if count:count.text="%02d  /  %02d"%[stock_index+1,stocks.size()]

func _turn_folio(direction:int)->void:
	var printed:=ui.get_node("PrintedStock") as CutSheet
	var next_page:int=printed.page+direction
	if next_page>=0 and next_page<printed.page_count():
		printed.turn_page(direction)
		return
	stock_index=posmod(stock_index+direction,stocks.size())
	_show_stock(0 if direction>0 else CutSheet.last_page(stocks[stock_index]))
	audio.play("PAGE_TURN")

func _random_material()->void:
	if stocks.size()<2:return
	stock_index=posmod(stock_index+randi_range(1,stocks.size()-1),stocks.size())
	_show_stock(randi_range(0,CutSheet.last_page(stocks[stock_index])))
	audio.play("PAGE_TURN")

func _folio_key(event:InputEvent,sheet:CutSheet)->void:
	if not event is InputEventKey or not event.pressed or event.echo:return
	match event.keycode:
		KEY_ENTER,KEY_SPACE:
			if sheet.browsing>=0:
				sheet.take_region(sheet.browsing)
			else:
				for index:int in sheet.visible_indices():
					if index not in sheet.removed:
						sheet.take_region(index)
						break
		KEY_UP,KEY_DOWN:
			sheet.browse_next(1 if event.keycode==KEY_DOWN else -1)
		KEY_LEFT,KEY_PAGEUP:_turn_folio(-1)
		KEY_RIGHT,KEY_PAGEDOWN:_turn_folio(1)
		_:return
	get_viewport().set_input_as_handled()

func open_stationery()->void:
	if busy or is_instance_valid(modal):return
	var drawer:=Supplies.new()
	drawer.name="EnvelopeDrawer"
	drawer.office=self
	modal=drawer
	add_child(drawer)
	audio.play("PAPER_SLIDE")

func take_supply(kind:String)->void:
	if not is_instance_valid(modal) or modal.name!="EnvelopeDrawer":return
	var previous:=draft().duplicate(true)
	var is_paper:bool=Supplies.PAPER_STYLES.has(kind)
	if is_paper:
		composer.custom_stock=-1
		composer.paper_style=Supplies.PAPER_STYLES[kind]
		composer.queue_redraw()
	elif kind in ["cream","kraft"]:
		draft().envelope_stock=kind
	else:return
	draft().erase("folding")
	if not save_game():
		state.draft=previous
		composer.custom_stock=int(previous.get("custom_stock",-1))
		composer.paper_style=int(previous.get("paper_style",1))
		composer.queue_redraw()
	else:
		audio.play("PAPER_PICK")
	close_modal()
	ui.get_node("StationeryDrawer").grab_focus()

func open_stock()->void:
	if busy or is_instance_valid(modal) or is_instance_valid(packing):return
	ui.get_node("PrintedStock").grab_focus()

func open_saved_scraps()->void:
	if busy or is_instance_valid(modal) or is_instance_valid(packing):return
	modal=Control.new()
	modal.name="SavedScrapPocket"
	modal.z_index=4
	modal.size=Desk.SURFACE.size
	add_child(modal)
	show_kept_scraps()
	button(modal,"×",Rect2(1209,290,40,38),close_modal)

func _refresh_scrap_pocket()->void:
	close_modal()
	open_saved_scraps()

func _drop_on_drawer(part: Control,release_at:Vector2) -> void:
	if is_instance_valid(modal) or is_instance_valid(packing): return
	var pocket:=ui.get_node("SavedScraps") as Button
	if pocket.get_global_rect().has_point(release_at):store_scrap(part)

const SCRAP_TRAY := Rect2(842,290,362,192)
const POCKET_SIZE := Vector2(171,86)

func _kept_scraps() -> Array:
	var kept: Array = draft().get("scrap_drawer",[])
	for i in kept.size():
		if not kept[i].has("cell"): kept[i].cell=i
	return kept

func _cell_at(point: Vector2) -> int:
	var local := point - SCRAP_TRAY.position - Vector2(10,10)
	if not Rect2(Vector2.ZERO,POCKET_SIZE*2).has_point(local): return -1
	return drawer_page*4 + floori(local.x/POCKET_SIZE.x) + 2*floori(local.y/POCKET_SIZE.y)

func _move_kept(index: int, cell: int) -> void:
	var kept := _kept_scraps()
	if cell<0 or index<0 or index>=kept.size() or int(kept[index].cell)==cell: return
	var previous: int = kept[index].cell
	for other: Dictionary in kept:
		if int(other.cell)==cell:
			other.cell=previous
			break
	kept[index].cell=cell
	save_game()
	audio.play("PAPER_SLIDE")
	_refresh_scrap_pocket()

func store_scrap(part: Control) -> void:
	if not is_instance_valid(part) or not composer.fragments.has(part): return
	var kept := _kept_scraps()
	var occupied := {}
	for previous: Dictionary in kept: occupied[int(previous.cell)]=true
	var cell:=0
	while occupied.has(cell): cell+=1
	kept.append({"cell":cell,"data":part.data.duplicate(true), "rotation":part.rotation, "scale":[part.scale.x,part.scale.y]})
	draft().scrap_drawer = kept
	composer.selected = part
	composer.remove_selected()
	drawer_page = floori(float(cell)/4)
	audio.play("PAPER_SLIDE")
	save_game()

func show_kept_scraps() -> void:
	var kept := _kept_scraps()
	var last_page:=0
	for record: Dictionary in kept: last_page=maxi(last_page,floori(float(record.cell)/4))
	drawer_page=clampi(drawer_page,0,last_page)
	var tray := Control.new()
	tray.name = "ScrapCompartments"
	tray.position = SCRAP_TRAY.position
	tray.size = SCRAP_TRAY.size
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.add_child(tray)
	tray.draw.connect(func():tray.draw_texture_rect(Desk.Art.get_art("tray"),Rect2(Vector2.ZERO,tray.size),false))
	for index in kept.size():
		var record: Dictionary = kept[index]
		var cell := int(record.cell)
		if floori(float(cell)/4)!=drawer_page: continue
		var pos := Vector2(18+(cell%2)*171,16+floori(float(cell%4)/2)*86)
		var pick := button(tray,"",Rect2(pos,Vector2(154,76)),_activate_kept_scrap.bind(index),true)
		# The pointer is handled below, not by BaseButton. A release after
		# cancelling must never activate the pocket. Keep keyboard activation.
		pick.button_mask=0
		pick.name = "KeptScrap%d" % index
		pick.accessibility_name = t("取回纸片","Take scrap") + " · " + Text.show(str(record.data.get("word","")))
		var dims := Composer.fragment_dimensions(record.data)
		var sample = Composer.Piece.new()
		sample.setup(record.data,Vector2.ZERO,dims)
		pick.gui_input.connect(_scrap_press_input.bind(index,pick,sample))
		pick.tooltip_text=t("拖到另一格，或放回信纸。","Move to another pocket or back to the letter.")
		sample.mouse_filter=Control.MOUSE_FILTER_IGNORE
		sample.movable=false
		sample.rotation=record.rotation
		var stored_scale := Vector2(record.scale[0],record.scale[1])
		var envelope := Transform2D(sample.rotation,stored_scale,0,Vector2.ZERO)*Rect2(Vector2.ZERO,dims)
		sample.scale=stored_scale*minf(1.0,minf(145.0/envelope.size.x,68.0/envelope.size.y))
		sample.position=(pick.size-dims)*.5
		pick.add_child(sample)
	if last_page>0:
		for direction in [-1,1]:
			var turn:=button(modal,"◀" if direction<0 else "▶",Rect2(916 if direction<0 else 1044,490,54,42),func():drawer_page+=direction;_refresh_scrap_pocket(),true)
			turn.disabled=drawer_page+direction<0 or drawer_page+direction>last_page
			turn.accessibility_name=t("翻纸片抽屉","Turn the scrap drawer page")

func _activate_kept_scrap(index: int) -> void:
	if pressed_scrap<0: retrieve_scrap(index)

func _scrap_press_input(event: InputEvent, index: int, pick: Control, sample: Control) -> void:
	if pressed_scrap>=0:return
	if event is InputEventKey and event.pressed and event.shift_pressed:
		var delta: int = {KEY_LEFT:-1,KEY_RIGHT:1,KEY_UP:-2,KEY_DOWN:2}.get(event.keycode,0)
		if delta:
			var cell: int = _kept_scraps()[index].cell
			var to_cell := cell+delta
			if to_cell>=drawer_page*4 and to_cell<drawer_page*4+4 and (absi(delta)==2 or floori(float(cell)/2)==floori(float(to_cell)/2)):
				_move_kept(index,to_cell)
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and not event.canceled:
		pressed_scrap = index
		scrap_press = modal.get_global_transform().affine_inverse() * pick.get_global_transform() * event.position
		# Undo the thumbnail fit before applying the saved size and angle.
		var local:Vector2=sample.get_transform().affine_inverse()*event.position
		var record:Dictionary=_kept_scraps()[index]
		var stored:=Vector2(record.scale[0],record.scale[1])
		scrap_offset=((local.clamp(Vector2.ZERO,sample.size)-sample.pivot_offset)*stored).rotated(record.rotation)
		pick.accept_event()

func _notification(what:int)->void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if pressed_scrap>=0:_reset_drawer_drag()
		if stock_cut>=0:_reset_stock()

func _press_stock(index:int,at:Vector2,grip:Vector2,sheet:CutSheet)->void:
	pressed_stock=sheet
	stock_cut=index
	stock_press=at
	stock_grip=grip

func _reset_stock()->void:
	if is_instance_valid(stock_preview):
		stock_preview.hide()
		stock_preview.queue_free()
	stock_preview=null
	if is_instance_valid(pressed_stock):
		pressed_stock.in_transit=-1
		pressed_stock.queue_redraw()
	pressed_stock=null
	stock_cut=-1

func _handle_stock(event:InputEvent)->void:
	if not is_instance_valid(pressed_stock) or not pressed_stock.is_visible_in_tree() or not is_instance_valid(composer):
		_reset_stock()
		return
	if (event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE
			or event is InputEventMouseButton and (event.canceled or event.pressed)
			or event is InputEventMouseMotion and not (event.button_mask & MOUSE_BUTTON_MASK_LEFT)):
		_reset_stock()
		return
	if not event is InputEventMouse:return
	var at:Vector2=composer.get_global_transform_with_canvas().affine_inverse()*event.position
	var over_page:=Composer.PAGE.has_point(at)
	if stock_preview==null and event.position.distance_to(stock_press)>7.0:
		# The temporary piece is never part of the autosaved composition.
		var data:Dictionary=pressed_stock.data.cuts[stock_cut].duplicate(true)
		data.id=pressed_stock.data.id+"_"+str(stock_cut)
		data.source=pressed_stock.data.id
		data.fragment=true
		var preview:=Composer.Piece.new()
		preview.setup(data,Vector2.ZERO,Composer.fragment_dimensions(data))
		preview.movable=false
		preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
		preview.z_index=4
		composer.add_child(preview)
		stock_preview=preview
		pressed_stock.in_transit=stock_cut
		pressed_stock.queue_redraw()
	if stock_preview!=null:
		var pos:=at-stock_grip*stock_preview.size
		stock_preview.position=pos.clamp(Composer.PAGE.position,Composer.PAGE.end-stock_preview.size) if over_page else pos
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		if stock_preview==null or over_page:pressed_stock.take_region(stock_cut)
		_reset_stock()

func _scrap_center(page_at:Vector2)->Vector2:
	var center:=page_at-scrap_offset
	if Composer.PAGE.has_point(page_at):
		var valid:=Composer.PAGE.grow(-1.0)
		center=center.clamp(valid.position,valid.end)
	return center

func _input(event: InputEvent) -> void:
	if stock_cut>=0:
		_handle_stock(event)
		get_viewport().set_input_as_handled()
		return
	if pressed_scrap<0 or not is_instance_valid(modal): return
	if (event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE
			or event is InputEventMouseButton and (event.canceled or (event.pressed and event.button_index==MOUSE_BUTTON_RIGHT))
			or event is InputEventMouseMotion and not (event.button_mask & MOUSE_BUTTON_MASK_LEFT)):
		_reset_drawer_drag()
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventMouse: return
	var point: Vector2 = modal.get_global_transform_with_canvas().affine_inverse()*event.position
	var page_at:Vector2=composer.get_transform().affine_inverse()*point
	var center:=_scrap_center(page_at)
	var dragging:=is_instance_valid(lifted_scrap) or point.distance_to(scrap_press)>7
	if event is InputEventMouseMotion:
		if dragging and not is_instance_valid(lifted_scrap):
			_lift_kept_scrap(pressed_scrap)
		if is_instance_valid(lifted_scrap):
			lifted_scrap.position = composer.get_transform()*center-lifted_scrap.pivot_offset
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		var index := pressed_scrap
		_reset_drawer_drag()
		if not dragging:
			retrieve_scrap(index)
		elif SCRAP_TRAY.has_point(point):
			# The tray covers the right edge of the letter.
			_move_kept(index,_cell_at(point))
		elif Composer.PAGE.has_point(page_at):
			retrieve_scrap(index,center,true)
		get_viewport().set_input_as_handled()

func _lift_kept_scrap(index: int) -> void:
	var kept := _kept_scraps()
	if index < 0 or index >= kept.size(): return
	var record: Dictionary = kept[index]
	for child in modal.get_children():
		if child is CanvasItem and child.visible and child.name!="ScrapCompartments":
			covered_stock.append(child)
			child.hide()
	var pocket=modal.find_child("KeptScrap%d"%index,true,false)
	if is_instance_valid(pocket):
		for sample in pocket.get_children():
			if sample is Composer.Piece:
				covered_stock.append(sample)
				sample.hide()
	var piece = Composer.Piece.new()
	piece.setup(record.data,Vector2.ZERO,Composer.fragment_dimensions(record.data))
	piece.movable = false
	piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
	piece.rotation = record.rotation+composer.rotation
	piece.scale = Vector2(record.scale[0],record.scale[1])*composer.scale
	modal.add_child(piece)
	lifted_scrap = piece
	composer.show()
	audio.play("PAPER_PICK")

func _reset_drawer_drag() -> void:
	pressed_scrap = -1
	for child in covered_stock:
		if is_instance_valid(child): child.show()
	covered_stock.clear()
	if is_instance_valid(lifted_scrap):
		lifted_scrap.hide()
		lifted_scrap.queue_free()
		if is_instance_valid(modal) and modal.name=="CuttingDesk":composer.hide()
		lifted_scrap = null

func retrieve_scrap(index: int, center := Composer.PAGE.position + Vector2(106,140), dragged:=false) -> void:
	var kept := _kept_scraps()
	if index<0 or index>=kept.size(): return
	var record: Dictionary = kept.pop_at(index)
	var piece = composer.add_fragment(record.data,center-Composer.fragment_dimensions(record.data)*.5)
	piece.rotation = record.rotation
	piece.scale = Vector2(record.scale[0],record.scale[1])
	composer.selected = piece
	close_modal()
	audio.play("PAPER_SLIDE" if dragged else "PAPER_PICK")
	save_game()

func take_cut(sheet,region:Dictionary,index:int)->void:
	var id:String=sheet.data.id
	if not draft().has("cuts"):draft().cuts={}
	draft().cuts[id]=sheet.removed.duplicate()
	var data:=region.duplicate(true)
	data.merge({"id":id+"_"+str(index),"source":id,"cut_index":index,"fragment":true})
	var slot:int=composer.fragments.size()%8
	var offset:=Vector2(46+175*(slot%2),96+94*floori(slot/2.0))
	var at:=stock_preview.position if is_instance_valid(stock_preview) else Composer.PAGE.position+offset
	var piece=composer.add_fragment(data,at)
	composer.selected=piece
	save_game()

func return_cut()->void:
	var part=composer.selected
	if not is_instance_valid(part):return
	var data:Dictionary=part.data
	var source:String=str(data.get("source",""))
	if not source.is_empty():
		# The first release stored the cut number only at the end of its ID.
		var index:int=int(data.get("cut_index",str(data.id).rsplit("_",true,1)[-1].to_int()))
		var last_piece:=true
		for kept:Dictionary in draft().get("scrap_drawer",[]):
			if kept.data.get("source","")==source and int(kept.data.get("cut_index",-1))==index:last_piece=false
		for sibling in composer.fragments:
			if sibling!=part and sibling.data.get("source","")==source and int(sibling.data.get("cut_index",-1))==index:
				last_piece=false;break
		if last_piece:draft().get("cuts",{}).get(source,[]).erase(index)
	composer.remove_selected()
	var printed := ui.get_node_or_null("PrintedStock") as CutSheet
	if printed:_show_stock(printed.page)
	audio.play("PAPER_SLIDE")

func _unhandled_key_input(event:InputEvent)->void:
	if not event is InputEventKey or not event.pressed or event.echo or is_instance_valid(modal) or is_instance_valid(packing):return
	if composer.writer.has_focus() or composer.writer.has_ime_text() or event.is_command_or_control_pressed() or event.alt_pressed:return
	match event.keycode:
		KEY_DELETE:return_cut()
		KEY_D:
			if is_instance_valid(composer.selected):store_scrap(composer.selected)
		KEY_BRACKETLEFT:composer.lower_selected()
		KEY_X:
			if composer.split_selected():audio.play("PAPER_CUT")
		_:return
	get_viewport().set_input_as_handled()

func _edited_sheet()->void:
	if composer.typed_body!=draft().get("typed_body",""):
		draft().typed_body=composer.typed_body
		draft().typed_styles=composer.typed_styles
		draft().handwritten=composer.handwritten
	draft().erase("folding")
	defer_save()

func cycle_paper()->void:
	composer.custom_stock=-1
	composer.paper_style=(composer.paper_style+1)%4
	composer.queue_redraw();audio.play("PAPER_SLIDE");_edited_sheet()

func begin_packaging()->void:
	if busy or packing!=null:return
	if composer.writer.has_ime_text():return
	composer.sync_writing()
	# The commissioned envelope holds a single sheet. Keep the full draft
	# editable when the scrollable text would be clipped in the printed copy.
	if composer.handwritten and composer.writer.get_total_visible_line_count()*composer.writer.get_line_height()>Composer.PAGE.size.y-54:
		status.text=t("这封委托信只有一页，请把文字收短些。","This job fits one sheet. Shorten the text before folding.")
		composer.writer.grab_focus()
		return
	if tape_work.anchored:
		status.text=t("先用刻刀割断卷筒上的胶带。","Cut the tape free from the roll first.");return
	if not Source.CASES.has(active_letter()) and composer.typed_body.strip_edges().is_empty() and composer.placed().is_empty() and not composer.studio_texture:
		status.text=t("先在信纸上放一片素材。","Place a scrap on the sheet first.");return
	if Source.CASES.has(active_letter()):
		var commission:Dictionary=Source.CASES[active_letter()]
		var verdict:=Source.validate(composer.placed(),commission.required,commission.avoided)
		if not verdict.passed:
			request_index=Source.CASES.keys().find(active_letter())
			open_requests(true,not verdict.violations.is_empty())
			return
	if not save_game():return
	busy=true
	var capture:=SubViewport.new()
	capture.transparent_bg=true
	capture.size=Vector2i(1440,810);capture.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(capture)
	var copy=Composer.new()
	copy.read_only=true;copy.paper_style=composer.paper_style;copy.typed_body=composer.typed_body
	copy.typed_styles=composer.typed_styles
	copy.custom_stock=composer.custom_stock;copy.set_studio_texture(composer.studio_texture)
	copy.install_writer(composer.handwritten)
	capture.add_child(copy);copy.restore(composer.serialize())
	await RenderingServer.frame_post_draw
	if not is_instance_valid(capture):return
	var pixels=capture.get_texture().get_image()
	preview=ImageTexture.create_from_image(pixels.get_region(Rect2i(Composer.PAGE)))
	capture.queue_free();busy=false
	composer.hide();tape_work.hide()
	packing=Packing.new();packing.name="FoldAndSeal";packing.audio=audio;packing.preview=preview;packing.paper_style=composer.paper_style;packing.custom_stock=composer.custom_stock

	packing.envelope_stock=str(draft().get("envelope_stock","cream"))
	packing.finished.connect(on_sent)
	surface_tools();add_child(packing);move_child(ui,-1)
	packing.restore(draft().get("folding",{}))
	packing.checkpoint.connect(func():draft().folding=packing.snapshot();defer_save())
	queue_redraw()

func discard_packing()->void:
	remove_child(packing);packing.queue_free();packing=null

func cancel_packaging()->void:
	if not is_instance_valid(packing):return
	discard_packing()
	composer.show();tape_work.show();surface_tools();queue_redraw()

func on_sent(mark:String)->void:
	var completed:=draft().duplicate(true)
	completed.erase("folding")
	var key:=active_letter()
	completed.correspondent=key
	completed.day=day
	completed.stamp=mark
	completed.envelope_stock=packing.envelope_stock
	completed.wax_seal="sprig" if packing.working.impression_good else "partial"
	completed.wax_position=[packing.working.pool.x,packing.working.pool.y]
	completed.wax_contact=[packing.working.stamp_contact.x,packing.working.stamp_contact.y]
	completed.wax_depth=packing.working.impression_depth
	state.sent.append(completed)
	var old_draft:=draft()
	state.active_letter="own"
	state.draft=state.get("shelved",{}).get("own",{}) if key!="own" else {}
	if key!="own":state.shelved.erase("own")
	if not write_state():
		if key!="own":state.shelved["own"]=state.draft
		state.sent.pop_back();state.active_letter=key;state.draft=old_draft;cancel_packaging()
		status.text=t("封好的信仍在桌上，请再试一次。","Your letter is still on the desk. Please try again.");return
	keepsake_action.emit("Make","sealed_letter")
	discard_packing()
	load_page()
	queue_redraw()
	status.text=t("信封已经收好了。","Your sealed letter is filed.")

func close_modal()->void:
	_reset_drawer_drag()
	if is_instance_valid(modal):remove_child(modal);modal.queue_free()
	modal=null
	queue_redraw()
	if is_instance_valid(ui):
		ui.show()
		var printed=ui.get_node_or_null("PrintedStock")
		if printed and not stocks.is_empty():
			_show_stock(printed.page)
	if is_instance_valid(composer):composer.show()
	if is_instance_valid(tape_work):tape_work.show()

func step_back()->bool:
	if busy:return true
	if is_instance_valid(composer) and composer.writer.has_ime_text():return true
	if stock_cut>=0:
		_reset_stock()
		return true
	if pressed_scrap>=0:
		_reset_drawer_drag()
		return true
	if is_instance_valid(composer) and is_instance_valid(composer.selected) and composer.selected.cancel_drag():return true
	if not is_instance_valid(modal) and not is_instance_valid(packing) and tape_work.cancel():return true
	if is_instance_valid(modal):
		close_modal()
		return true
	if is_instance_valid(packing):
		draft().folding=packing.snapshot();defer_save();cancel_packaging();return true
	return false

func defer_save()->void:delay.start()

func save_game()->bool:
	if is_instance_valid(composer):
		if composer.writer.has_ime_text():return false
		composer.sync_writing()
		draft().pieces=composer.serialize();draft().paper_style=composer.paper_style;draft().custom_stock=composer.custom_stock
	var ok:=write_state()
	if not ok and is_instance_valid(status):status.text=t("纸张还没存好，请再试一次。","Could not save the page. Please try again.")
	return ok

func write_state()->bool:
	var file:=FileAccess.open(SAVE+".tmp",FileAccess.WRITE)
	if not file:return false
	file.store_string(JSON.stringify(state));file.flush()
	var err:=file.get_error();file.close()
	return err==OK and DirAccess.rename_absolute(SAVE+".tmp",SAVE)==OK

func _exit_tree()->void:
	if is_instance_valid(audio):audio.shutdown()


func active_letter()->String:
	return str(state.get("active_letter","own"))

func switch_letter(key:String)->void:
	if not save_game():return
	close_modal()
	select_draft(key)
	save_game()

func select_draft(key:String)->void:
	if key==active_letter():return
	if not state.has("shelved"):state.shelved={}
	state.shelved[active_letter()]=draft()
	state.draft=state.shelved.get(key,{})
	state.shelved.erase(key)
	state.active_letter=key
	load_page()
	queue_redraw()

func filed(who:String)->Dictionary:
	for envelope in state.sent:
		if str(envelope.get("correspondent","own"))==who:return envelope
	return {}

func _arrived(sent:Dictionary)->bool:
	return not sent.is_empty() and (day>int(sent.day) or (day==5 and bool(get_meta("round_complete",false))))

func _pending_reply()->int:
	# Use the existing posting order. Turning to another letter remains free.
	for sent:Dictionary in state.sent:
		var who:=str(sent.get("correspondent","own"))
		if Source.CASES.has(who) and _arrived(sent) and Source.CASES[who].reward not in state.get("rewards",[]):
			return Source.CASES.keys().find(who)
	return -1

func _read_incoming()->void:
	var pending:=_pending_reply()
	if pending>=0:request_index=pending
	open_requests()

func _reply_sheet(word:String)->Dictionary:
	var title:=t("回信里夹着的纸片","A scrap from a reply")
	var sender:=""
	for who:String in Source.CASES:
		if Source.CASES[who].reward==word:
			title=t("%s 的回信","A reply from %s")%Text.show(who)
			sender=who
			break
	var note:Array=Letters.REPLY_NOTES.get(word,["",""])
	var sheet:=Source.item("reply_"+word,title,t(note[0],note[1]))
	sheet.correspondent=sender
	var cut:=Source.region(word)
	cut.print_variant=CutSheet.CutStyle.variant(sheet)
	sheet.cuts=[cut]
	return sheet

func _show_enclosure(pick:Button,word:String)->void:
	var sheet:=_reply_sheet(word)
	var data:Dictionary=sheet.cuts[0].duplicate()
	data.merge({"id":sheet.id+"_0","fragment":true})
	# Let the paper itself be the target, immediately below the reply.
	pick.position=Vector2(51,309)
	pick.size=Vector2(171,99)
	var piece=Composer.Piece.new()
	piece.name="EnclosedWord"
	piece.setup(data,Vector2(6,8),Vector2(159,55))
	piece.rotation_degrees=-4
	piece.movable=false
	piece.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pick.add_child(piece)
	pick.accessibility_name=pick.text+" · "+Text.show(word)
	var hint:=label(pick,pick.text,Rect2(0,69,171,28),19,Color("37665d"))
	hint.name="KeepHint"
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	pick.text=""
	for style:String in ["normal","hover","pressed","hover_pressed","focus"]:
		pick.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	var lift:=func():
		var held:=pick.has_focus() or pick.is_hovered()
		piece.position.y=3 if held else 8
		hint.add_theme_color_override("font_color",Color("874327") if held else Color("37665d"))
	for event:Signal in [pick.mouse_entered,pick.mouse_exited,pick.focus_entered,pick.focus_exited]:
		event.connect(lift)

func open_requests(review:=false,boundary:=false)->void:
	close_modal()
	ui.hide()
	modal=Control.new()
	modal.name="Correspondence"
	modal.size=Vector2(1440,810)
	add_child(modal)
	var leaf:=Control.new()
	leaf.position=Vector2(400,133);leaf.size=Vector2(640,545)
	modal.add_child(leaf)
	modal.draw.connect(func():modal.draw_rect(Desk.SURFACE,Color("271a1356")))
	var choices:=Source.CASES.keys()
	choices.append("own")
	request_index=posmod(request_index,choices.size())
	var pile:=Control.new()
	pile.name="OfficeEnvelopes"
	pile.mouse_filter=Control.MOUSE_FILTER_IGNORE
	modal.add_child(pile)
	modal.move_child(pile,0)
	var depth:=0
	for i in choices.size():
		if i==request_index:continue
		var correspondent:=str(choices[i])
		var sender:=Text.show(correspondent) if Source.CASES.has(correspondent) else t("自己的信","My letter")
		var slot:=Rect2(182+(depth%2)*15,146+depth*108,315,178)
		var envelope:=button(pile,"",slot,turn_request.bind(i-request_index),true)
		envelope.name="OfficeEnvelope_"+correspondent
		envelope.pivot_offset=slot.size*.5
		envelope.rotation=deg_to_rad([-5.0,2.0,-2.0,3.0][depth])
		envelope.accessibility_name=sender
		var front:="cream_front" if depth%2==0 else "kraft_front"
		var motif:=correspondent if correspondent in ["Theo","June"] else ("Lemon" if correspondent=="Mara" else "Lighthouse")
		envelope.draw.connect(func():
			Desk.Art.place(envelope,front,Rect2(Vector2.ZERO,slot.size),5)
			Ink.postage(envelope,Vector2(255,45),motif,.52))
		var name_tag:=label(envelope,sender,Rect2(49,39,155,36),19)
		name_tag.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var resting_y:=envelope.position.y
		var lift_envelope:=func():
			envelope.position.y=resting_y-5 if envelope.is_hovered() or envelope.has_focus() else resting_y
		for event:Signal in [envelope.mouse_entered,envelope.mouse_exited,envelope.focus_entered,envelope.focus_exited]:
			event.connect(lift_envelope)
		depth+=1
	leaf.mouse_filter=Control.MOUSE_FILTER_STOP
	leaf.position+=Vector2(8,-5)
	var settling:=leaf.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	settling.tween_property(leaf,"position",Vector2(400,133),.17)
	var who:String=choices[request_index]
	leaf.draw.connect(func():
		var bounds:=Rect2(Vector2.ZERO,leaf.size)
		Ink.shadow(leaf,bounds,2.5)
		leaf.draw_set_transform(Vector2(-6,9),-.025)
		Composer.Paper.sheet(leaf,bounds,2,false)
		leaf.draw_set_transform(Vector2.ZERO)
		Composer.Paper.sheet(leaf,bounds,1)
		Ink.letterhead(leaf,who))
	var subject:String
	var message:String
	var caption:String
	var enclosure:=""
	var action:Callable
	var english:=int(Text.locale=="en")
	if Source.CASES.has(who):
		var commission:Dictionary=Source.CASES[who]
		subject=Text.show(who)+"  →  "+Text.show(commission.recipient)
		var sent:=filed(who)
		if review:
			message=(Letters.BOUNDARIES if boundary else Letters.MISSING)[who][english]
			caption=t("再看看信纸","Return to the letter");action=close_modal
		elif sent.is_empty():
			message=Letters.STORIES[who][english]
			caption=t("接下委托","Write for them");action=switch_letter.bind(who)
		elif _arrived(sent):
			subject=t("%s 的回信","A reply from %s")%Text.show(who)
			message=Letters.REPLIES[who] if english else commission.reply
			if str(commission.reward) not in state.get("rewards",[]):
				enclosure=str(commission.reward)
				caption=t("收下纸片","Keep the scrap")
				action=keep_reward.bind(enclosure)
			else:
				caption=t("翻到这张纸片","Find the scrap")
				action=_find_reply.bind(str(commission.reward))
		else:message=t("寄出了。回信还没到。","Posted. The reply hasn't arrived yet.")
	elif who=="own":
		subject=t("自己的信","My letter")
		caption=t("铺开信纸","Lay out the paper");action=switch_letter.bind("own")
	var title_size:=30
	while title_size>20 and FONT.get_string_size(subject,HORIZONTAL_ALIGNMENT_LEFT,-1,title_size).x>430:title_size-=1
	label(leaf,subject,Rect2(48,35,430,48),title_size,Color("514135"))
	var body:=label(leaf,"",Rect2(50,104,535,325),22)
	body.name="LetterBody"
	body.language=Text.locale
	body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if english else TextServer.AUTOWRAP_ARBITRARY
	body.text=Text.show(message)
	body.size=Vector2(535,325)
	if action.is_valid():
		var take:=button(leaf,caption,Rect2(195,460,270,54),action,true)
		if not enclosure.is_empty():_show_enclosure(take,enclosure)
		else:Desk.Art.label(take,"label")
		take.name="TakeLetter";take.grab_focus()
	button(leaf,"◀",Rect2(42,463,54,48),turn_request.bind(-1),true).accessibility_name=t("上一封","Previous letter")
	button(leaf,"▶",Rect2(104,463,54,48),turn_request.bind(1),true).accessibility_name=t("下一封","Next letter")
	audio.play("PAGE_TURN",.6)

func keep_reward(word:String)->void:
	var who:String=Source.CASES.keys()[request_index] if request_index in range(Source.CASES.size()) else ""
	if who.is_empty() or Source.CASES[who].reward!=word or not _arrived(filed(who)):return
	if not state.has("rewards"):state.rewards=[]
	if word in state.rewards:return
	state.rewards.append(word)
	if not write_state():
		state.rewards.erase(word)
		if is_instance_valid(modal):
			var hint:=modal.find_child("KeepHint",true,false) as Label
			if hint:hint.text=t("没存好，再试一次","Try again")
		return
	keepsake_action.emit("Exchange","reply_scrap")
	if is_instance_valid(composer):
		stocks.append(_reply_sheet(word))
		ui.get_node("ResidentLetters").text=t("看回信","Read reply") if _pending_reply()>=0 else t("代写委托","Help write")
	_find_reply(word)

func _find_reply(word:String)->void:
	for i:int in stocks.size():
		if stocks[i].id!="reply_"+word:continue
		stock_index=i
		close_modal()
		ui.get_node("PrintedStock").grab_focus()
		audio.play("PAGE_TURN")
		return

func turn_request(delta:int)->void:
	request_index=posmod(request_index+delta,Source.CASES.size()+1)
	open_requests()

func shutdown_audio_for_quit() -> void:
	if is_instance_valid(audio):
		await audio.shutdown_for_quit()
