extends Control
## The same stretch of water is reachable from the cover, the town and the desk.
const Coast=preload("tide.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
const Audio=preload("res://extensions/collage_letter/scripts/audio_manager.gd")
const Letter=preload("sea_collage.gd")
const Bottle=preload("bottle.gd")
signal scrap_taken(key:String,word:String)

class ShoreSounds extends Audio:
	func _ready()->void:
		for i in 3:
			var voice:=AudioStreamPlayer.new()
			add_child(voice)
			pool.append(voice)
		bank["ocean"]=load(ROOT+"ocean-waves.ogg")
		bank["rustle"]=load(ROOT+"rustle.mp3")
		bank["paper"]=load(ROOT+"paper.mp3")
		bank["cork_close"]=Coast.cork("in")

var keepable:Callable
var log:Dictionary
var opener:Bottle
var card:Letter
var wash:ColorRect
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
var hulls:Array[Coast.FloatGlass]=[]
var positions:Array[Vector2]=[]
var unread_count:=0

func open(locale:String,today:int,leave:Callable,outer_close:=false,desk_audio:Node=null)->void:
	name="SeaLetterShore"
	log=Coast.arrived(today)
	en=locale=="en"
	day=today
	close_action=leave
	canvas=Control.new()
	canvas.size=Vector2(1440,810)
	canvas.scale=size/canvas.size
	add_child(canvas)
	water=Coast.water(canvas)
	audio=desk_audio
	if not audio:
		audio=ShoreSounds.new()
		add_child(audio)
	audio.play("SEA_WAVE",.42)
	if not outer_close:
		UI.tool_close(canvas,Vector2(1353,16),request_close).name="ShoreClose"
	list_bottles()

func _process(delta:float)->void:
	clock+=delta
	for i in afloat.size():
		var b:=afloat[i]
		var phase:=roll_phase(i)
		b.position=positions[i]+Vector2(13*sin(clock*.87+i*3.9),9*sin(phase)+3*sin(.77*clock+i))
		var pitch:=(-.17+.084*sin(phase-.75)+.035*sin(phase*.65+i))*hulls[i].direction
		var extent:float=.493 if afloat.size()==1 else [.466,.322,.4][i]
		hulls[i].pose(Vector2(157,102),b.position,extent,pitch,phase)
	if reading>=0 and not hulls.is_empty():
		var phase:=roll_phase(0)
		var at:=Vector2(147+10*sin(clock*.84),493+9*sin(phase))
		hulls[0].pose(at,Vector2.ZERO,.33,-.23+.085*sin(phase-.75),phase)

func clear_content()->void:
	set_process(false)
	opener=null
	card=null
	wash=null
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
	# A full-screen bottle handles dragging. Keep the title's close tab above it.
	if canvas.has_node("ShoreClose"):canvas.move_child(canvas.get_node("ShoreClose"),-1)

func list_bottles()->void:
	reading=-1
	clear_content()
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
	if not afloat.is_empty():
		_process(0)
		set_process(true)
		afloat[0].grab_focus()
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
	var hull:=Coast.afloat(b,water,id,-1.0 if i==1 else 1.0)
	hull.show_behind_parent=true
	hulls.append(hull)
	b.draw.connect(func():
		var pick:=b.is_hovered() or b.has_focus()
		var title:=("Read" if en else "已读") if opened else ("Open" if en else "拆开")
		if pick or opened:
			var band:=Rect2(103,166,108,35)
			b.draw_style_box(UI.Fittings.stock("paper",UI.STOCK_TINT,Vector2.ZERO),band)
			b.draw_string(UI.ACTION_FONT,Vector2(103,191),title,HORIZONTAL_ALIGNMENT_CENTER,108,20,Coast.INK))
	b.pressed.connect(show_letter.bind(id,i))

func show_letter(id:int,slot:int)->void:
	if reading!=-1 or slot>=afloat.size():return
	var from:=afloat[slot].position+hulls[slot].position+hulls[slot].glass.position*hulls[slot].scale
	var angle:=hulls[slot].glass.rotation
	if hulls[slot].direction<0:angle-=PI
	var extent:=hulls[slot].scale
	clear_content()
	reading=id
	wash=ColorRect.new()
	wash.size=canvas.size
	wash.mouse_filter=MOUSE_FILTER_IGNORE
	wash.color=Color("174c5900")
	content.add_child(wash)
	opener=Bottle.new()
	opener.name="IncomingBottle"
	opener.office=self
	opener.opening=true
	opener.incoming=true
	opener.kind=id%4
	opener.pivot_offset=Vector2(693,338)
	opener.position=from-opener.pivot_offset
	opener.scale=extent
	opener.rotation=angle
	content.add_child(opener)
	opener.tray.hide()
	var lift:=opener.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	opener.tween=lift
	lift.tween_property(wash,"color:a",.29,.32)
	lift.tween_property(opener,"position",Vector2.ZERO,.36)
	lift.tween_property(opener,"scale",Vector2.ONE,.36)
	lift.tween_property(opener,"rotation",0.0,.36)
	lift.chain().tween_callback(func():
		opener.tray.show()
		opener.tray.get_node("BottleNext").grab_focus())

func opening_controls(b:Bottle,tray:Control)->void:
	if b.phase==2:
		# Decode only this letter, while the player is drawing out the roll.
		card=Letter.new()
		content.add_child(card)
		card.prepare(reading,en)
	var hints:=["","把纸卷向下展开","从瓶口向右抽出纸卷","捏住木塞，轻轻向右拔"]
	var actions:=["","展开来信","抽出纸卷","拔开木塞"]
	if en:
		hints=["","Unroll the letter downwards.","Slide the scroll out to the right.","Pull the cork gently to the right."]
		actions=["","Unroll","Draw out","Uncork"]
	Coast.paper(tray,hints[b.phase],Rect2(464,83,512,62),24)
	var next:=UI.paper_action(tray,actions[b.phase],Rect2(592,654,256,62),b.advance,true)
	next.name="BottleNext"
	if b.phase!=3:next.grab_focus()

func reveal_paper(fraction:float)->void:
	card.expose(fraction)
	wash.color.a=.29*(1-fraction)

func finish_reading()->void:
	if not is_instance_valid(opener):return
	opener.hide()
	opener.queue_free()
	opener=null
	reveal_paper(1.0)
	wash.queue_free()
	var back:=UI.paper_action(content,"Back to shore" if en else "回到海边",Rect2(598,706,244,58),request_close,true)
	back.name="ReturnToTide"
	back.grab_focus()
	var empty:=Coast.afloat(content,water,reading,1.0,false,1,true)
	empty.name="UncorkedBottle"
	empty.modulate.a=0
	empty.create_tween().tween_property(empty,"modulate:a",1.0,.32)
	hulls.append(empty)
	_process(0)
	set_process(true)
	var shown:=card
	await RenderingServer.frame_post_draw
	if not is_inside_tree() or not is_instance_valid(shown) or shown!=card or not shown.is_visible_in_tree():return
	if not opened:
		if not Coast.mark(reading,log):
			Coast.paper(content,"Could not save. This bottle will stay unread." if en else "未能保存，瓶子仍在未读里。",Rect2(425,7,590,45),19)
			return
		unread_count=Coast.list_mail(log,false).size()
		Coast.refresh_badges(get_tree(),"",log)
	if keepable.is_valid():
		card.enable_scraps(scrap_taken.emit,keepable.call(card.data.letter_id))

func request_close()->void:
	if reading>=0:
		list_bottles()
	else:
		close_action.call()
