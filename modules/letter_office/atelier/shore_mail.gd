extends Control
## The same stretch of water is reachable from the cover, the town and the desk.
const Coast=preload("tide.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
const Audio=preload("res://extensions/collage_letter/scripts/audio_manager.gd")
const Letter=preload("sea_collage.gd")
const Bottle=preload("bottle.gd")
signal scrap_taken(key:String,word:String)
signal letter_read
signal compose_requested(source:String)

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
var last_new_page:=0
var last_kept_page:=0
var last_slot:=0
var shelves:Array[Button]=[]
var turning:=false
var reading:=-1
var clock:=0.0
var water:TextureRect
var afloat:Array[Button]=[]
var hulls:Array[Coast.FloatGlass]=[]
var positions:Array[Vector2]=[]
var unread_count:=0
var writing_own:=false
var replies:Array[int]=[]

# Looking back at another page changes the bookmark, not what was sent.
# Only copy the two headers. Paper order, artwork and addressee still matter.
static func same_bottle_sheet(a:Dictionary,b:Dictionary)->bool:
	if a.get("current")==b.get("current"):return a==b
	var left:=a.duplicate()
	var right:=b.duplicate()
	left.erase("current")
	right.erase("current")
	return left==right

# Use the same archived sheet check on the shore and at the writing desk.
# Never put letter bodies or recipient names into the tide log.
static func bottled(book:Dictionary,sheet:Dictionary)->bool:
	for entry in book.get("archive",[]):
		if entry.get("kind","")=="bottle" and same_bottle_sheet(entry.get("work",{}),sheet):return true
	return false

static func _started(book:Dictionary,key:String)->bool:
	var sheet:Dictionary=book.get("draft",{}) if book.get("active_letter","own")==key else book.get("shelved",{}).get(key,{})
	for leaf in sheet.get("pages",[]):
		if not leaf.get("text","").strip_edges().is_empty() or not leaf.get("layers",[]).is_empty():
			return not bottled(book,sheet)
	return false

func _find_drafts(book:Dictionary)->void:
	writing_own=_started(book,"sea_personal")
	replies.clear()
	for index in Coast.list_mail(log,true):
		var key:String=Coast.Letters.sea_letters[index].letter_id
		if _started(book,key):
			if book.get("active_letter","own")==key:replies.push_front(index)
			else:replies.append(index)

func open(locale:String,today:int,leave:Callable,outer_close:=false,desk_audio:Node=null,book:Dictionary={})->void:
	name="SeaLetterShore"
	log=Coast.arrived(today)
	if compose_requested.has_connections():
		_find_drafts(preload("../postal_desk.gd").read_saved_desk() if book.is_empty() else book)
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
	shelves.clear()
	turning=false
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
	var ids:=Coast.list_mail(log,opened,day)
	unread_count=Coast.list_mail(log,false,day).size()
	var kept:=Coast.list_mail(log,true).size()
	var pages:=maxi(1,ceili(ids.size()/3.0))
	page=clampi(page,0,pages-1)
	var heading:=("Letters kept · %d" if en else "已收下的信 · %d 封")%kept if opened else ("Sea mail · %d unread" if en else "海上来信 · %d 封未读")%unread_count
	Coast.paper(content,heading,Rect2(453,48,534,74),32)
	var switch_to:=("New bottles (%d)" if en else "新到的瓶子  %d")%unread_count if opened else ("Letters kept (%d)" if en else "已收下  %d")%kept
	UI.paper_action(content,switch_to,Rect2(49,52,262,66),toggle_list).name="ToggleSeaArchive"
	if compose_requested.has_connections():
		var title:="Write a message" if en else "写一封瓶信"
		if writing_own:title="Continue letter" if en else "继续写瓶信"
		UI.paper_action(content,title,Rect2(1090,52,234,66),compose_requested.emit.bind("")).name="WriteSeaBottle"
		if not opened and not replies.is_empty():
			var id:=replies[0]
			var resume:=("Resume reply #%d" if en else "续写给 %d 号的回信")%(id+1)
			UI.paper_action(content,resume,Rect2(49,132,262,57),compose_requested.emit.bind(Coast.Letters.sea_letters[id].letter_id)).name="ResumeSeaReply"
	var hint:="Choose a bottle to open it." if en else "点一只随浪漂来的瓶子，展开里面的信。"
	if opened:
		hint="Choose a letter to read it again." if en else "点一封信，重读海浪带来的话。"
		if compose_requested.has_connections():hint="Open a letter to read it again or write back." if en else "点开旧信，可以重读，也可以回信。"
	if ids.is_empty():
		hint=("Nothing here yet." if en else "还没有读过的漂流瓶。") if opened else ("No new bottles on this tide." if en else "这一潮的瓶子都已收下。")
	var tabs:=opened and not replies.is_empty()
	Coast.paper(content,hint,Rect2(406,674 if tabs else 646,628,47 if tabs else 56),24)
	Coast.paper(content,Coast.OFFLINE_EN if en else Coast.OFFLINE,Rect2(487,733 if tabs else 715,466,46),19)
	var count:=mini(3,ids.size()-page*3)
	for i in count:
		var id:=ids[page*3+i]
		if opened:
			add_kept(id,i,count)
			continue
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
	var choices:=shelves if opened else afloat
	if not choices.is_empty():
		choices[mini(last_slot,choices.size()-1)].grab_focus()
	else:content.get_node("ToggleSeaArchive").grab_focus()

func turn(delta:int,pages:int)->void:
	page=posmod(page+delta,pages)
	last_slot=0
	list_bottles()

func toggle_list()->void:
	if opened:last_kept_page=page
	else:last_new_page=page
	opened=not opened
	page=last_kept_page if opened else last_new_page
	last_slot=0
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
	UI.place(b,content,Rect2(origin,Vector2(314,216)))
	positions.append(origin)
	afloat.append(b)
	var hull:=Coast.afloat(b,water,id,-1.0 if i==1 else 1.0)
	hull.show_behind_parent=true
	hulls.append(hull)
	b.draw.connect(func():
		var pick:=b.is_hovered() or b.has_focus(true)
		var title:="Open" if en else "拆开"
		if pick:
			var band:=Rect2(96,175,122,40)
			b.draw_style_box(UI.Fittings.stock("paper",UI.STOCK_TINT,Vector2.ZERO),band)
			b.draw_string(UI.ACTION_FONT,Vector2(96,203),title,HORIZONTAL_ALIGNMENT_CENTER,122,22,Coast.INK))
	b.pressed.connect(show_letter.bind(id,i))

func show_letter(id:int,slot:int)->void:
	if reading!=-1 or slot>=afloat.size():return
	last_slot=slot
	Letter.prime(id)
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
	if b.phase==2 and not is_instance_valid(card):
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

# Archive pages are the actual opened letters. No replay of the extraction
# and no second glass or receipt write is needed to read a kept sheet.
func add_kept(id:int,slot:int,total:int)->void:
	var item:=Button.new()
	item.name="KeptLetter"+str(id)
	item.flat=true
	item.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	item.accessibility_name=("Read letter %d again" if en else "重读第 %d 封信")%(id+1)
	for state in ["normal","hover","pressed","hover_pressed","focus"]:
		item.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var w:=minf(536,1320.0/total-24)
	var center:=Vector2(720+(slot-(total-1)*.5)*(w+29),407)
	item.size=Letter.PAPER*w/Letter.PAPER.x
	item.pivot_offset=item.size*.5
	item.position=center-item.pivot_offset
	var angle:=deg_to_rad((slot-(total-1)*.5)*2.8)
	content.add_child(item)
	var sample:=Letter.new()
	item.add_child(sample)
	sample.prepare(id,en,false)
	sample.name="Preview"
	sample.scale=Vector2.ONE*w/Letter.PAPER.x
	sample.pivot_offset=Letter.PAPER*.5
	sample.position=item.pivot_offset-sample.pivot_offset
	sample.rotation=angle
	var lift:=func():
		var active:=item.is_hovered() or item.has_focus(true)
		var motion:Tween=item.get_meta("lift",null) if item.has_meta("lift") else null
		if motion and motion.is_valid():motion.kill()
		motion=item.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		item.set_meta("lift",motion)
		motion.tween_property(sample,"position:y",item.pivot_offset.y-sample.pivot_offset.y-(13 if active else 0),.13)
		motion.tween_property(sample,"rotation",0.0 if active else angle,.13)
	for event:Signal in [item.mouse_entered,item.mouse_exited,item.focus_entered,item.focus_exited]:
		event.connect(lift)
	if id in replies:
		var title:="Resume reply" if en else "续写回信"
		var tab:=UI.paper_action(content,title,Rect2(center.x-107,center.y+item.size.y*.5+8,214,52),compose_requested.emit.bind(Coast.Letters.sea_letters[id].letter_id))
		tab.name="ResumeKept"+str(id)
		tab.accessibility_name=("%s · %d"%[title,id+1])
	shelves.append(item)
	item.pressed.connect(read_kept.bind(page*3+slot,0))

func read_kept(index:int,step:int)->void:
	if turning or not opened:return
	var ids:=Coast.list_mail(log,true)
	if index<0 or index>=ids.size():return
	var place:=Vector2(720+step*150,367)
	var zoom:=.94
	if step==0:
		var source:=shelves[index%3]
		place=source.position+source.pivot_offset
		zoom=source.size.x/Letter.PAPER.x
	clear_content()
	turning=true
	page=floori(index/3.0)
	last_slot=index%3
	reading=ids[index]
	card=Letter.new()
	content.add_child(card)
	card.prepare(reading,en,false)
	card.pivot_offset=Letter.PAPER*.5
	card.position=place-card.pivot_offset
	card.scale=Vector2.ONE*zoom
	card.rotation=step*.025
	audio.play("PAGE_TURN",.66)
	var motion:=card.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	motion.tween_property(card,"position",Letter.READ_CENTER-card.pivot_offset,.24)
	motion.tween_property(card,"scale",Vector2.ONE*Letter.READ_SCALE,.24)
	motion.tween_property(card,"rotation",0.0,.24)
	motion.chain().tween_callback(show_kept_tools.bind(index,ids.size(),step))

func show_kept_tools(index:int,count:int,step:int)->void:
	turning=false
	var back:=return_tab()
	var focus:=back
	if index>0:
		var previous:=UI.paper_action(content,"Previous" if en else "上一封",Rect2(366,706,190,58),read_kept.bind(index-1,-1))
		previous.name="KeptPrevious"
		if step<0:focus=previous
	if index+1<count:
		var following:=UI.paper_action(content,"Next" if en else "下一封",Rect2(884,706,190,58),read_kept.bind(index+1,1))
		following.name="KeptNext"
		if step>0:focus=following
	focus.grab_focus()
	offer_scraps()

func return_tab()->Button:
	var text:=("All letters" if en else "回到信册") if opened else ("Back to shore" if en else "回到海边")
	var back:=UI.paper_action(content,text,Rect2(598,706,244,58),request_close,true)
	back.name="ReturnToTide"
	return back

func offer_scraps()->void:
	if compose_requested.has_connections():
		var caption:="Write back" if en else "回信"
		if reading in replies:caption="Resume reply" if en else "续写回信"
		var reply:=UI.paper_action(content,caption,Rect2(1125,706,232,58),compose_requested.emit.bind(card.data.letter_id))
		reply.name="ReplySeaBottle"
	if keepable.is_valid():
		card.enable_scraps(scrap_taken.emit,keepable.call(card.data.letter_id))

func finish_reading()->void:
	if not is_instance_valid(opener):return
	opener.hide()
	opener.queue_free()
	opener=null
	reveal_paper(1.0)
	wash.queue_free()
	return_tab().grab_focus()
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
	if not Coast.mark(reading,log):
		Coast.paper(content,"Could not save. This bottle will stay unread." if en else "未能保存，瓶子仍在未读里。",Rect2(425,7,590,45),19)
		return
	unread_count=Coast.list_mail(log,false,day).size()
	Coast.refresh_badges(get_tree(),"",log)
	# Reading an album page may offer a reply, but only a saved uncorking is new.
	letter_read.emit()
	offer_scraps()

func request_close()->void:
	if reading>=0:
		list_bottles()
	else:
		close_action.call()
