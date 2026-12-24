extends Control
const Arrangement=preload("res://scripts/town_sound/studio/Arrangement.gd")

signal edit_started
signal tape_chosen(index:int)
var _moved:=false
var active_track:=0
var _snap_x:=-1.0
signal selected_changed(index: int)
signal edited
signal seek_requested(seconds: float)
signal region_selected(begin: float, end: float, track: int)
var arrangement: Arrangement
var selected := -1
var playhead := 0.0
var drag_mode := ""
var down := Vector2.ZERO
var original: Dictionary = {}
var peak_cache: Dictionary = {}
var _captions:Dictionary={}
var selection_mode := false
var range_begin := -1.0
var range_end := -1.0
var range_track := 0
var pixels_per_second := 30.0
var view_seconds := 60.0
var hovered_clip := -1
var locale:="zh"
const COLORS := [Color("edbeac"), Color("c3c6d6"), Color("e6cca0"), Color("d7b7ca")]

func _ready() -> void:
	custom_minimum_size = Vector2(700, 290)
	theme=Theme.new()
	theme.default_font=preload("res://assets/fonts/DearRounded.tres")
	focus_mode=FOCUS_ALL
	get_window().focus_exited.connect(cancel_drag)
	mouse_exited.connect(_clear_hover)

func clip_rect(clip: Dictionary) -> Rect2:
	return Rect2(float(clip.start) / view_seconds * size.x, 36 + int(clip.track) * 66, maxf(6, float(clip.length) / view_seconds * size.x), 54)

func _draw() -> void:
	if arrangement == null:
		return
	for second in range(0, int(view_seconds)+1, 2 if view_seconds<=24 else 5):
		var x := float(second) / view_seconds * size.x
		draw_line(Vector2(x, 24), Vector2(x, 302), Color("775760",.35))
		draw_string(get_theme_default_font(), Vector2(minf(x+2,size.x-27), 17), str(second), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("5b665d"))
	for track in 4:
		var strip:=Rect2(0,32+track*66,size.x,62)
		draw_rect(Rect2(strip.position+Vector2(1,3),strip.size),Color(0.18,0.11,0.09,.16))
		draw_rect(strip,Color("fff5df") if track==active_track else Color("f2e1d5"))
		draw_texture_rect(preload("res://scripts/ui/paper_fibre.gd").MASK,strip,false,Color(1,1,1,.12))
		draw_string(get_theme_default_font(),Vector2(-23,70+track*66),str(track+1),HORIZONTAL_ALIGNMENT_LEFT,24,19,Color("51483d"))
	# A selected strip and its handles sit above the other strips without
	# changing their order in the arrangement, undo stack or saved project.
	for i in arrangement.clips.size():
		if i!=selected:_draw_clip(i)
	if selected>=0 and selected<arrangement.clips.size():_draw_clip(selected)
	if range_begin >= 0 and range_end >= 0:
		var begin := minf(range_begin, range_end)
		var end := maxf(range_begin, range_end)
		var region := Rect2(begin / view_seconds * size.x, 32 + range_track * 66, (end - begin) / view_seconds * size.x, 62)
		draw_rect(region, Color(0.95, 0.67, 0.22, 0.32))
		draw_rect(region, Color("65536a"), false, 2)
	if _snap_x>=0:draw_line(Vector2(_snap_x,28),Vector2(_snap_x,299),Color("b9585a"),2)
	var cursor := playhead / view_seconds * size.x
	draw_line(Vector2(cursor, 22), Vector2(cursor, 302), Color("65536a"), 2)

func _draw_clip(i:int)->void:
	var clip := arrangement.clips[i]
	var rect := clip_rect(clip)
	if selected==i and _moved:
		draw_rect(Rect2(rect.position+Vector2(3,5),rect.size),Color("5d405c",.20))
	var color: Color = COLORS[int(clip.track)]
	if arrangement.muted[int(clip.track)]:
		color.a = 0.3
	var paper:=StyleBoxFlat.new(); paper.bg_color=color; paper.set_corner_radius_all(5)
	if i==hovered_clip or i==selected:
		paper.set_border_width_all(2)
		paper.border_color=Color("fff8e3") if i==hovered_clip else Color("65536a")
	draw_style_box(paper,rect)
	if i == selected:
		draw_rect(Rect2(rect.position, Vector2(minf(12, rect.size.x / 3), rect.size.y)), Color("65536a"))
		draw_rect(Rect2(rect.end.x - minf(12, rect.size.x / 3), rect.position.y, minf(12, rect.size.x / 3), rect.size.y), Color("65536a"))
	_draw_wave(clip,rect,i==selected)
	var inset:=15.0 if i==selected else 5.0
	var available:=rect.size.x-2*inset
	if available>=26:
		var caption:=_fit_caption(i,clip_caption(clip),floori(available))
		draw_string(get_theme_default_font(),rect.position+Vector2(inset,17),caption,HORIZONTAL_ALIGNMENT_LEFT,available,16,Color("3f3448"))

# Redrawing the playhead must not reshape a long recording name from
# scratch on every frame. Keep just the last width and name per tape.
func _fit_caption(index:int, full:String, width:int)->String:
	var previous:Dictionary=_captions.get(index,{})
	if previous.get("width")==width and previous.get("full")==full:
		return previous.shown
	var font:=get_theme_default_font()
	var lo:=0
	var hi:=mini(full.length(),width)
	while lo<hi:
		var mid:=(lo+hi+1)>>1
		if font.get_string_size(full.left(mid),HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<=width:
			lo=mid
		else:
			hi=mid-1
	var shown:=full.left(lo)
	_captions[index]={"full":full,"shown":shown,"width":width}
	return shown

func _draw_wave(clip:Dictionary,rect:Rect2,with_handles:bool)->void:
	var key:=str(clip.sample_id)
	if not peak_cache.has(key):
		var source:=arrangement.load_pcm(key)
		if source.is_empty():return
		var pcm:PackedFloat32Array=source.pcm
		if pcm.is_empty() or source.rate<=0:return
		var peaks:=PackedFloat32Array()
		peaks.resize(300)
		var maximum:=.001
		for bucket in 300:
			var peak:=0.0
			for frame in range(int(float(bucket)*pcm.size()/300),int(float(bucket+1)*pcm.size()/300)):
				peak=maxf(peak,absf(pcm[frame]))
			maximum=maxf(maximum,peak)
			peaks[bucket]=peak
		# Normalize once per recording, for display only.
		for bucket in peaks.size():peaks[bucket]=maxf(1.0,17.0*peaks[bucket]/maximum)
		peak_cache[key]={"heights":peaks,"duration":float(pcm.size())/float(source.rate)}
	var heights:PackedFloat32Array=peak_cache[key].heights
	var duration:float=peak_cache[key].duration
	var span:=float(clip.source_end)-float(clip.source_start)
	if span<=0:return
	var slope:=float(clip.length)*float(clip.speed)/rect.size.x
	var phase:=float(clip.get("phase",0.0))
	var lines:=PackedVector2Array()
	var pad:=15 if with_handles else 3
	for pixel in range(pad,int(rect.size.x)-pad,3):
		var offset:=pixel*slope+phase
		if not clip.loop and offset>span:break
		var source_time:=float(clip.source_start)+(fposmod(offset,span) if clip.loop else offset)
		var half:=Vector2(0,heights[clampi(int(source_time/duration*300),0,299)])
		var center:=rect.position+Vector2(pixel,35)
		lines.append(center-half)
		lines.append(center+half)
	if not lines.is_empty():draw_multiline(lines,Color("56475d"),1.0)

func _clip_at(at:Vector2)->int:
	if selected>=0 and selected<arrangement.clips.size() and clip_rect(arrangement.clips[selected]).has_point(at):
		return selected
	for index in range(arrangement.clips.size()-1,-1,-1):
		if index!=selected and clip_rect(arrangement.clips[index]).has_point(at):return index
	return -1

func _update_hover(at:Vector2)->void:
	var index:=_clip_at(at)
	if index<0:
		if hovered_clip!=-1:_clear_hover()
		return
	if index!=hovered_clip:
		hovered_clip=index
		tooltip_text=clip_caption(arrangement.clips[index])
		queue_redraw()
	var rect:=clip_rect(arrangement.clips[index])
	var edge:=minf(at.x-rect.position.x,rect.end.x-at.x)
	mouse_default_cursor_shape=CURSOR_HSIZE if edge<minf(12,rect.size.x/3) else CURSOR_POINTING_HAND

func _track_drag(at:Vector2)->void:
	if selected<0 or selected>=arrangement.clips.size():return
	if not _moved:
		if down.distance_to(at)<5.0:return
		_moved=true
	_apply_drag(at)

func _commit_drag()->void:
	var result:=arrangement.clips[selected]
	if result==original:return
	# The dragged position is a live preview. Let the undo listener capture
	# the pre-drag state only when there is an actual edit to commit. A
	# cancelled trim must never leave a pending snapshot for the next Undo.
	arrangement.clips[selected]=original
	edit_started.emit()
	arrangement.clips[selected]=result
	edited.emit()

func _get_drag_data(_at: Vector2) -> Variant:
	return null

func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("sample")

func _drop_data(at: Vector2, data: Variant) -> void:
	edit_started.emit()
	selected = arrangement.add_sample(data.sample, clampi(int((at.y - 32) / 66), 0, 3), clampf(at.x / size.x * view_seconds, 0, 59.8))
	selected_changed.emit(selected)
	edited.emit()
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if arrangement==null:return
	if not drag_mode.is_empty() and ((event is InputEventMouseButton and event.canceled) or (event is InputEventMouseMotion and not (event.button_mask & MOUSE_BUTTON_MASK_LEFT))):
		cancel_drag()
		accept_event()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT and not drag_mode.is_empty():
		cancel_drag()
		accept_event()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			if drag_mode == "range":
				range_end=clampf(event.position.x/size.x*view_seconds,0,60)
				queue_redraw()
				region_selected.emit(minf(range_begin, range_end), maxf(range_begin, range_end), range_track)
				drag_mode = ""
				return
			if not drag_mode.is_empty():
				# A fast drag can deliver only down/up to this rendered frame.
				_track_drag(event.position)
				if _moved and selected>=0 and selected<arrangement.clips.size():
					tape_chosen.emit(int(arrangement.clips[selected].track))
					_commit_drag()
				_snap_x=-1
				_moved=false
				_update_hover(event.position)
				queue_redraw()
			drag_mode = ""
			return
		grab_focus()
		down = event.position
		if down.y < 30:
			seek_requested.emit(clampf(down.x / size.x * view_seconds, 0, 60))
			return
		if selection_mode:
			range_begin = clampf(down.x / size.x * view_seconds, 0, 60)
			range_end = range_begin
			range_track = clampi(int((down.y - 32) / 66), 0, 3)
			drag_mode = "range"
			queue_redraw()
			return
		range_begin = -1
		range_end = -1
		region_selected.emit(-1, -1, range_track)
		selected=_clip_at(down)
		if selected>=0:
			var rect:=clip_rect(arrangement.clips[selected])
			original=arrangement.clips[selected].duplicate(true)
			var handle:=minf(12,rect.size.x/3)
			drag_mode="left" if down.x-rect.position.x<handle else ("right" if rect.end.x-down.x<handle else "move")
			_update_hover(down)
		tape_chosen.emit(clampi(int((down.y-32)/66),0,3))
		selected_changed.emit(selected)
		if selected < 0:
			seek_requested.emit(clampf(down.x / size.x * view_seconds, 0, 60))
		queue_redraw()
	elif event is InputEventMouseMotion and drag_mode == "range":
		range_end = clampf(event.position.x / size.x * view_seconds, 0, 60)
		queue_redraw()
	elif event is InputEventMouseMotion and not drag_mode.is_empty() and selected >= 0:
		_track_drag(event.position)
	elif event is InputEventMouseMotion:
		_update_hover(event.position)

func _clear_hover()->void:
	hovered_clip=-1
	tooltip_text=""
	mouse_default_cursor_shape=Control.CURSOR_ARROW
	queue_redraw()

func _apply_drag(at:Vector2) -> void:
	if selected<0 or selected>=arrangement.clips.size():return
	var clip := arrangement.clips[selected]
	var delta: float = (at.x - down.x) / size.x * view_seconds
	if drag_mode == "move":
		clip.start = clampf(snappedf(float(original.start) + delta, 0.05), 0, 60 - float(clip.length))
		clip.track = clampi(int((at.y - 32) / 66), 0, 3)
		_snap_x=-1
		var nearest:=8.0*view_seconds/size.x
		var wanted:=float(clip.start)
		for j in arrangement.clips.size():
			if j==selected:continue
			var other:=arrangement.clips[j]
			for mark:float in [float(other.start),float(other.start)+float(other.length)]:
				for candidate:float in [mark,mark-float(clip.length)]:
					var distance:=absf(candidate-wanted)
					if distance<nearest and candidate>=0 and candidate+float(clip.length)<=60:
						nearest=distance
						clip.start=candidate
						_snap_x=mark*size.x/view_seconds
	elif drag_mode == "right":
		var maximum := 60.0 - float(clip.start)
		if not clip.loop:
			var source := arrangement.load_pcm(clip.sample_id)
			if source.is_empty():
				return
			maximum = minf(maximum, (float(source.pcm.size()) / float(source.rate) - float(clip.source_start) - float(clip.get("phase", 0))) / float(clip.speed))
		clip.length = clampf(float(original.length) + delta, 0.05, maxf(0.05, maximum))
		if not clip.loop:
			clip.source_end = float(clip.source_start) + float(clip.get("phase", 0)) + float(clip.length) * float(clip.speed)
	elif drag_mode == "left":
		var earliest := -float(original.start) if clip.loop else maxf(-float(original.start), -(float(original.source_start)+float(original.get("phase",0))) / float(original.speed))
		var movement := clampf(delta, earliest, float(original.length) - 0.05)
		clip.start = float(original.start) + movement
		clip.length = float(original.length) - movement
		if clip.loop:
			clip.phase = float(original.get("phase", 0.0)) + movement * float(original.speed)
		else:
			clip.source_start = float(original.source_start) + float(original.get("phase",0)) + movement * float(original.speed)
			clip.phase=0.0
	queue_redraw()

func cancel_drag()->void:
	if drag_mode.is_empty():return
	if drag_mode!="range" and selected>=0 and selected<arrangement.clips.size() and not original.is_empty():
		arrangement.clips[selected]=original.duplicate(true)
	drag_mode=""
	range_begin=-1
	range_end=-1
	_moved=false
	_snap_x=-1
	_clear_hover()

func _unhandled_key_input(event:InputEvent)->void:
	if not has_focus() or not event is InputEventKey or not event.pressed or event.echo:return
	if event.keycode==KEY_ESCAPE and not drag_mode.is_empty():
		cancel_drag();get_viewport().set_input_as_handled()

func clip_caption(clip:Dictionary)->String:
	const AUTHORED:Dictionary={"shop_wind":["风","Wind"],"shop_water":["流水","Water"],"shop_fire":["炉火","Fire"]}
	var source:=str(clip.sample_id)
	if AUTHORED.has(source):return AUTHORED[source][int(locale=="en")]
	return str(clip.name)
