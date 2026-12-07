extends Control
## Full canvas observation, independent from the game's 1600px UI canvas.
signal closed
const UI=preload("res://scripts/ui/paper_ui.gd")
const Catalog=preload("res://scripts/observatory/telescope_catalog.gd")
const Space=preload("res://scripts/observatory/nebula_space.gd")
var locale:="zh"
var state:Dictionary={}
var save_state:Callable
var available:Callable
var entries:=Catalog.entries()
var selected:=0
var render:SubViewport
var space:Node3D
var plane:TextureRect
var selector:Control
var status:Label
var credit:Label
var dragging:=false
var yaw:=0.0
var pitch:=.12
var distance:=49.0
var dirty:=false
var snapshot_busy:=false
var view_changed_at:=0

func t(zh:String,en:String)->String:return en if locale=="en" else zh
func _ready()->void:
	name="TelescopeObservation";mouse_filter=MOUSE_FILTER_IGNORE
	state=state.duplicate(true)
	if not state.get("orbits",{}) is Dictionary:state.orbits={}
	state.get_or_add("orbits",{})
	selected=clampi(int(state.get("selected",0)),0,entries.size()-1)
	render=SubViewport.new();render.name="Nebula4K";render.size=Vector2i(3840,2160)
	render.own_world_3d=true;render.msaa_3d=Viewport.MSAA_DISABLED
	render.render_target_update_mode=SubViewport.UPDATE_ALWAYS;add_child(render)
	space=Space.new();render.add_child(space)
	plane=TextureRect.new();plane.name="PanoramicSky";plane.texture=render.get_texture()
	plane.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;plane.texture_filter=TEXTURE_FILTER_LINEAR
	plane.mouse_default_cursor_shape=CURSOR_DRAG;plane.focus_mode=FOCUS_ALL
	UI.place(plane,self,Rect2(0,0,1600,900));plane.gui_input.connect(_sky_input)
	plane.set_meta("owns_interaction_feedback",true)
	var find:=UI.paper_action(self,t("寻找星图","Find a nebula"),Rect2(1250,795,280,58),toggle_selector)
	find.name="FindStarChart"
	var back:=UI.ink_action(self,"×",Rect2(1536,150,48,48),request_close);back.name="LeaveTelescope"
	back.add_theme_color_override("font_color",Color("ede5ce"))
	status=UI.label(self,"",Rect2(350,803,850,48),22,Color("ece7d9"))
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	credit=UI.label(self,"",Rect2(54,837,1120,57),16,Color("d5d9dc"))
	credit.name="ObservationCredit";credit.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	credit.add_theme_color_override("font_shadow_color",Color.BLACK);credit.add_theme_constant_override("shadow_offset_x",1);credit.add_theme_constant_override("shadow_offset_y",1)
	_load_target();plane.grab_focus()

func _load_target()->void:
	dragging=false
	var orbit:Variant=state.orbits.get(str(entries[selected].id),{})
	if not orbit is Dictionary:orbit={}
	var aim:Vector2=space.heading(selected)
	yaw=float(orbit.get("yaw",aim.x));pitch=clampf(float(orbit.get("pitch",aim.y)),-1.48,1.48)
	distance=clampf(float(orbit.get("distance",49.0)),24,100)
	space.build(entries[selected]);_camera()

func _camera()->void:
	space.pose(yaw,pitch,distance)
	if is_instance_valid(credit):
		var e:Dictionary=entries[_closest_target()]
		credit.text=str(e.credit)+" · "+str(e.license)+"\nNASA/GSFC/SVS · Ernie Wright · "+t("星空与纵深为艺术重建","Artistic sky and depth reconstruction")
func _closest_target()->int:
	var best:=0;var score:=INF
	for i in entries.size():
		var a:Vector2=space.heading(i)
		var value:=absf(angle_difference(yaw,a.x))+absf(pitch-a.y)*.5
		if value<score:score=value;best=i
	return best
func _enabled()->bool:return not snapshot_busy and (not available.is_valid() or available.call())
func pan(delta:Vector2)->void:
	yaw=wrapf(yaw-delta.x*.003,-PI,PI);pitch=clampf(pitch+delta.y*.003,-1.48,1.48)
	dirty=true;view_changed_at=Time.get_ticks_msec();_camera()
func magnify(amount:float)->void:
	distance=clampf(distance*exp(-amount*.9),24,100);dirty=true;_camera()
func reset_view()->void:
	var aim:Vector2=space.heading(selected)
	yaw=aim.x;pitch=aim.y;distance=49;dirty=true;_camera()
func _sky_input(event:InputEvent)->void:
	if not _enabled() or is_instance_valid(selector):dragging=false;return
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			dragging=event.pressed
			if dragging:plane.grab_focus()
			else:persist()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			magnify(.12 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -.12);persist()
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		if not event.button_mask&MOUSE_BUTTON_MASK_LEFT:dragging=false;return
		pan(event.relative);accept_event()
	elif event is InputEventKey and event.pressed and event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
		pan({KEY_LEFT:Vector2(-22,0),KEY_RIGHT:Vector2(22,0),KEY_UP:Vector2(0,-22),KEY_DOWN:Vector2(0,22)}[event.keycode])
		persist();accept_event()

func _process(_delta:float)->void:
	if not _enabled():
		dragging=false
		if is_instance_valid(selector):_fold_selector()
	var actual:=Vector2i(get_window().size)
	var in_motion:=dragging or Time.get_ticks_msec()-view_changed_at<220
	var target:=Vector2i(maxi(1920,actual.x),maxi(1080,actual.y)) if in_motion and not snapshot_busy else Vector2i(maxi(3840,actual.x),maxi(2160,actual.y))
	if render.size!=target:render.size=target
func persist()->bool:
	if not dirty:return true
	state.selected=selected
	state.orbits[str(entries[selected].id)]={"yaw":yaw,"pitch":pitch,"distance":distance}
	if save_state.is_valid() and not save_state.call(state.duplicate(true)):
		status.text=t("观测还没存好，请再试一次。","Could not save this view. Please try again.");return false
	dirty=false;status.text="";return true
func toggle_selector()->void:
	if not _enabled():return
	if is_instance_valid(selector):_fold_selector();return
	dragging=false
	selector=Control.new();selector.name="StarChartSelection";UI.place(selector,self,Rect2(900,186,624,580))
	UI.paper_leaf(selector,Rect2(0,0,624,580))
	for i in entries.size():
		var row:Dictionary=entries[i]
		var b:=UI.ink_action(selector,str(row["en" if locale=="en" else "zh"]),Rect2(34,30+i*56,556,48),select_target.bind(i))
		b.name="ChooseNebula_"+str(row.id)
		if i==selected:b.grab_focus()
	var entry:Dictionary=entries[selected]
	var info:=UI.body(selector,str(entry.credit)+" · "+str(entry.license)+"\n\nNASA/GSFC/SVS · Ernie Wright\n"+t("星云纵深为游戏空间重建。","Nebula depth is an artistic reconstruction."),Rect2(34,330,556,156),19)
	info.name="ModelSourceCredit"
	var link:=LinkButton.new();link.text=t("原始资料 ↗","Original data ↗");link.uri=str(entry.source)
	link.add_theme_font_override("font",UI.ACTION_FONT);link.add_theme_font_size_override("font_size",21)
	UI.place(link,selector,Rect2(34,509,320,40))
	UI.ink_action(selector,"×",Rect2(544,509,44,40),_fold_selector)
func select_target(index:int)->void:
	if not _enabled() or not persist():return
	selected=clampi(index,0,entries.size()-1);_load_target();dirty=true;persist();_fold_selector()
func _fold_selector()->void:
	if is_instance_valid(selector):remove_child(selector);selector.queue_free()
	selector=null;plane.grab_focus()
func request_close()->void:
	if is_instance_valid(selector):_fold_selector();return
	if snapshot_busy or not persist():return
	dragging=false;closed.emit.call_deferred()
func checkpoint_for_quit()->bool:return not snapshot_busy and persist()
func capture_image()->Image:
	if snapshot_busy:return null
	snapshot_busy=true;dragging=false
	render.size=Vector2i(3840,2160)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var pixels:Image=render.get_texture().get_image()
	snapshot_busy=false
	return pixels
func refresh_language(language:String)->void:
	locale=language
	get_node("FindStarChart").text=t("寻找星图","Find a nebula")
	if is_instance_valid(selector):_fold_selector()
func photo_metadata()->Dictionary:
	var e:Dictionary=entries[_closest_target()]
	return {"sources":entries.duplicate(true),"source":e.source,"credit":e.credit,"license":e.license,"background_source":"https://svs.gsfc.nasa.gov/3895/","background_credit":"NASA/Goddard Space Flight Center Scientific Visualization Studio; Ernie Wright","treatment":"Photo-derived three-dimensional cloud surfaces in a 360-degree sky. Reconstructed depth and enlarged apparent size are artistic, not measured tomography or true astronomical coordinates. Source photographs are unchanged.","telescope":true,"object":e.id,"yaw":yaw,"pitch":pitch,"distance":distance,"render_size":[render.size.x,render.size.y]}

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:dragging=false
