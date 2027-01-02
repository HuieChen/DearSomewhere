extends Control
## Hold a landscape print against the same street. The existing viewfinder
## still owns pan, zoom, focus and shutter. Never bake the tracing into a shot.
const UI=preload("res://scripts/ui/field_tool_ui.gd")
const Light=preload("res://scripts/rebuild/street_atmosphere.gd")
const Metadata=preload("res://scripts/ui/media_metadata.gd")
const SIZE:=Vector2(1600,900)
const SAFE:=Rect2(52,172,1496,500)
const OPACITY:=[.4,.65,.2]
const TOLERANCE:=14.0
# Pairs measured on the 640-pixel-tall supplied panoramas. No hands on a
# clock, water jets, clouds, signs carried by a character or other moving props.
const POINTS:={
	"post_office":["postal",Vector2(2190,226),Vector2(2529,221),"信封和小屋顶","Envelope and dormer"],
	"bookstore":["postal",Vector2(3908,152),Vector2(4106,274),"阁楼和屋檐","Loft and eaves"],
	"chess_stall":["postal",Vector2(381,281),Vector2(771,254),"棋盘和右边的杆子","Chessboard and right post"],
	"tarot_shop":["coastal",Vector2(502,182),Vector2(704,299),"壶盖和窗框","Lid and window"],
	"record_store":["coastal",Vector2(2335,213),Vector2(2513,323),"唱片和招牌","Record and shop sign"],
	"statue":["coastal",Vector2(4280,206),Vector2(4228,315),"石像的头和底座","Statue and pedestal"],
	"community_center":["community",Vector2(2184,205),Vector2(2360,267),"钟面和招牌","Clock and sign"],
	"grocery":["community",Vector2(4195,182),Vector2(4455,258),"屋檐和右窗","Eaves and right window"],
	"market":["community",Vector2(6297,312),Vector2(6485,292),"棚顶两角","Awning corners"],
	"food_truck":["community",Vector2(7970,243),Vector2(8326,293),"车顶和挡风玻璃","Roof and windscreen"],
	"residential":["residential",Vector2(2140,166),Vector2(2422,259),"屋檐和阳台","Eaves and balcony"],
	"lookout":["residential",Vector2(4233,322),Vector2(4724,331),"伞尖和镜筒","Parasol and telescope"],
	"bus_stop":["residential",Vector2(6359,278),Vector2(6788,321),"站牌和雨棚","Bus sign and shelter"]
}
var camera:Control
var road:Control
var start_button:Button
var _opacity:Button
var _guide:Button
var _label:Label
var _trace:Control
var _place:=""
var _source:=""
var _photo:Texture2D
var _pose:Dictionary={}
var _density:=0
var _shift:=Vector2.ZERO
var _factor:=1.0
var _angle:=0

func attach(view:Control,street:Control)->void:
	camera=view
	road=street
	_place=Metadata.location_id(camera.location_caption)
	name="RetakeTools"
	mouse_filter=MOUSE_FILTER_IGNORE
	camera._place(self,camera.canvas,Rect2(Vector2.ZERO,SIZE))
	_trace=Control.new()
	_trace.name="PrintAgainstStreet"
	_trace.mouse_filter=MOUSE_FILTER_IGNORE
	camera._place(_trace,camera.canvas,Rect2(Vector2.ZERO,SIZE))
	camera.canvas.move_child(_trace,0)
	_trace.pivot_offset=SIZE*.5
	_trace.draw.connect(_draw_print)
	_trace.hide()
	hide()
	set_process(false)
	start_button=UI.button(camera._review,camera._t("对照重拍","Retake here"),Rect2(990,22,225,48),23)
	start_button.name="RetakePhoto"
	start_button.pressed.connect(_begin)
	start_button.hide()
	_opacity=UI.button(self,"",Rect2(1020,124,158,38),19)
	_opacity.name="PrintOpacity"
	_opacity.pressed.connect(func():_set_density((_density+1)%OPACITY.size()))
	_guide=UI.button(self,camera._t("参照点","Guides"),Rect2(1190,124,116,38),19)
	_guide.name="PrintGuides"
	_guide.toggle_mode=true
	_guide.toggled.connect(func(_on:bool):_update_hint();_trace.queue_redraw())
	var back:=UI.button(self,camera._t("收起旧照","Put away"),Rect2(1318,124,136,38),19)
	back.name="PutAwayPhoto"
	back.pressed.connect(put_away)
	_label=UI.label(self,"",Rect2(474,662,652,38),21,HORIZONTAL_ALIGNMENT_CENTER)
	camera.canvas.get_node("ResetComposition").pressed.connect(func():
		if visible:_turn(0))

func _period()->int:
	var light:=Light.time_pair(road.display_minute)
	return int(light.x if light.z<.5 else light.y)

func _frame()->Dictionary:
	var world:Control=road.world
	return {"v":1,"street":road.family,"light":_period(),"x":world.position.x,"y":world.position.y,"zoom":world.scale.x}

static func points(place:String,frame:Dictionary)->PackedVector2Array:
	var pair:Array=POINTS[place]
	var at:=Vector2(frame.x,frame.y)
	var scale_px:=1.5*float(frame.zoom)
	return PackedVector2Array([at+pair[1]*scale_px,at+pair[2]*scale_px])

func _usable(frame:Variant)->bool:
	if not frame is Dictionary or not POINTS.has(_place) or not frame.get("street") is String:return false
	for key:String in ["v","light","x","y","zoom"]:
		var value:Variant=frame.get(key)
		if not (value is int or value is float) or not is_finite(value):return false
	if frame.v!=1 or POINTS[_place][0]!=road.family or frame.street!=road.family or frame.light!=_period():return false
	if frame.zoom<1 or frame.zoom>1.801:return false
	for point in points(_place,frame):
		if not SAFE.has_point(point):return false
	return true

func offer(path:String,pixels:Texture2D,metadata:Dictionary)->void:
	start_button.hide()
	_pose={}
	if camera.instant_format or absf(pixels.get_size().aspect()-SIZE.aspect())>.005:return
	if metadata.get("telescope",false) or Metadata.location_key(metadata)!="place:"+_place:return
	if not _usable(metadata.get("street_frame")):return
	_pose=metadata.street_frame
	_source=path.get_file()
	start_button.show()

func exposure(pixels:Vector2i,actor:bool)->Dictionary:
	if absf(Vector2(pixels).aspect()-SIZE.aspect())>.005:return {}
	var stamp:={}
	var pose:=_frame()
	if not actor and _usable(pose):stamp.street_frame=pose
	if visible and _usable(_pose) and aligned(pose):stamp.retake_of=_source
	return stamp

func _begin()->void:
	if not start_button.visible or camera._album_busy or camera._closing:return
	if not _usable(_pose):
		start_button.hide()
		return
	camera._leave_review()
	if camera._review.visible:return # An unsaved caption stays on its paper.
	_photo=camera._review_paper.image
	_guide.button_pressed=false
	_set_density(0)
	show()
	_trace.show()
	preload("res://scripts/ui/paper_presentation.gd").fade_in(_trace)
	_turn(0)
	set_process(true)

func put_away()->void:
	if not visible:return
	set_process(false)
	_trace.hide()
	_photo=null
	hide()
	camera._stop_pan()
	camera.shutter.grab_focus()

func _set_density(index:int)->void:
	_density=index
	_opacity.text=camera._t("叠影 ","Print ")+str(roundi(OPACITY[index]*100))+"%"
	_trace.queue_redraw()

func turn_key(event:InputEventKey,code:int)->bool:
	if code not in [KEY_Q,KEY_E] or event.ctrl_pressed or event.alt_pressed or event.meta_pressed:return false
	if event.pressed and not event.echo:_turn(_angle+(-1 if code==KEY_Q else 1))
	return true

func _turn(degrees:int)->void:
	_angle=clampi(degrees,-4,4)
	_trace.rotation_degrees=_angle
	_update_hint()
	_trace.queue_redraw()

func aligned(current:Dictionary)->bool:
	var target:=points(_place,_pose)
	var live:=points(_place,current)
	for i in 2:
		if (_trace.get_transform()*target[i]).distance_to(live[i])>TOLERANCE:return false
	return true

func _process(_delta:float)->void:
	_label.visible=not camera._print_clip.visible
	var world:Control=road.world
	if world.position==_shift and world.scale.x==_factor:return
	_update_hint()

func _update_hint()->void:
	var pose:=_frame()
	_shift=Vector2(pose.x,pose.y)
	_factor=pose.zoom
	var hint:String=camera._t("拖动取景，滚轮缩放 · Q / E 轻转旧照","Drag to frame · Scroll to zoom · Q / E to tilt the print")
	if _guide.button_pressed:
		# Distances in the finder remain meaningful when two exposures use
		# different zoom increments, even at the far end of the panorama.
		var older:=points(_place,_pose)
		var live:=points(_place,pose)
		var delta:=(older[0]+older[1]-live[0]-live[1])*.5
		var spacing:=older[0].distance_to(older[1])-live[0].distance_to(live[1])
		if _angle!=0:hint=camera._t("把旧照转正 · Q / E","Level the print · Q / E")
		elif absf(spacing)>TOLERANCE*2:
			hint=camera._t("再拉近一点","Zoom in") if spacing>0 else camera._t("再拉远一点","Zoom out")
		elif absf(delta.x)>absf(delta.y):
			hint=camera._t("把街景往右拖","Drag the street right") if delta.x>0 else camera._t("把街景往左拖","Drag the street left")
		else:hint=camera._t("把街景往下拖","Drag the street down") if delta.y>0 else camera._t("把街景往上拖","Drag the street up")
	if aligned(pose):
		hint=POINTS[_place][3+int(camera.locale=="en")]+camera._t("都对上了"," line up")
	_label.text=hint

func _draw_print()->void:
	if _photo==null:return
	# Fade out above the street figures, even in a zoomed or lowered framing.
	# A courier or a resident (including Siri) cannot appear twice in the view.
	var edge:=clampf(float(_pose.y)+514.0*float(_pose.zoom),0,SIZE.y)
	var fade:=maxf(0,edge-68)
	var tint:=Color(1,1,1,OPACITY[_density])
	for band in 2:
		var top:=0.0 if band==0 else fade
		var bottom:=fade if band==0 else edge
		if top>=bottom:continue
		var v:=PackedVector2Array([Vector2(0,top),Vector2(SIZE.x,top),Vector2(SIZE.x,bottom),Vector2(0,bottom)])
		var uv:=PackedVector2Array()
		for p in v:uv.append(p/SIZE)
		var low:=tint if band==0 else Color(1,1,1,0)
		_trace.draw_polygon(v,PackedColorArray([tint,tint,low,low]),uv,_photo)
	if _guide.button_pressed:
		for point in points(_place,_pose):
			for sign_x in [-1,1]:
				var offset:=Vector2(22*sign_x,0)
				_trace.draw_line(point+offset,point+offset*.55,UI.DARK,5,true)
				_trace.draw_line(point+offset,point+offset*.55,UI.IVORY,2,true)
