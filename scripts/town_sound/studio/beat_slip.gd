extends Control
## The paper is a four-second draft. Both the reels and the final strips
## use the same field recordings, trims, envelopes and sample clock.
const Paper=preload("res://scripts/ui/paper_ui.gd")
const Fibre=preload("res://scripts/ui/paper_fibre.gd")
const Art=preload("res://scripts/town_sound/record_shop/PackagingArtwork.gd")
const Arrangement=preload("res://scripts/town_sound/studio/Arrangement.gd")
const STEP:=.5
const COUNT:=8
const CUT:=.41
const INK:=Color("503d4d")
const CREAM:=Color("fff2d8")
const DYES:=[Color("256960"),Color("9c4639")]
const STOCK:=[Color("bcd7c7"),Color("f1b7a2")]
var studio
var samples:Array[Dictionary]=[]
var beats:=[0,0,0,0,0,0,0,0]
var cells:Array[Button]=[]
var previous:Array[Dictionary]=[]
var reels:Array[Button]=[]
var selectors:Array[OptionButton]=[]
var track:OptionButton
var undo:Button
var listen:Button
var place:Button
var note:Label
var cursor:Control
var origin:=0.0
var selected:=1
var playing:=-1 # Zero plays the whole paper. 1 and 2 play individual reels.
var _scratch:=Arrangement.new()
var _cuts:Dictionary={}
var _turns:=[0.0,0.0]

func mount(host)->void:
	studio=host
	name="BeatSlip"
	size=Vector2(1600,900)
	origin=host.timeline.playhead
	_scratch.recording_directory=host.model.recording_directory
	var counter:=TextureRect.new()
	counter.texture=Art.Bitmap.texture(Art.COUNTER)
	counter.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	counter.mouse_filter=MOUSE_FILTER_IGNORE
	Paper.place(counter,self,Rect2(Vector2.ZERO,size))
	var deck:=Control.new()
	deck.mouse_filter=MOUSE_FILTER_IGNORE
	Paper.place(deck,self,Rect2(148,212,1304,584))
	deck.draw.connect(_draw_deck.bind(deck))
	Paper.paper_heading(deck,studio.t("用录音排节奏","Make a rhythm from recordings"),Rect2(47,17,700,53),32)
	var timing:String=studio.t("从 %.2f 秒开始    ·    共 4 秒","Start at %.2f s    ·    4 seconds")%origin
	_line(deck,timing,Rect2(743,22,425,44),22,INK).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var back:=Paper.paper_close(deck,Rect2(1201,19,52,47),studio.close_drawer)
	back.name="LeaveBeats"
	back.tooltip_text=studio.t("取消，保留原来的纸带","Cancel without changing the tape")
	# The selected recording comes from the workbench. A second reel can be
	# changed independently without touching its neighbour or the parent menu.
	var a:int=host.samples.selected
	var b:=1 if host.sample_items[a].id=="shop_fire" else 2
	for i in 2:
		var x:=48+i*610
		var reel:=_handle(deck,"HearReel%d"%i,Rect2(x,92,596,161),-i-1)
		reel.draw.connect(_draw_reel.bind(reel,i))
		reels.append(reel)
		var menu:=_menu(deck,"ReelSource%d"%i,Rect2(x+179,104,380,49))
		for sample in host.sample_items:
			menu.add_item(Art.fitted(menu,str(sample.name).left(96),21,303))
			menu.set_item_tooltip(menu.item_count-1,sample.name)
		menu.select(a if i==0 else b)
		menu.item_selected.connect(_change.bind(i))
		selectors.append(menu)
		samples.append(host.sample_items[menu.selected])
		_prepare(samples[i])
	var strip:=Paper.paper_leaf(deck,Rect2(32,279,1240,139),Color("fff5e3"))
	var grain:=TextureRect.new()
	grain.texture=Fibre.MASK
	grain.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	grain.mouse_filter=MOUSE_FILTER_IGNORE
	Paper.place(grain,strip,Rect2(14,5,1212,129))
	for i in COUNT:
		var cell:=_handle(strip,"Beat%d"%i,Rect2(17+150*i+6*int(i>=4),6,149,127),i)
		cell.draw.connect(_draw_beat.bind(cell,i))
		cells.append(cell)
	cursor=Control.new()
	cursor.name="TapeHead"
	cursor.mouse_filter=MOUSE_FILTER_IGNORE
	Paper.place(cursor,strip,Rect2(17,-6,1,148))
	cursor.draw.connect(_draw_head)
	cursor.hide()
	note=_line(deck,"",Rect2(40,427,1224,47),22,INK)
	note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	undo=Paper.paper_action(deck,studio.t("撤回","Undo"),Rect2(48,488,163,59),_undo)
	undo.name="UndoBeat"
	listen=Paper.paper_action(deck,"",Rect2(233,488,271,59),_listen)
	listen.name="HearBeats"
	track=_menu(deck,"BeatTrack",Rect2(646,488,238,59))
	for i in 4:
		var label:String=studio.t("第 %d 轨","Track %d")%(i+1)
		if studio.model.muted[i] or studio.model.gains[i]==0:
			label+=studio.t(" · 静音"," · Muted")
		track.add_item(label)
	track.select(studio.track.selected)
	track.item_selected.connect(func(_i:int):_sync())
	place=Paper.paper_action(deck,"",Rect2(903,488,352,59),_commit,true)
	place.name="AddBeats"
	studio.player.finished.connect(_ended)
	get_window().focus_exited.connect(_lost_focus)
	set_process(false)
	_sync()
	reels[0].grab_focus()

func _line(parent:Control,text:String,rect:Rect2,pt:int,color:Color)->Label:
	var line:=Paper.label(parent,"",rect,pt,color)
	line.autowrap_mode=TextServer.AUTOWRAP_OFF
	line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	line.clip_text=true
	line.text=text
	return line

func _menu(parent:Control,id:String,rect:Rect2)->OptionButton:
	var menu:=OptionButton.new()
	menu.name=id
	menu.fit_to_longest_item=false
	Paper.apply_button_style(menu)
	menu.add_theme_font_size_override("font_size",21)
	Paper.place(menu,parent,rect)
	return menu

# Negative slots are source reels. Positive and zero slots are on the strip.
# Native dragging keeps the same grip under scaling and cancels off the paper.
func _handle(parent:Control,id:String,rect:Rect2,slot:int)->Button:
	var button:=Button.new()
	button.name=id
	button.flat=true
	button.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	button.set_meta("owns_interaction_feedback",true)
	for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	Paper.place(button,parent,rect)
	button.pressed.connect(_tap.bind(slot))
	button.set_drag_forwarding(_take.bind(button,slot),_accepts.bind(slot),_drop.bind(slot))
	if slot>=0:
		button.gui_input.connect(func(event:InputEvent):
			if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
				button.accept_event()
				_set_beat(slot,0))
	return button

func _take(_at:Vector2,button:Button,slot:int)->Variant:
	var value:int=-slot if slot<0 else beats[slot]
	if value==0 or not _available(value):return null
	var grip:=Control.new()
	var slip:=Control.new()
	slip.mouse_filter=MOUSE_FILTER_IGNORE
	Paper.place(slip,grip,Rect2(-65,-38,130,76))
	slip.rotation=-.045
	slip.draw.connect(_fragment.bind(slip,Rect2(0,0,130,76),value))
	button.set_drag_preview(grip)
	return {"tape":get_instance_id(),"from":slot}

func _accepts(_at:Vector2,data:Variant,slot:int)->bool:
	return slot>=0 and data is Dictionary and data.get("tape")==get_instance_id() and slot!=data.from

func _drop(_at:Vector2,data:Variant,slot:int)->void:
	var source:int=data.from
	if source<0:
		selected=-source
		_set_beat(slot,selected)
	elif beats[slot]!=beats[source]:
		_remember()
		var held:int=beats[source]
		beats[source]=beats[slot]
		beats[slot]=held
		_hear(held)

func _draw_deck(deck:Control)->void:
	# Low, two-tone housing in the colours of the shop's jacket printer.
	var r:=Rect2(Vector2.ZERO,deck.size)
	Art.shadow(deck,r,17)
	for layer in [[16,Color("69546b")],[11,Color("8e7d91")],[0,Color("f0cfb3")],[-3,Color("ffe5c3")]]:
		deck.draw_style_box(Paper.style(layer[1],Color.TRANSPARENT,27),Rect2(0,layer[0],r.size.x,r.size.y))
	deck.draw_style_box(Paper.style(Color("66536a"),Color.TRANSPARENT,19),Rect2(30,80,1244,196))
	deck.draw_style_box(Paper.style(Color("88738a"),Color.TRANSPARENT,18),Rect2(31,86,1242,190))
	deck.draw_line(Vector2(652,97),Vector2(652,257),Color("59465f"),2)
	Art.shadow(deck,Rect2(42,280,1220,136),6)

func _draw_reel(button:Button,i:int)->void:
	var tone:=i+1
	var ink:Color=DYES[i]
	var active:=tone==selected
	var c:=Vector2(84,80)
	var hot:=button.is_hovered() or button.has_focus(true)
	# A short tape leader joins the take-up hub and its playable waveform.
	button.draw_line(c+Vector2(0,59),Vector2(203,124),Color("403040"),5,true)
	button.draw_circle(c+Vector2(3,7),70,Color("41304499"),true,-1,true)
	button.draw_circle(c,70,CREAM if active or hot else Color("c9aeb4"),true,-1,true)
	button.draw_circle(c,64,Color("493748"),true,-1,true)
	for radius in [54,57,60]:
		button.draw_arc(c,radius,0,TAU,80,Color("816677"),1.3,true)
	button.draw_circle(c,52,STOCK[i],true,-1,true)
	var angle:float=_turns[i]+i*.65
	for spoke in 3:
		var a:=angle+TAU*spoke/3.
		button.draw_arc(c,34,a,a+1.13,22,ink,16,true)
		button.draw_arc(c,34,a,a+1.13,22,Color("503949"),10,true)
	button.draw_circle(c,19,ink,true,-1,true)
	button.draw_circle(c,7,CREAM,true,-1,true)
	button.draw_arc(c,67,PI,PI*1.5,28,Color("fff4e2"),3,true)
	if active:
		button.draw_arc(c,74,0,TAU,86,CREAM,3,true)
	var r:=Rect2(179,75,380,72)
	_cut_paper(button,r,CREAM if hot else STOCK[i])
	_mark(button,Vector2(204,111),tone)
	_wave(button,Rect2(233,88,305,45),tone)
	if playing==tone and studio.player.playing:
		var wav:AudioStreamWAV=_cuts[samples[i].id].wav
		var x:=233+305*clampf(studio.player.get_playback_position()/wav.get_length(),0,1)
		button.draw_line(Vector2(x,83),Vector2(x,139),INK,3)
	if playing==tone:
		button.draw_rect(Rect2(199,106,10,10),CREAM)
	else:
		button.draw_colored_polygon(PackedVector2Array([Vector2(201,105),Vector2(201,117),Vector2(210,111)]),CREAM)

func _cut_paper(canvas:Control,r:Rect2,color:Color)->void:
	var shape:=PackedVector2Array([r.position+Vector2(7,0),Vector2(r.end.x,r.position.y),r.end-Vector2(7,0),Vector2(r.position.x,r.end.y)])
	canvas.draw_colored_polygon(shape,color)
	Fibre.polygon(canvas,shape,PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]),.6)

func _mark(canvas:Control,p:Vector2,tone:int)->void:
	if tone==1:canvas.draw_circle(p,15,DYES[0],true,-1,true)
	else:canvas.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-19),p+Vector2(-19,14),p+Vector2(19,14)]),DYES[1])

func _wave(canvas:Control,r:Rect2,tone:int)->void:
	if not _available(tone):return
	var peaks:PackedFloat32Array=_cuts[samples[tone-1].id].peaks
	var bars:=floori(r.size.x/4.)
	var lines:=PackedVector2Array()
	for j in bars:
		var height:=maxf(.85,r.size.y*.5*peaks[int(j*peaks.size()/float(bars))])
		var p:=Vector2(r.position.x+j*4,r.get_center().y)
		lines.append(p-Vector2(0,height))
		lines.append(p+Vector2(0,height))
	canvas.draw_multiline(lines,DYES[tone-1],2.4)

func _fragment(canvas:Control,r:Rect2,tone:int)->void:
	_cut_paper(canvas,r,STOCK[tone-1])
	_mark(canvas,r.position+Vector2(27,38),tone)
	_wave(canvas,Rect2(r.position+Vector2(53,14),r.size-Vector2(67,28)),tone)

func _draw_beat(cell:Button,i:int)->void:
	var value:int=beats[i]
	var hot:=cell.is_hovered() or cell.has_focus(true)
	var ink:Color=INK if i%4==0 or hot else Color("8e756b")
	cell.draw_string(Paper.ACTION_FONT,Vector2(0,25),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,149,21,ink)
	if i!=0:
		cell.draw_line(Vector2(0,8),Vector2(0,119),Color("ac8475ac"),3 if i==4 else 1)
	var strip:=Rect2(6,40,137,77)
	if hot:cell.draw_rect(strip.grow(3),DYES[selected-1],false,2)
	if value:
		_fragment(cell,strip,value)
	else:
		cell.draw_line(Vector2(19,78),Vector2(130,78),Color("af9184"),2)

func _draw_head()->void:
	cursor.draw_line(Vector2.ZERO,Vector2(0,149),Color("bd4a43"),3)
	cursor.draw_colored_polygon(PackedVector2Array([Vector2(-10,-2),Vector2(10,-2),Vector2(0,12)]),Color("bd4a43"))

# Take exactly the same excerpt for the loose paper, the single-reel button
# and the final mix. The short preview buffer stays separate from the full
# recording cache. A cancelled phrase never enters the studio undo stack.
func _append(tape:Arrangement,sample:Dictionary,at:float)->void:
	var item:=sample.duplicate()
	var cut:Dictionary=_cuts[item.id]
	item.duration=cut.duration
	var index:=tape.add_sample(item,0,at)
	if tape!=_scratch:
		tape.clips[index].source_start=cut.start
		tape.clips[index].source_end=cut.start+cut.duration
	tape.clips[index].volume=cut.gain
	tape.clips[index].fade_in=.015
	tape.clips[index].fade_out=.065

func _prepare(sample:Dictionary)->void:
	if _cuts.has(sample.id):return
	var id:String=sample.id
	var recording:AudioStreamWAV
	if id in ["shop_wind","shop_water","shop_fire"]:
		recording=load("res://art/town_sound_cc0/"+id.trim_prefix("shop_")+".wav")
	elif id.begins_with("field_") and id.get_file()==id:
		var path:=_scratch.recording_directory.path_join(id.trim_prefix("field_"))
		if FileAccess.file_exists(path):recording=AudioStreamWAV.load_from_file(path)
	if not recording or recording.format!=AudioStreamWAV.FORMAT_16_BITS or recording.mix_rate<=0:return
	var rate:=recording.mix_rate
	var stride:=4 if recording.stereo else 2
	var raw:=recording.data
	var frames_available:=floori(float(raw.size())/stride)
	if frames_available<2:return
	var count:=mini(ceili(CUT*rate)+1,frames_available)
	# A field take can be two minutes long, often with silence at the start.
	# Find an audible slice with sparse probes, then decode just that slice.
	var start:=0
	var strongest:=0.0
	var windows:=clampi(ceili(float(frames_available)/count),1,48)
	for win in windows:
		var first:=floori(float((frames_available-count)*win)/maxi(1,windows-1))
		var power:=0.0
		for frame in range(first,first+count,maxi(1,count>>7)):
			var amplitude:=_mono(raw,frame*stride,recording.stereo)
			power+=amplitude*amplitude
		if power>strongest:
			strongest=power
			start=first
	var pcm:=PackedFloat32Array()
	pcm.resize(count)
	var peak_in:=0.0
	for frame in count:
		pcm[frame]=_mono(raw,(start+frame)*stride,recording.stereo)
		peak_in=maxf(peak_in,absf(pcm[frame]))
	if peak_in<.0001:return
	_scratch.cache[id]={"pcm":pcm,"rate":rate}
	_cuts[id]={"duration":minf(CUT,float(count)/rate),"start":float(start)/rate,"gain":clampf(.58/peak_in,1.,2.)}
	_scratch.clips.clear()
	_append(_scratch,sample,0.0)
	var wav:=_scratch.mix()
	_scratch.cache.clear()
	if not wav or wav.get_length()<=0:
		_cuts.erase(id)
		return
	var bytes:=wav.data
	var peaks:=PackedFloat32Array()
	var high:=.0001
	var frames:=bytes.size()>>1
	for bar in 76:
		var peak:=0.0
		for frame in range(floori(frames*bar/76.),floori(frames*(bar+1)/76.)):
			peak=maxf(peak,absf(float(bytes.decode_s16(frame*2))))
		peaks.append(peak)
		high=maxf(high,peak)
	for j in peaks.size():peaks[j]/=high
	_cuts[id].wav=wav
	_cuts[id].peaks=peaks

static func _mono(raw:PackedByteArray,offset:int,stereo:bool)->float:
	var value:=raw.decode_s16(offset)/32768.
	return (value+raw.decode_s16(offset+2)/32768.)*.5 if stereo else value

func _available(tone:int)->bool:
	return _cuts.has(samples[tone-1].id)

func _change(index:int,i:int)->void:
	if samples[i].id==studio.sample_items[index].id:return
	_remember()
	samples[i]=studio.sample_items[index]
	selected=i+1
	_prepare(samples[i])
	_hear(selected)

func _tap(slot:int)->void:
	if slot<0:
		selected=-slot
		_hear(selected)
	else:
		_set_beat(slot,0 if beats[slot]==selected else selected)

func _set_beat(slot:int,value:int)->void:
	if value and not _available(value):
		_sync()
		return
	if beats[slot]!=value:
		_remember()
		beats[slot]=value
	if value:_hear(value)
	else:_stop()

func _remember()->void:
	if previous.size()>=64:previous.pop_front()
	previous.append({"beats":beats.duplicate(),"a":samples[0],"b":samples[1],"selected":selected})

func _undo()->void:
	if previous.is_empty():return
	var saved:Dictionary=previous.pop_back()
	beats=saved.beats
	samples[0]=saved.a
	samples[1]=saved.b
	selected=saved.selected
	for i in 2:selectors[i].select(studio.sample_items.find(samples[i]))
	_stop()

func _sync()->void:
	var filled:=beats.count(0)<COUNT
	var viable:=true
	for i in 2:
		var title:String=samples[i].name
		selectors[i].tooltip_text=title
		reels[i].accessibility_name=studio.t("选用并试听 ","Choose and play ")+title
		reels[i].queue_redraw()
		if not _available(i+1) and beats.has(i+1):viable=false
	for i in COUNT:
		var tone:int=beats[i]
		var actual:String=samples[tone-1].name if tone else studio.t("空拍","Rest")
		cells[i].accessibility_name="%d · %s"%[i+1,actual]
		var action:String=studio.t("放上 ","Place ") if tone==0 else studio.t("换成 ","Replace with ")
		cells[i].tooltip_text=studio.t("拿掉","Remove") if tone==selected else action+str(samples[selected-1].name)
		cells[i].queue_redraw()
	undo.disabled=previous.is_empty()
	listen.disabled=not filled or not viable
	listen.text=studio.t("停下","Stop") if playing==0 else studio.t("试听八拍","Play 8 beats")
	place.text=studio.t("接到第 %d 轨","Add to track %d")%(track.selected+1)
	place.disabled=not filled or not viable or origin+COUNT*STEP>60.001
	cursor.visible=playing==0
	if not viable or not _available(selected):
		note.text=studio.t("这卷录音没有可用的声音，换一卷再试。","No sound on this reel. Choose another recording.")
	elif origin+COUNT*STEP>60.001:
		note.text=studio.t("还差一点位置，回去把播放头移到 56 秒以前。","This needs four seconds. Move the playhead back to 56 seconds or earlier.")
	elif playing==0:
		note.text=studio.t("红线走过空拍时，声音就停半秒。","An empty beat leaves half a second of silence.")
	elif filled:
		note.text=studio.t("拖动换位，点与所选带盘同形的片段拿掉，右键也能拿掉。","Drag to move. Tap a piece matching the selected reel to lift it off, or right-click.")
	else:
		note.text=studio.t("点带盘试听，把声音拖到下方，空一拍就停半秒。","Tap a reel to listen, then drag a sound below. Leave a beat empty for a rest.")

func _stop()->void:
	studio.player.stop()
	_ended()

func _lost_focus()->void:
	if not is_inside_tree():return
	if get_viewport().gui_is_dragging():get_viewport().gui_cancel_drag()
	_stop()

func _ended()->void:
	playing=-1
	cursor.position.x=17
	set_process(false)
	_sync()

func _hear(tone:int)->void:
	if not _available(tone):_stop();return
	_play(_cuts[samples[tone-1].id].wav,tone)

func _play(wav:AudioStreamWAV,tone:int)->void:
	studio.player.stop()
	studio.player.stream=wav
	studio.player.play()
	playing=tone
	cursor.position.x=17
	set_process(true)
	_sync()

func _listen()->void:
	if playing==0:_stop();return
	if listen.disabled:return
	# Copy the very cuts that were auditioned. A blank last beat still takes
	# half a second and won't become an invented extra clip in the project.
	var pcm:=PackedByteArray()
	pcm.resize(roundi(COUNT*STEP*Arrangement.RATE)*2)
	for i in COUNT:
		var tone:int=beats[i]
		if not tone:continue
		var sample:AudioStreamWAV=_cuts[samples[tone-1].id].wav
		var offset:=roundi(i*STEP*Arrangement.RATE)*2
		var bytes:=sample.data
		for n in bytes.size():pcm[offset+n]=bytes[n]
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=Arrangement.RATE
	wav.data=pcm
	_play(wav,0)

func _commit()->void:
	if place.disabled or not is_inside_tree() or studio.model.local_read_failed:return
	var tape:=Arrangement.new()
	for i in COUNT:
		var tone:int=beats[i]
		if not tone:continue
		var sample:=samples[tone-1]
		if str(sample.id).begins_with("field_") and not FileAccess.file_exists(_scratch.recording_directory.path_join(str(sample.id).trim_prefix("field_"))):
			note.text=studio.t("这卷录音已不在了，换一卷再试。","That recording is missing. Choose a different reel.")
			return
		_append(tape,sample,origin+i*STEP)
	if tape.clips.is_empty():return
	tape.clips[-1].beat_span=origin+COUNT*STEP-float(tape.clips[-1].start)
	place.disabled=true
	studio._remember()
	studio._choose_tape(track.selected)
	for clip in tape.clips:
		clip.track=track.selected
		studio.model.clips.append(clip)
	studio.timeline.playhead=origin+STEP*COUNT
	studio.timeline.selected=studio.model.clips.size()-1
	studio.edited()
	if studio.model.length()<=4.0 and origin==0.0:
		# Give the new cuts enough room to grab their edges on a short tape.
		studio.timeline.view_seconds=6.0
		studio.timeline.queue_redraw()
	if studio.model.error.is_empty():
		studio.status.text=studio.t("八拍已接到第 %d 轨，点试听就能听到。","Added 8 beats to track %d. Press Listen to hear the mix.")%(track.selected+1)
		if studio.model.muted[track.selected] or studio.model.gains[track.selected]==0:
			studio.status.text=studio.t("八拍已接到第 %d 轨，这一轨仍为静音。","Added 8 beats to track %d. This track is muted.")%(track.selected+1)
	studio.close_drawer()

func _process(delta:float)->void:
	if not studio.player.playing:return
	var at:float=studio.player.get_playback_position()
	var tone:=playing
	if playing==0:
		var beat:=clampf(at/STEP,0,COUNT)
		cursor.position.x=17+150*beat+(6 if beat>=4 else 0)
		tone=beats[mini(int(beat),COUNT-1)]
	if tone>0:
		_turns[tone-1]+=delta*2.8
		reels[tone-1].queue_redraw()

func _input(event:InputEvent)->void:
	if not event is InputEventKey or not event.pressed or event.echo or not is_visible_in_tree():return
	if track.get_popup().visible or selectors[0].get_popup().visible or selectors[1].get_popup().visible:return
	if event.keycode==KEY_Z and (event.ctrl_pressed or event.meta_pressed):
		_undo()
	elif event.keycode in [KEY_DELETE,KEY_BACKSPACE]:
		var slot:=cells.find(get_viewport().gui_get_focus_owner())
		if slot<0:return
		_set_beat(slot,0)
	else:return
	get_viewport().set_input_as_handled()
