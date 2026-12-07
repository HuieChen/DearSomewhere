extends Control
signal closed
signal cue(kind:String)
signal photo_saved(path:String)
signal pending_save_finished
const UI=preload("res://scripts/ui/paper_ui.gd")
const ToolUI=preload("res://scripts/ui/field_tool_ui.gd")
const Catalog=preload("res://scripts/observatory/telescope_catalog.gd")
const Plate=preload("res://scripts/observatory/telescope_plate.gd")
const Metadata=preload("res://scripts/ui/media_metadata.gd")
const FONT=preload("res://assets/fonts/DearRounded.tres")
const FIELD_RECT:=Rect2(200,112,1200,590)
var locale:="zh"
var state:Dictionary={}
var save_state:Callable
var save_directory:="user://photos"
var entries:=Catalog.entries()
var patterns:=Catalog.constellations()
var mode:="nebula"
var selected:=0
var constellation:=0
var adjustment:=Vector2i.ZERO
var plate:Control
var render:SubViewport
var print_credit:Label
var title:Label
var status:Label
var help:Label
var capture:Button
var notes:Control
var source_link:LinkButton
var mode_buttons:Array[Button]=[]
var controls:Array[Button]=[]
var hold:=0.0
var error:=INF
var capture_busy:=false
var pending:Image
var pending_id:=""
var pending_entry:Dictionary={}
var dragging:=false
var closing:=false
var dirty:=false
var failed:=false
var _capture_close:=false

func t(zh:String,en:String)->String:return en if locale=="en" else zh

func _ready()->void:
	name="TelescopeObservation"
	mouse_filter=MOUSE_FILTER_STOP
	state=state.duplicate(true)
	if not state.get("views",{}) is Dictionary:state["views"]={}
	if not state.get("found",{}) is Dictionary:state["found"]={}
	state.get_or_add("views",{});state.get_or_add("found",{})
	selected=clampi(int(state.get("selected",0)),0,entries.size()-1)
	constellation=clampi(int(state.get("constellation",0)),0,patterns.size()-1)
	mode="stars" if state.get("mode","")=="stars" else "nebula"
	var shade:=ColorRect.new();shade.color=Color(.09,.14,.17,.93)
	UI.place(shade,self,Rect2(0,0,1600,900))
	ToolUI.heading(self,t("望远镜","Telescope"))
	mode_buttons.append(action("NebulaMode",t("看星云","Nebulae"),Rect2(630,44,156,48),func():change_mode("nebula")))
	mode_buttons.append(action("StarsMode",t("寻找星图","Find a pattern"),Rect2(802,44,190,48),func():change_mode("stars")))
	action("CloseTelescope","×",Rect2(1496,48,48,46),request_close)
	render=SubViewport.new();render.name="ObservationPrint";render.size=Vector2i(1200,676)
	render.disable_3d=true;render.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(render)
	plate=Plate.new();render.add_child(plate);plate.size=Vector2(1200,590)
	var footer:=ColorRect.new();footer.color=Color("202e38");UI.place(footer,render,Rect2(0,590,1200,86))
	print_credit=UI.label(render,"",Rect2(16,595,1168,75),18,Color("dedbcf"))
	print_credit.add_theme_font_override("font",FONT)
	var view:=TextureRect.new();view.name="ObservationImage";view.texture=render.get_texture()
	view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;view.mouse_filter=MOUSE_FILTER_IGNORE
	UI.place(view,self,Rect2(200,112,1200,676))
	var input_plane:=Control.new();input_plane.name="ObservationInput";input_plane.focus_mode=FOCUS_ALL
	input_plane.mouse_default_cursor_shape=CURSOR_DRAG;UI.place(input_plane,self,FIELD_RECT)
	input_plane.gui_input.connect(_sky_input)
	input_plane.mouse_exited.connect(func():dragging=false)
	input_plane.focus_exited.connect(func():dragging=false)
	title=ToolUI.label(self,"",Rect2(500,793,600,38),27,HORIZONTAL_ALIGNMENT_CENTER)
	action("PreviousSky","‹",Rect2(425,790,60,48),func():select_target(-1))
	action("NextSky","›",Rect2(1115,790,60,48),func():select_target(1))
	controls.append(action("SkyLeft","←",Rect2(64,342,54,48),func():adjust(Vector2i(-1,0))))
	controls.append(action("SkyRight","→",Rect2(126,342,54,48),func():adjust(Vector2i(1,0))))
	controls.append(action("SkyUp","↑",Rect2(96,282,54,48),func():adjust(Vector2i(0,-1))))
	controls.append(action("SkyDown","↓",Rect2(96,402,54,48),func():adjust(Vector2i(0,1))))
	controls.append(action("SkyZoomIn","+",Rect2(1422,282,54,48),func():magnify(.25)))
	controls.append(action("SkyZoomOut","−",Rect2(1484,282,54,48),func():magnify(-.25)))
	controls.append(action("SkyReset",t("复位","Reset"),Rect2(1418,342,126,48),reset_view))
	capture=action("KeepStarlight",t("留一张照片","Keep a photo"),Rect2(1250,808,285,54),take_photo)
	action("SkyNotes",t("观测笔记","About this view"),Rect2(64,808,260,54),toggle_notes)
	help=ToolUI.label(self,"",Rect2(360,839,850,35),19,HORIZONTAL_ALIGNMENT_CENTER)
	status=ToolUI.label(self,"",Rect2(300,75,1000,32),20,HORIZONTAL_ALIGNMENT_CENTER)
	_load_target()
	input_plane.grab_focus()

func action(id:String,text:String,rect:Rect2,callback:Callable)->Button:
	var b:Button
	if id in ["KeepStarlight","SkyNotes"]:
		b=ToolUI.button(self,text,rect,22)
	else:
		b=UI.ink_action(self,text,rect,callback)
		for state_name in ["font_color","font_focus_color"]:b.add_theme_color_override(state_name,Color("d9dfda"))
		b.add_theme_color_override("font_hover_color",Color("fff3cf"))
		b.add_theme_color_override("font_pressed_color",Color("b9cfc7"))
		b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
		b.add_theme_font_size_override("font_size",30 if id.begins_with("Sky") and id not in ["SkyReset","SkyNotes"] else 24)
		b.focus_entered.connect(func():b.self_modulate=Color("ffe2a7"))
		b.focus_exited.connect(func():b.self_modulate=Color.WHITE)
	b.name=id
	if not b.pressed.is_connected(callback):b.pressed.connect(callback)
	return b

func _entry()->Dictionary:return entries[selected] if mode=="nebula" else {"id":patterns[constellation].id,"credit":"Dear Somewhere / Slice-of-Days","source":"","license":"Game artwork"}

func _key()->String:return str(_entry().id)

func _remember()->void:
	state.mode=mode;state.selected=selected;state.constellation=constellation
	state.views[_key()]={"zoom":plate.zoom,"pan":[plate.pan.x,plate.pan.y],"step":[adjustment.x,adjustment.y]}
	dirty=true

func persist()->bool:
	_remember()
	if save_state.is_valid() and not save_state.call(state.duplicate(true)):
		failed=true;status.text=t("观测还没存好，请再试一次。","Could not save. Please try again.")
		return false
	dirty=false;failed=false
	return true

func _load_target()->void:
	hold=0.0;error=INF;plate.lines_strength=0;plate.reveal=0;dragging=false
	var settings:Variant=state.views.get(_key(),{})
	if not settings is Dictionary:settings={}
	plate.nebula=mode=="nebula";plate.image=null
	plate.zoom=clampf(float(settings.get("zoom",1.0)),1,3)
	var p:Variant=settings.get("pan",[0,0]);var s:Variant=settings.get("step",[0,0])
	plate.pan=Vector2(p[0],p[1]) if p is Array and p.size()==2 else Vector2.ZERO
	adjustment=Vector2i(s[0],s[1]).clamp(Vector2i(-12,-12),Vector2i(12,12)) if s is Array and s.size()==2 else Vector2i.ZERO
	if mode=="nebula":
		var image:=Image.load_from_file("res://assets/observatory_20261207/"+_key()+".jpg")
		if image!=null and not image.is_empty():plate.image=ImageTexture.create_from_image(image)
		title.text=str(entries[selected]["en" if locale=="en" else "zh"])
		print_credit.text=str(_entry().credit)+"\n"+str(_entry().license)+t(" · 显示亮度轻调；原件保留"," · Display gently dimmed; original retained")
		help.text=t("拖动查看细节 · 滚轮调近远 · C 留照","Drag to inspect · Scroll to zoom · C to keep a photo")
	else:
		plate.pattern=patterns[constellation]
		title.text=t("两只飞鸟","Two birds") if constellation==0 else t("鲸鱼","Whale")
		print_credit.text=t("夜里有两只鸟，朝着最亮的那颗星飞。","Two birds fly towards the brightest star.") if constellation==0 else t("海离这里很远，但有人说，深夜里见过鲸。","Far from the sea, someone once saw a whale in the night.")
		print_credit.text+="\nDear Somewhere / Slice-of-Days"
		help.text=t("方向键逐档调整 · 对准后停留片刻","Use the arrows to adjust one step at a time, then hold the view")
		_update_projection()
	for b in mode_buttons:
		var active:bool=(b.name=="NebulaMode")==plate.nebula
		b.add_theme_color_override("font_color",Color("fff1cf") if active else Color("899d9e"))
	for b in controls:
		if b.name in ["SkyZoomIn","SkyZoomOut"]:b.visible=plate.nebula
		elif b.name in ["SkyLeft","SkyRight","SkyUp","SkyDown"]:b.visible=not plate.nebula
		b.focus_mode=FOCUS_ALL if b.visible else FOCUS_NONE
	status.text=""
	plate.queue_redraw();_refresh_capture()

func _locked()->bool:return capture_busy or pending!=null or closing

func change_mode(value:String)->void:
	if _locked() or is_instance_valid(notes) or value==mode:return
	_remember();mode=value;_close_notes();_load_target()

func select_target(step:int)->void:
	if _locked() or is_instance_valid(notes):return
	_remember()
	if mode=="nebula":selected=posmod(selected+step,entries.size())
	else:constellation=posmod(constellation+step,patterns.size())
	_close_notes();_load_target()

func adjust(direction:Vector2i)->void:
	if _locked() or is_instance_valid(notes):return
	if mode=="nebula":plate.pan+=Vector2(direction)*55;plate.image_rect()
	else:
		var before:=error
		adjustment=(adjustment+direction).clamp(Vector2i(-12,-12),Vector2i(12,12));hold=0;_update_projection()
		status.text=t("星点慢慢聚成了形状。","The stars are finding their shape.") if error<before else ""
	dirty=true;failed=false;cue.emit("tool");plate.queue_redraw()

func magnify(change:float)->void:
	if _locked() or mode!="nebula" or is_instance_valid(notes):return
	plate.zoom=clampf(plate.zoom+change,1,3);plate.image_rect();plate.queue_redraw();dirty=true;cue.emit("tool")

func reset_view()->void:
	if _locked() or is_instance_valid(notes):return
	plate.zoom=1;plate.pan=Vector2.ZERO;adjustment=Vector2i.ZERO;hold=0
	if mode=="stars":_update_projection()
	plate.queue_redraw();dirty=true

func _update_projection()->void:
	plate.points=Plate.projected(patterns[constellation],adjustment)
	error=Plate.projection_error(patterns[constellation],plate.points)
	if error>=.008:plate.reveal=0
	_refresh_capture()

func _process(delta:float)->void:
	if mode!="stars" or _locked() or is_instance_valid(notes):return
	var aligned:=error<.008
	if failed:return
	if not get_window().has_focus() and not get_window().unfocusable:return
	hold=hold+minf(delta,.1) if aligned else 0.0
	if hold>=1.25:
		if not state.found.get(_key(),false):
			state.found[_key()]=true
			if not persist():state.found.erase(_key());hold=0;return
			cue.emit("bell")
		plate.reveal=minf(1,plate.reveal+delta/1.4)
	plate.lines_strength=move_toward(plate.lines_strength,1.0 if aligned and hold>=1.25 else 0.0,delta*2)
	plate.queue_redraw();_refresh_capture()

func _refresh_capture()->void:
	if not is_instance_valid(capture):return
	capture.disabled=capture_busy or (pending==null and ((mode=="nebula" and plate.image==null) or (mode=="stars" and (hold<1.25 or error>=.008 or plate.reveal<1))))
	capture.text=t("重试保存","Retry save") if pending!=null else t("留一张照片","Keep a photo")

func _sky_input(event:InputEvent)->void:
	if _locked() or is_instance_valid(notes):return
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			dragging=event.pressed and not event.canceled;get_node("ObservationInput").grab_focus()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:magnify(.25 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -.25)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and dragging and mode=="nebula":
		plate.pan+=event.relative;plate.image_rect();plate.queue_redraw();dirty=true
		get_viewport().set_input_as_handled()

func _input(event:InputEvent)->void:
	if not event is InputEventKey or not event.pressed or event.echo or event.ctrl_pressed or event.alt_pressed or event.meta_pressed:return
	var code:int=event.keycode if event.keycode!=0 else event.physical_keycode
	if code==KEY_ESCAPE:request_close()
	elif code==KEY_C:take_photo()
	elif code in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:adjust({KEY_LEFT:Vector2i.LEFT,KEY_RIGHT:Vector2i.RIGHT,KEY_UP:Vector2i.UP,KEY_DOWN:Vector2i.DOWN}[code])
	else:return
	get_viewport().set_input_as_handled()

func take_photo()->void:
	if capture_busy or closing or is_instance_valid(notes):return
	if pending==null:
		if capture.disabled:return
		capture_busy=true;dragging=false;_refresh_capture()
		pending_id=_key()+"_"+str(Time.get_unix_time_from_system()).replace(".","_")
		pending_entry=_entry().duplicate(true)
		await RenderingServer.frame_post_draw
		if not is_inside_tree():return
		pending=render.get_texture().get_image()
	if pending==null or pending.is_empty():
		pending=null;capture_busy=false;_capture_close=false
		status.text=t("暂时拍不到，再试一次。","Couldn't capture this view. Please try again.")
		_refresh_capture();pending_save_finished.emit();return
	var path:=save_directory.path_join("telescope_"+pending_id+".png")
	var temp:=path+".tmp"
	var info:={"version":2,"location_id":"lookout","location":"Lookout","caption":title.text,"favorite":false,"source":pending_entry.get("source",""),"credit":pending_entry.credit,"license":pending_entry.license,"treatment":"Observation image, displayed at 90% brightness; original source retained. No generated depth.","telescope":true}
	var ok:=not FileAccess.file_exists(save_directory) and DirAccess.make_dir_recursive_absolute(save_directory)==OK
	if ok:ok=pending.save_png(temp)==OK
	if ok:ok=Metadata.write(path+".json",info)
	if ok:ok=DirAccess.rename_absolute(temp,path)==OK
	capture_busy=false
	if not ok:
		status.text=t("照片还没存好，画面已保留。点「重试保存」。","The photo is still here. Choose Retry save.")
		_capture_close=false;_refresh_capture();pending_save_finished.emit();return
	pending=null;pending_entry.clear();photo_saved.emit(path);cue.emit("camera")
	status.text=t("照片放进邮袋了。","The photo is in your bag.");_refresh_capture();pending_save_finished.emit()
	if _capture_close:_capture_close=false;request_close()

func toggle_notes()->void:
	if _locked():return
	if is_instance_valid(notes):_close_notes();return
	notes=Control.new();notes.name="ObservationNotes";UI.place(notes,self,Rect2(400,192,800,490))
	UI.paper_leaf(notes,Rect2(0,0,800,490))
	var body:=str(entries[selected]["note_en" if locale=="en" else "note_zh"]) if mode=="nebula" else t("星点的位置保留自原来的飞鸟与鲸鱼星图。逐档调整，找到图案后，星点会慢慢连起来。","These are the original bird and whale star positions. Adjust one step at a time. When the pattern aligns, the stars gently join.")
	body+="\n\n"+t("星云是公开观测照片，星图是游戏创作。","Nebula views are published observation photographs; the star patterns are game artwork.")
	var text:=UI.body(notes,title.text+"\n\n"+body,Rect2(42,34,716,270),25)
	text.add_theme_font_override("normal_font",FONT)
	if mode=="nebula":
		var credit:=UI.label(notes,str(_entry().credit),Rect2(42,310,716,72),19);credit.add_theme_font_override("font",FONT)
		source_link=LinkButton.new();source_link.text=t("原始观测资料 ↗","Original observation ↗");source_link.uri=str(_entry().source)
		source_link.add_theme_font_override("font",FONT);source_link.add_theme_font_size_override("font_size",22)
		UI.place(source_link,notes,Rect2(42,407,450,45))
	var close:=UI.paper_action(notes,t("收起笔记","Put notes away"),Rect2(530,407,225,48),_close_notes);close.name="CloseSkyNotes";close.grab_focus()

func _close_notes()->void:
	if is_instance_valid(notes):remove_child(notes);notes.queue_free()
	notes=null
	if is_node_ready():get_node("ObservationInput").grab_focus()

func request_close()->void:
	if closing:return
	if is_instance_valid(notes):_close_notes();return
	if capture_busy:_capture_close=true;return
	if pending!=null:
		status.text=t("照片还在这里，先重试保存。","Your photo is still here. Retry saving it first.");capture.grab_focus();return
	if not persist():return
	closing=true;dragging=false;cue.emit("tool")
	var motion:=create_tween();motion.tween_property(self,"modulate:a",0.0,.18)
	motion.tween_callback(func():closed.emit())

func checkpoint_for_quit()->bool:
	if capture_busy or pending!=null:
		status.text=t("先把这张照片存好。","Save this photo first.");return false
	return persist()

func wait_for_pending_save()->void:
	if capture_busy:await pending_save_finished

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:dragging=false;hold=0
