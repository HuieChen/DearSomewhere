extends Control
## The same stretch of water is reachable from the cover, the town and the desk.
const Coast=preload("tide.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
const Audio=preload("res://extensions/collage_letter/scripts/audio_manager.gd")
const STOCK=preload("../desk_view.gd")
const TRANSLATIONS:=[
	"我总是在一个地方成为家之前，就先离开了。",
	"今天，我给自己留了一盏灯。",
	"最后一班渡船，特意多等了一分钟。",
	"我在学着，轻声说不。",
	"有些日子，有海就够了。",
	"爸爸把我的画藏在他的工作服里。",
	"我想念那个还不知情的自己。",
	"清晨六点，面包店的人都认识我。",
	"我的旧收音机，还是能找到一首歌。",
	"我们就那么坐着，什么也没去解决。",
	"花园有它自己的时节。我也可以慢慢来。",
	"我给明天留了一个座位。"]
var canvas:Control
var content:Control
var day:=1
var en:=false
var close_action:Callable
var audio:Node
var opened:=false
var page:=0
var reading:=-1
var clock:=0.0
var water:TextureRect
var afloat:Array[Button]=[]
var hulls:Array[Node2D]=[]
var positions:Array[Vector2]=[]
var unread_count:=0
var pending:=false

func open(locale:String,today:int,leave:Callable,outer_close:=false)->void:
	name="SeaLetterShore"
	# The cover/HUD attach this script after the overlay has entered the tree.
	# Explicitly register the same float updates used by the desk instance.
	set_process(true)
	en=locale=="en"
	day=today
	close_action=leave
	canvas=Control.new()
	canvas.size=Vector2(1440,810)
	canvas.scale=size/canvas.size
	add_child(canvas)
	water=Coast.water(canvas)
	audio=Audio.new()
	add_child(audio)
	audio.bank["cork_pop"]=AudioStreamWAV.load_from_buffer(FileAccess.get_file_as_bytes("res://modules/letter_office/atelier/art/cork_out.wav.bin"))
	audio.play("SEA_WAVE",.42)
	if not outer_close:
		UI.tool_close(canvas,Vector2(1353,16),request_close).name="ShoreClose"
	list_bottles()

func _exit_tree()->void:
	if is_instance_valid(audio):audio.shutdown()

func _process(delta:float)->void:
	clock+=delta
	for i in afloat.size():
		var b:=afloat[i]
		var phase:=roll_phase(i)
		b.position=positions[i]+Vector2(13*sin(clock*.87+i*3.9),9*sin(phase)+3*sin(.77*clock+i))
	for hull in hulls:hull.queue_redraw()

func clear_content()->void:
	afloat.clear()
	hulls.clear()
	positions.clear()
	if is_instance_valid(content):
		canvas.remove_child(content)
		content.queue_free()
	content=Control.new()
	content.size=canvas.size
	content.mouse_filter=MOUSE_FILTER_IGNORE
	canvas.add_child(content)

func list_bottles()->void:
	reading=-1
	clear_content()
	var log:=Coast.arrived(day)
	var ids:=Coast.list_mail(log,opened)
	unread_count=Coast.list_mail(log,false).size()
	var kept:=Coast.list_mail(log,true).size()
	var pages:=maxi(1,ceili(ids.size()/3.0))
	page=clampi(page,0,pages-1)
	var heading:=("Read bottles · %d" if en else "已读漂流瓶 · %d 封")%kept if opened else ("Sea mail · %d unread" if en else "海上来信 · %d 封未读")%unread_count
	Coast.paper(content,heading,Rect2(476,52,488,67),29)
	var switch_to:=("Unread (%d)" if en else "新到的瓶子  %d")%unread_count if opened else ("Read (%d)" if en else "已收下  %d")%kept
	UI.paper_action(content,switch_to,Rect2(53,54,236,61),toggle_list).name="ToggleSeaArchive"
	var hint:="Choose a bottle to open it." if en else "点一只随浪漂来的瓶子，展开里面的信。"
	if ids.is_empty():
		hint=("Nothing here yet." if en else "还没有读过的漂流瓶。") if opened else ("No new bottles on this tide." if en else "这一潮的瓶子都已收下。")
	Coast.paper(content,hint,Rect2(428,650,584,51),22)
	Coast.paper(content,Coast.OFFLINE_EN if en else Coast.OFFLINE,Rect2(519,715,402,43),17)
	var count:=mini(3,ids.size()-page*3)
	for i in count:
		var id:=ids[page*3+i]
		var x:=720+(i-(count-1)*.5)*390.0
		var y:float=447.0 if count==1 else [506.0,362.0,446.0][i]
		add_float(id,Vector2(x,y),i)
	if pages>1:
		Coast.paper(content,"%d / %d"%[page+1,pages],Rect2(653,143,134,48))
		UI.paper_action(content,"‹",Rect2(559,139,73,56),turn.bind(-1,pages)).name="SeaPrev"
		UI.paper_action(content,"›",Rect2(808,139,73,56),turn.bind(1,pages)).name="SeaNext"
	if not afloat.is_empty():afloat[0].grab_focus()
	else:content.get_node("ToggleSeaArchive").grab_focus()

func turn(delta:int,pages:int)->void:
	page=posmod(page+delta,pages)
	list_bottles()

func toggle_list()->void:
	opened=not opened
	page=0
	list_bottles()

func roll_phase(i:int)->float:
	return clock*(1.73+.11*i)+2.31*i

func add_hull(host:Node)->Node2D:
	var hull:=Node2D.new()
	hull.name="GlassAndSurf"
	hull.material=water.material
	host.add_child(hull)
	hulls.append(hull)
	return hull

func add_float(id:int,center:Vector2,i:int)->void:
	var b:=Button.new()
	b.name="Drift"+str(id)
	b.flat=true
	for state in ["normal","hover","pressed","hover_pressed","focus"]:b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.accessibility_name=("Open bottle %d" if en else "打开第 %d 只漂流瓶")%(id+1)
	var origin:=center-Vector2(157,102)
	UI.place(b,content,Rect2(origin,Vector2(314,204)))
	positions.append(origin)
	afloat.append(b)
	var hull:=add_hull(b)
	hull.show_behind_parent=true
	var direction:float=-1.0 if i==1 else 1.0
	var extent:float=.493 if center.y==447 else [.466,.322,.4][i]
	hull.draw.connect(func():
		var phase:=roll_phase(i)
		var pitch:=(-.17+.084*sin(phase-.75)+.035*sin(phase*.65+i))*direction
		Coast.afloat(hull,Vector2(157,102),b.position,extent,pitch,id,phase,direction))
	b.draw.connect(func():
		var pick:=b.is_hovered() or b.has_focus()
		var title:=("Read" if en else "已读") if opened else ("Open" if en else "拆开")
		if pick or opened:
			var band:=Rect2(103,166,108,35)
			b.draw_style_box(UI.Fittings.stock("paper",UI.STOCK_TINT,Vector2.ZERO),band)
			b.draw_string(UI.ACTION_FONT,Vector2(103,191),title,HORIZONTAL_ALIGNMENT_CENTER,108,20,Coast.INK))
	b.pressed.connect(show_letter.bind(id))

func show_letter(id:int)->void:
	if reading!=-1 or pending:return
	clear_content()
	reading=id
	var data:Dictionary=Coast.Letters.sea_letters[id]
	audio.play("CORK_OPEN")
	var back:=UI.paper_action(content,"Back to shore" if en else "回到海边",Rect2(598,706,244,58),request_close,true)
	back.name="ReturnToTide"
	back.grab_focus()
	var empty:=add_hull(content)
	empty.name="UncorkedBottle"
	empty.draw.connect(func():
		var phase:=roll_phase(0)
		var at:=Vector2(238+12*sin(clock*.84),473+9*sin(phase))
		Coast.afloat(empty,at,Vector2.ZERO,.406,-.23+.085*sin(phase-.75),id,phase,1.0,false,1,true))
	var page_node:=Control.new()
	page_node.name="SeaLetter"
	UI.place(page_node,content,Rect2(406,65,628,607))
	page_node.mouse_filter=MOUSE_FILTER_IGNORE
	page_node.draw.connect(func():
		var area:=Rect2(Vector2.ZERO,page_node.size)
		page_node.draw_texture_rect_region(STOCK.STOCK,Rect2(Vector2(-6,8),area.size),STOCK.STOCK_REGION,Color("18464f63"))
		STOCK.sheet(page_node,area)
		page_node.draw_line(Vector2(65,93),Vector2(563,93),Color("aa916a66"),1.8))
	var header:=Coast.caption_line(page_node,("Sea mail   /   %02d" if en else "海上来信   /   %02d")%(id+1),Rect2(63,35,498,49),25,Coast.INK)
	header.add_theme_font_override("font",UI.ACTION_FONT)
	header.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var bits:Array=data.fragment_list
	var top:=128.0+(6-bits.size())*30.0
	for i in bits.size():
		var part:Dictionary=bits[i]
		var phrase:=str(part.word)
		var w:=UI.ACTION_FONT.get_string_size(phrase,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x+52
		var x:=314-w*.5+float(part.position[0]-73)*1.32
		var line:=Coast.paper(page_node,phrase,Rect2(x,top+float(part.position[1])*1.28,w,50),26)
		line.pivot_offset=line.size*.5
		line.rotation_degrees=float(part.rotation)
		var tint:Color=[Color("c2d6c4"),Color("f4cf99"),Color("a9cfd4"),Color("e3b6a5")][int(part.style)%4]
		line.add_theme_stylebox_override("normal",UI.Fittings.stock("paper",tint,Vector2(6,2)))
	if not en:
		var zh:=Coast.caption_line(page_node,TRANSLATIONS[id],Rect2(40,502,548,74),23,Color("553d2b"))
		zh.add_theme_font_override("font",preload("res://assets/fonts/handwriting/LXGWWenKaiTC-Regular.ttf"))
		zh.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		zh.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	if opened:return
	pending=true
	await RenderingServer.frame_post_draw
	if not is_inside_tree():return
	pending=false
	if reading!=id or not is_instance_valid(page_node) or not page_node.is_visible_in_tree():return
	if Coast.mark(id,day):
		unread_count=Coast.list_mail(Coast.arrived(day),false).size()
		Coast.refresh_badges(get_tree())
	else:
		Coast.paper(content,"Could not save. This bottle will stay unread." if en else "未能保存，瓶子仍在未读里。",Rect2(425,10,590,45),19)

func request_close()->void:
	if reading>=0:
		list_bottles()
	else:
		close_action.call()
