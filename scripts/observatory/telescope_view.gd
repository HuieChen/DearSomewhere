extends Control
## Full canvas observation, independent from the game's 1600px UI canvas.
signal closed
signal interface_visibility_changed(hidden:bool)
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
var object_title:Label
var chrome:Control
var instruments:Control
var restore_hint:Label
var hint_tween:Tween
var ui_hidden:=false
var explanation:Control
var catalog_page:=0
var dragging:=false
var yaw:=0.0
var pitch:=.12
var distance:=49.0
const TRAVEL_SPEED:=18.0
const CRUISE_SPEED:=34.0
const CLOSE_SPEED:=15.0
const WHEEL_STEP:=3.1
var fixed_mount:=false
var mount_action:Button
const EXPOSURE_SIZE:=Vector2i(3840,2160)
var powered_time:=0.0
var drive_direction:=0
const EDGE_BRAKING_DISTANCE:=12.0
const TRAVEL_RESPONSE:=16.0
var travel:=Vector3.ZERO
var route_offset:=Vector3.ZERO
var station:=0.0
var station_goal:=0.0
var station_velocity:=0.0
var forward_held:=false
var back_held:=false
var left_held:=false
var right_held:=false
var lateral_speed:=0.0
const STRAFE_SPEED:=18.0
const STRAFE_LIMIT:=84.0
var press_seconds:=0.0
var pointer_travel:=false
var drag_span:=0.0
var pending_pan:=Vector2.ZERO
var gliding:=false
var flow_seconds:=0.0
var since_flow_frame:=0.0
var transition:TextureRect
var finder_frame:SubViewport
var fade:Tween
var travel_hint:Label
var dirty:=false
var snapshot_busy:=false
var view_changed_at:=0
const Light=preload("res://scripts/ui/lamplight.gd")
var tracers:Control
var streak_age:=-1.0
var next_crossing:=0
var cruise_time:=0.0
var travel_labels:Array[Control]=[]
var travel_bar:Control
const CROSSINGS:=[54.0, 232.0]

func t(zh:String,en:String)->String:return en if locale=="en" else zh
func _ready()->void:
	name="TelescopeObservation";mouse_filter=MOUSE_FILTER_IGNORE
	state=state.duplicate(true)
	fixed_mount=state.get("fixed_mount",false)==true
	if not state.get("orbits",{}) is Dictionary:state.orbits={}
	state.get_or_add("orbits",{})
	selected=clampi(int(state.get("selected",0)),0,entries.size()-1)
	render=SubViewport.new();render.name="Nebula4K";render.size=_preview_size()
	render.own_world_3d=true;render.msaa_3d=Viewport.MSAA_DISABLED
	render.render_target_update_mode=SubViewport.UPDATE_ONCE;add_child(render)
	space=Space.new();render.add_child(space)
	plane=TextureRect.new();plane.name="PanoramicSky";plane.texture=render.get_texture()
	plane.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;plane.texture_filter=TEXTURE_FILTER_LINEAR
	plane.mouse_default_cursor_shape=CURSOR_DRAG;plane.focus_mode=FOCUS_ALL
	UI.place(plane,self,Rect2(0,0,1600,900));plane.gui_input.connect(_sky_input)
	plane.set_meta("owns_interaction_feedback",true)
	# Lens effects live outside the scientific viewport and never touch the
	# 4K capture, the survey texture or the camera transform.
	tracers=Control.new()
	tracers.name="PassingPair"
	tracers.mouse_filter=MOUSE_FILTER_IGNORE
	UI.place(tracers,self,Rect2(0,0,1600,900))
	tracers.draw.connect(_draw_pair)
	chrome=Control.new();chrome.name="ObservationInterface";chrome.mouse_filter=MOUSE_FILTER_IGNORE
	UI.place(chrome,self,Rect2(0,0,1600,900))
	# The eyepiece belongs to the instrument, never to an exposure.
	var falloff:=GradientTexture2D.new()
	falloff.fill=GradientTexture2D.FILL_RADIAL
	falloff.fill_from=Vector2(.5,.5)
	falloff.fill_to=Vector2(1,1)
	falloff.gradient=Gradient.new()
	falloff.gradient.offsets=PackedFloat32Array([0,.44,.76,1.0])
	falloff.gradient.colors=PackedColorArray([Color("05092000"),Color("05092000"),Color("06092142"),Color("020519cc")])
	var glass:=TextureRect.new()
	glass.name="Eyepiece"
	glass.texture=falloff
	glass.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	glass.mouse_filter=MOUSE_FILTER_IGNORE
	UI.place(glass,chrome,Rect2(0,0,1600,900))
	glass.draw.connect(func():
		if not fixed_mount:return
		var center:=Vector2(800,450)
		var brass:=Color("f1dcb2",.52)
		for side in 4:
			var angle:=float(side)*PI*.5
			glass.draw_arc(center,360,angle-.19,angle+.19,32,Color(brass,.24),1.0,true)
			for i in range(-4,5):
				var radial:=Vector2.from_angle(angle+float(i)*.042)
				glass.draw_line(center+radial*(346 if i==0 else 354),center+radial*360,brass,1.35,true)
		var ratio:=tan(deg_to_rad(49.0)*.5)/tan(deg_to_rad(distance)*.5)
		glass.draw_string(glass.get_theme_default_font(),Vector2(755,128),"%.2f ×"%ratio,HORIZONTAL_ALIGNMENT_CENTER,90,17,Color("fff1d9",.85)))
	# This group folds under the chart. The camera can still remember and
	# restore each key's visibility independently when opened over a chart.
	instruments=Control.new()
	instruments.name="InstrumentKeys"
	instruments.mouse_filter=MOUSE_FILTER_IGNORE
	UI.place(instruments,chrome,Rect2(0,0,1600,900))
	mount_action=UI.paper_action(instruments,"",Rect2(1250,600,280,52),toggle_mount)
	mount_action.name="TrackSky"
	var hide_ui:=UI.paper_action(instruments,t("隐藏界面","Hide interface"),Rect2(1250,665,280,52),hide_interface)
	hide_ui.name="HideObservationUI"
	var explain:=UI.paper_action(instruments,t("讲解与图源","Notes & credits"),Rect2(1250,730,280,52),toggle_explanation)
	explain.name="ExplainNebula"
	var find:=UI.paper_action(instruments,t("寻找星图","Find a nebula"),Rect2(1250,795,280,58),toggle_selector)
	find.name="FindStarChart"
	var back:=UI.tool_close(instruments,Vector2(1462,156),request_close)
	back.name="LeaveTelescope"
	# Hang the graduations directly on the existing controls. They fade with
	# the finder, never with the photographed field of stars.
	for key:Button in [mount_action,hide_ui,explain,find,back]:
		_engrave(key)
	# Feather the lower corner under the name. The shade belongs to chrome,
	# never to the optical viewport or a saved exposure.
	var gradient:=GradientTexture2D.new()
	gradient.fill=GradientTexture2D.FILL_RADIAL
	gradient.fill_from=Vector2(0,.98)
	gradient.fill_to=Vector2(.98,.98)
	gradient.gradient=Gradient.new()
	gradient.gradient.offsets=PackedFloat32Array([0,.48,1])
	gradient.gradient.colors=PackedColorArray([Color("070e20df"),Color("070e20b7"),Color("070e2000")])
	var shade:=TextureRect.new()
	shade.texture=gradient
	shade.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter=MOUSE_FILTER_IGNORE
	UI.place(shade,chrome,Rect2(0,538,960,362))
	status=UI.label(chrome,"",Rect2(54,718,820,40),22,Color("ece7d9"))
	object_title=UI.label(chrome,"",Rect2(54,762,820,50),31,Color("ffe5b6"))
	object_title.name="ObservationTitle"
	travel_hint=UI.label(chrome,"",Rect2(54,819,830,42),21,Color("ece7d9"))
	travel_hint.mouse_filter=MOUSE_FILTER_IGNORE
	travel_hint.add_theme_color_override("font_shadow_color",Color.BLACK)
	travel_hint.add_theme_constant_override("shadow_offset_y",1)
	restore_hint=UI.label(self,t("右键或 E 恢复界面","Right-click or press E to restore"),Rect2(400,818,800,48),24,Color("eee6d6"))
	restore_hint.name="RestoreObservationHint";restore_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	restore_hint.add_theme_color_override("font_shadow_color",Color.BLACK);restore_hint.add_theme_constant_override("shadow_offset_y",2)
	restore_hint.hide()
	# Host camera composition hides the existing HideObservationUI action.
	# Keep all of the local caption and mount controls out of its finder.
	var sync_finder:=func():
		for item:Control in [mount_action,shade,status,object_title,travel_hint]:
			item.visible=hide_ui.visible and instruments.visible
	hide_ui.visibility_changed.connect(sync_finder)
	instruments.visibility_changed.connect(sync_finder)
	travel_labels.assign([mount_action,hide_ui,explain,find,shade,object_title,travel_hint])
	_load_target();plane.grab_focus()

func _engrave(key:Button)->void:
	var close:=key.name=="LeaveTelescope"
	for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		var face:=StyleBoxFlat.new()
		var bright:bool=state in ["hover","focus"]
		var held:bool=state in ["pressed","hover_pressed"]
		face.bg_color=Color("0d1b2bd9") if not bright else Color("28415aee")
		if state=="focus":face.bg_color=Color("4662846b")
		if held:face.bg_color=Color("654936eb")
		face.set_corner_radius_all(30 if close else 6)
		face.content_margin_left=0 if close else 58
		face.content_margin_right=0 if close else 14
		face.border_color=Color("f4d290") if bright or held else Color("ccb68994")
		face.set_border_width_all(2 if bright else 1)
		key.add_theme_stylebox_override(state,face)
		key.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",Color("ffedc9"))
	if close:return
	key.add_theme_font_size_override("font_size",24)
	UI.fit_action(key,24,19)
	key.draw.connect(func():
		var p:=Vector2(31,key.size.y*.5)
		var brass:=Color("f1ce88")
		match key.name:
			"TrackSky":
				key.draw_arc(p,11,0,TAU,32,brass,1.8,true)
				for a in 4:
					var dir:=Vector2.from_angle(PI*.5*a)
					key.draw_line(p+dir*7,p+dir*16,brass,2,true)
				if fixed_mount:key.draw_circle(p,4,brass,true,-1,true)
			"HideObservationUI":
				for sx in [-1,1]:
					for sy in [-1,1]:
						var at:=p+Vector2(13*sx,10*sy)
						key.draw_polyline(PackedVector2Array([at-Vector2(7*sx,0),at,at-Vector2(0,6*sy)]),brass,2,true)
			"ExplainNebula":
				key.draw_rect(Rect2(p-Vector2(10,13),Vector2(20,26)),brass,false,2,true)
				for i in 3:
					var at:=p+Vector2(-6,-6+6*i)
					key.draw_line(at,at+Vector2(9 if i==2 else 12,0),brass,1.6,true)
			"FindStarChart":
				var points:=PackedVector2Array([p+Vector2(-13,6),p+Vector2(-5,-8),p+Vector2(4,4),p+Vector2(14,-8)])
				key.draw_polyline(points,brass,1.6,true)
				for dot in points:key.draw_circle(dot,3.1,brass,true,-1,true)
		return)

# Use the actual display density while steering. Allocate full resolution
# only for an exposure, never on a press or release of a flight control.
func _preview_size()->Vector2i:
	var pixels:=get_window().size
	var units:=clampi(mini(pixels.x/16,pixels.y/9),72,120)
	return Vector2i(16,9)*units

func _load_target()->void:
	_clear_traces()
	dragging=false
	var orbit:Variant=state.orbits.get(str(entries[selected].id),{})
	if not orbit is Dictionary:orbit={}
	var aim:Vector2=space.heading(selected)
	yaw=float(orbit.get("yaw",aim.x));pitch=clampf(float(orbit.get("pitch",aim.y)),-1.48,1.48)
	distance=clampf(float(orbit.get("distance",49.0)),Space.MIN_FOV,Space.MAX_FOV)
	space.build(entries[selected])
	station=0.0
	route_offset=Vector3.ZERO
	var saved:Variant=orbit.get("travel",[])
	if saved is Array and saved.size()==3 and saved.all(func(v):return (v is float or v is int) and is_finite(float(v))):
		var previous:=Vector3(saved[0],saved[1],saved[2])
		station=maxf(float(orbit.get("station",space.closest_station(previous))),Space.RETREAT)
		if not is_finite(station):station=0.0
		route_offset=previous-space.route_position(station)
		var saved_offset:Variant=orbit.get("route_offset")
		if orbit.get("route_version",1)==2 and saved_offset is Array and saved_offset.size()==3 and saved_offset.all(func(v):return (v is int or v is float) and is_finite(v)):
			route_offset=Vector3(saved_offset[0],saved_offset[1],saved_offset[2])
	next_crossing=0
	while next_crossing<CROSSINGS.size() and station>=CROSSINGS[next_crossing]:
		next_crossing+=1
	station_goal=station
	station_velocity=0.0
	lateral_speed=0.0
	left_held=false
	right_held=false
	powered_time=0.0
	drive_direction=0
	gliding=false
	_camera()
	_update_title()

func _camera()->void:
	travel=space.route_position(station)+route_offset
	var tangent:Vector3=(space.route_local(station+0.4)-space.route_local(station-0.4)).normalized()
	# The mount tracks the player's chosen sky direction, independent
	# of the flight path. Parallax comes solely from translation.
	space.pose(yaw,pitch,distance,station,route_offset)
	var velocity:Vector3=space.target_frame*(tangent*station_velocity+Vector3.RIGHT*lateral_speed)
	space.expose_motion(velocity.normalized(),velocity.length())
	_request_render()
func _request_render()->void:
	render.render_target_update_mode=SubViewport.UPDATE_ONCE
func _update_title()->void:
	object_title.text=str(entries[selected]["en" if locale=="en" else "zh"])
	chrome.get_node("Eyepiece").queue_redraw()
	mount_action.text=t("恢复穿行","Resume travel") if fixed_mount else t("定点观测","Hold position")
	UI.fit_action(mount_action,24,19)
	if fixed_mount:
		travel_hint.text=t("定点观测 · 拖动寻星 · 滚轮调节倍率","Mount fixed · Drag to aim · Wheel to zoom")
	else:
		travel_hint.text=t("拖动环顾 · 长按前行 · 滚轮或 W / S 往返 · A / D 横移","Drag to look · Hold to fly · Wheel or W / S to travel · A / D to strafe")

func toggle_mount()->void:
	if not _enabled() or ui_hidden or is_instance_valid(selector) or is_instance_valid(explanation):return
	_stop_travel()
	fixed_mount=not fixed_mount
	state.fixed_mount=fixed_mount
	dirty=true
	_update_title()
	persist()
	plane.grab_focus()

func _enabled()->bool:return not snapshot_busy and (not available.is_valid() or available.call())
# Match the apparent motion at the optical centre to the pointer in canvas
# pixels. A narrow lens needs a smaller angle for the same framing change.
func radians_per_pixel()->float:
	return 2.0*tan(deg_to_rad(distance)*.5)/maxf(1.0,plane.size.y)

func pan(delta:Vector2)->void:
	var angle:=delta*radians_per_pixel()
	yaw=wrapf(yaw-angle.x,-PI,PI);pitch=clampf(pitch+angle.y,-1.48,1.48)
	dirty=true;view_changed_at=Time.get_ticks_msec();_camera()
# Free travel moves the observer. The locked mount changes field of view instead.
func magnify(amount:float)->void:
	distance=clampf(distance*exp(-amount*.9),Space.MIN_FOV,Space.MAX_FOV)
	if fixed_mount:chrome.get_node("Eyepiece").queue_redraw()
	dirty=true
	_camera()

func reset_view()->void:
	next_crossing=0
	_clear_traces()
	var aim:Vector2=space.heading(selected)
	_stop_travel()
	yaw=aim.x;pitch=aim.y;distance=49;station=0;station_goal=0;route_offset=Vector3.ZERO;dirty=true;_camera()

func _input(event:InputEvent)->void:
	if not is_node_ready():return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		if not _enabled():return
		if ui_hidden or is_instance_valid(selector) or is_instance_valid(explanation):
			request_close()
		elif gliding or dragging or forward_held or back_held or left_held or right_held:
			_stop_travel()
		else:return
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey:return
	const TRAVEL_KEYS=[KEY_W,KEY_A,KEY_S,KEY_D]
	var code:Key=event.keycode if event.keycode in TRAVEL_KEYS else event.physical_keycode
	if code not in TRAVEL_KEYS:return
	if fixed_mount or not _enabled() or is_instance_valid(selector) or is_instance_valid(explanation):return
	if event.pressed and (event.alt_pressed or event.ctrl_pressed or event.meta_pressed):return
	get_viewport().set_input_as_handled()
	if event.echo:return
	if code==KEY_A or code==KEY_D:
		if code==KEY_A:left_held=event.pressed
		else:right_held=event.pressed
		if event.pressed:
			gliding=true
			# Preserve a small impulse even on a press and release between draws.
			if absf(lateral_speed)<.01:lateral_speed=(int(right_held)-int(left_held))*3.0
		return
	var was_moving:=forward_held or back_held
	if code==KEY_W:forward_held=event.pressed
	else:back_held=event.pressed
	if event.pressed and not was_moving:
		# Even a tap between frames gets a small destination. The lens eases into it.
		_advance_goal(.42 if forward_held else -.42)

func _advance_goal(step:float)->void:
	if step>=0:
		station_goal+=step
	else:
		var remaining:=maxf(0,station_goal-Space.RETREAT)
		station_goal=maxf(Space.RETREAT,station_goal+step*minf(1,remaining/EDGE_BRAKING_DISTANCE))
	gliding=true

func _glide(delta:float)->void:
	if fixed_mount:return
	if dragging and drag_span<5.0:
		press_seconds+=delta
		pointer_travel=press_seconds>=.28
	var axis:=int(forward_held or pointer_travel)-int(back_held)
	var side:=int(right_held)-int(left_held)
	if axis==0 and side==0 and not gliding:return
	if drive_direction!=axis:
		if drive_direction!=0 and absf(station_velocity)>1.0:
			# Bring the target within a short coast. The initial braking
			# velocity still equals the incoming velocity, even on reversal.
			station_goal=maxf(Space.RETREAT,station+station_velocity*.045)
		drive_direction=axis
		powered_time=0.0
	# Do not pay back a long frame with a visible jump.
	var elapsed:=minf(delta,.034)
	var steps:=maxi(1,ceili(elapsed*120.0))
	var dt:=elapsed/steps
	# Smooth acceleration on a sustained press. A stronger brake preserves
	# precision after cruising, without jumping the camera on a release.
	var response:=TRAVEL_RESPONSE if axis!=0 else 22.0
	var decay:=exp(-response*dt)
	var before:=station
	var was_lateral:=lateral_speed
	var across:Vector3=space.target_frame.x
	for i in steps:
		# Use the chart's fixed transverse axis even while looking back. Saved
		# offsets in the other two dimensions remain untouched.
		if side!=0 or lateral_speed!=0.0:
			var x:=route_offset.dot(across)
			var limit:=STRAFE_LIMIT*lerpf(.32,1.0,smoothstep(55.0,200.0,station))
			var brake:=smoothstep(0.0,10.0,limit-x*side)
			var target:=side*STRAFE_SPEED*brake
			var rate:=8.0 if side!=0 else 15.0
			var change:=(target-lateral_speed)*(1.0-exp(-rate*dt))
			route_offset+=across*(target*dt-change/rate)
			lateral_speed+=change
			if absf(lateral_speed)<.01:lateral_speed=0.0
		if axis!=0:
			var t:=powered_time+dt*.5
			powered_time+=dt
			var pace:=lerpf(TRAVEL_SPEED,CRUISE_SPEED,smoothstep(.45,2.35,t))
			# Give the enlarged photograph and its transition into the
			# structure more viewing time, in both directions.
			var near_subject:=smoothstep(68,148,station)*(1.0-smoothstep(164,244,station))
			var speed:=lerpf(pace,minf(pace,CLOSE_SPEED),near_subject)
			_advance_goal(speed*smoothstep(0,.24,t)*axis*dt)
		var offset:=station-station_goal
		var slope:=station_velocity+response*offset
		station=station_goal+(offset+slope*dt)*decay
		station_velocity=(station_velocity-response*slope*dt)*decay
	# Cross a threshold, not a timer. A short reversal at the same spot
	# must not replay the pair. A deliberate return can reveal it again.
	if next_crossing>0 and station<CROSSINGS[next_crossing-1]-32.0:
		next_crossing-=1
	if next_crossing<CROSSINGS.size() and before<CROSSINGS[next_crossing] and station>=CROSSINGS[next_crossing]:
		next_crossing+=1
		streak_age=0.0
	var settled:=absf(station-station_goal)<.006 and absf(station_velocity)<.07
	if settled:
		station=station_goal
		station_velocity=0.0
	if station!=before or lateral_speed!=0.0 or was_lateral!=0.0 or (settled and gliding):
		dirty=true
		_camera()
	if settled and axis==0 and side==0 and lateral_speed==0.0 and gliding:
		gliding=false
		persist()

func _stop_travel()->bool:
	pointer_travel=false
	dragging=false
	if not forward_held and not back_held and not left_held and not right_held and not gliding:return true
	left_held=false
	right_held=false
	lateral_speed=0.0
	forward_held=false
	back_held=false
	station_goal=station
	station_velocity=0.0
	drive_direction=0
	powered_time=0.0
	gliding=false
	_camera()
	return persist()
func _sky_input(event:InputEvent)->void:
	if not _enabled() or is_instance_valid(selector) or is_instance_valid(explanation):dragging=false;return
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			dragging=event.pressed
			pointer_travel=false;press_seconds=0.0;drag_span=0.0
			pending_pan=Vector2.ZERO
			if dragging:plane.grab_focus()
			elif not gliding:persist()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var amount:float=event.factor if event.factor>0 else 1.0
			var direction:=1.0 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1.0
			if fixed_mount:
				magnify(direction*minf(amount,3.0)*.115)
				view_changed_at=Time.get_ticks_msec()
			else:
				# Never coast in the old direction when the player reverses the wheel.
				if (station_goal-station)*direction<0.0:
					station_goal=station
					station_velocity=0
				var pending:=maxf(0.0,(station_goal-station)*direction)
				var step:=minf(amount*WHEEL_STEP,maxf(0.0,6.0-pending))
				if step>0.0:_advance_goal(direction*step)
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		if not event.button_mask&MOUSE_BUTTON_MASK_LEFT:dragging=false;pointer_travel=false;return
		pending_pan+=event.relative
		drag_span=maxf(drag_span,pending_pan.length())
		if drag_span>=3:
			drag_span=5
			pan(pending_pan)
			pending_pan=Vector2.ZERO
		accept_event()
	elif event is InputEventKey and event.pressed and event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
		pan({KEY_LEFT:Vector2(-22,0),KEY_RIGHT:Vector2(22,0),KEY_UP:Vector2(0,-22),KEY_DOWN:Vector2(0,22)}[event.keycode])
		persist();accept_event()

func _exit_tree()->void:
	# The toolbar belongs to the street and survives this eyepiece.
	if is_instance_valid(travel_bar):travel_bar.modulate.a=1.0

func _dim_labels(alpha:float)->void:
	for item in travel_labels:item.modulate.a=alpha
	if is_instance_valid(travel_bar):travel_bar.modulate.a=alpha

func _clear_traces()->void:
	if streak_age>=0.0:
		streak_age=-1.0
		tracers.queue_redraw()
	if cruise_time>0.0:
		cruise_time=0.0
		_dim_labels(1.0)

func _flight_light(delta:float)->void:
	if fixed_mount or is_instance_valid(selector) or is_instance_valid(explanation) or not is_visible_in_tree():
		_clear_traces()
		return
	if streak_age>=0.0:
		streak_age+=minf(.05,delta)
		if streak_age>1.65:streak_age=-1.0
		tracers.queue_redraw()
	# Keep close, errors and keyboard navigation available throughout.
	# A pointer going for the controls restores them before it reaches them.
	var mouse:=get_local_mouse_position()
	var reading:=mouse.x>1180 and mouse.y>537
	if travel_bar and (mouse.y<148 or (mouse.x<595 and mouse.y<405)):reading=true
	reading=reading and Rect2(Vector2.ONE,size-Vector2.ONE).has_point(mouse)
	var focus:=get_viewport().gui_get_focus_owner()
	# Bring the controls back on release, without waiting for the glide
	# to brake all the way to rest. Wheel travel has no release event.
	var driving:=forward_held or back_held or pointer_travel or absf(station_goal-station)>2.0
	var travelling:=driving and absf(station_velocity)>5.0 and not reading and (focus==null or focus==plane)
	var previous:=cruise_time
	cruise_time=clampf(cruise_time+delta*(1.0 if travelling else -5.0),0,1)
	if reading or (focus!=null and focus!=plane):cruise_time=0.0
	if previous!=cruise_time:
		_dim_labels(1.0-smoothstep(.28,1.0,cruise_time))

func _draw_pair()->void:
	if streak_age<0.0:return
	# Use sky coordinates so the pair leaves the field if Anne looks away.
	# The cooler, fainter second trail arrives a little after its companion.
	var axes:Basis=space.camera.basis.inverse()*space.target_frame
	var lens:=450.0/tan(deg_to_rad(distance)*.5)
	var mirror:float=-1.0 if (selected+next_crossing)%2==0 else 1.0
	for j in 2:
		var f:float=(streak_age-j*.34)/(1.18+j*.1)
		if f<=0 or f>=1:continue
		var alive:=smoothstep(0,.19,f)*(1.0-smoothstep(.63,1.0,f))
		var start:=Vector3(mirror*(.66-.04*j),.35-.047*j,1.0)
		var path:=Vector3(-mirror*(.95-j*.12),-.32+j*.016,0)
		var head:=axes*(start+path*f)
		var tail:=axes*(start+path*maxf(0.0,f-.27))
		if head.z>=-.2 or tail.z>=-.2:continue
		var a:=Vector2(800,450)+Vector2(head.x,-head.y)*lens/-head.z
		var b:=Vector2(800,450)+Vector2(tail.x,-tail.y)*lens/-tail.z
		var tint:=Color("ffdfb6") if j==0 else Color("c1e2ff")
		var strength:=alive*(1.0 if j==0 else .72)
		var line:=PackedVector2Array([b,b.lerp(a,.65),a])
		for width:float in [5.0,1.65]:
			var alpha:=strength*(.13 if width>2.0 else .98)
			tracers.draw_polyline_colors(line,PackedColorArray([Color(tint,0),Color(tint,alpha*.38),Color(tint,alpha)]),width,true)
		Light.pool(tracers,a,Vector2.ONE*24,Color(tint,.58*strength))
		tracers.draw_circle(a,2.7*strength,Color("fff8e9",strength),true,-1,true)

func _process(delta:float)->void:
	if not _enabled():
		_clear_traces()
		_stop_travel()
		dragging=false
		if is_instance_valid(selector):_fold_selector()
		if is_instance_valid(explanation):_fold_explanation()
	else:
		_glide(delta)
		_flight_light(delta)
		if fixed_mount and dirty and not dragging and view_changed_at>0 and Time.get_ticks_msec()-view_changed_at>=350:
			persist()
		if not fixed_mount and is_visible_in_tree() and not is_instance_valid(explanation) and not is_instance_valid(selector):
			flow_seconds+=delta
			since_flow_frame+=delta
			if since_flow_frame>=1.0/24.0:
				since_flow_frame=fmod(since_flow_frame,1.0/24.0)
				space.flow(flow_seconds)
				_request_render()
	if not snapshot_busy and render.size!=_preview_size():
		render.size=_preview_size()
		_request_render()
func persist()->bool:
	view_changed_at=0
	if not dirty:return true
	state.selected=selected
	state.orbits[str(entries[selected].id)]={"yaw":yaw,"pitch":pitch,"distance":distance,"travel":[travel.x,travel.y,travel.z],"station":station,"route_version":2,"route_offset":[route_offset.x,route_offset.y,route_offset.z]}
	if save_state.is_valid() and not save_state.call(state.duplicate(true)):
		status.text=t("观测还没存好，请再试一次。","Could not save this view. Please try again.");return false
	dirty=false;status.text="";return true
func hide_interface()->void:
	if not _enabled():return
	_stop_travel()
	_fold_selector();_fold_explanation();dragging=false
	ui_hidden=true;chrome.hide();interface_visibility_changed.emit(true)
	if is_instance_valid(hint_tween):hint_tween.kill()
	restore_hint.modulate.a=1;restore_hint.show()
	hint_tween=create_tween();hint_tween.tween_interval(3.0)
	hint_tween.tween_property(restore_hint,"modulate:a",0.0,.6)
	hint_tween.tween_callback(restore_hint.hide)
	plane.grab_focus()
func restore_interface()->void:
	if not ui_hidden:return
	if is_instance_valid(hint_tween):hint_tween.kill()
	restore_hint.hide();ui_hidden=false;chrome.show();interface_visibility_changed.emit(false)
	plane.grab_focus()
func toggle_selector()->void:
	if not _enabled() or ui_hidden:return
	_stop_travel()
	if is_instance_valid(selector):_fold_selector();return
	_fold_explanation();catalog_page=selected/5;_show_catalog_page()
	# Freeze the last view on the GPU while choosing the next object.
	if not finder_frame:
		finder_frame=SubViewport.new()
		finder_frame.size=Vector2i(960,540)
		finder_frame.disable_3d=true
		add_child(finder_frame)
		var copy:=TextureRect.new()
		copy.texture=render.get_texture()
		copy.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		copy.size=Vector2(finder_frame.size)
		finder_frame.add_child(copy)
	finder_frame.render_target_update_mode=SubViewport.UPDATE_ONCE
func _show_catalog_page()->void:
	_fold_selector();dragging=false
	instruments.hide()
	selector=Control.new();selector.name="StarChartSelection";UI.place(selector,chrome,Rect2(932,190,624,548))
	var stock:=UI.paper_leaf(selector,Rect2(Vector2.ZERO,selector.size))
	# The brass arc is the same engraved scale as the eyepiece. Its count
	# follows the actual catalogue page, even for the final partial page.
	var heading_marks:=Control.new()
	heading_marks.mouse_filter=MOUSE_FILTER_IGNORE
	UI.place(heading_marks,stock,Rect2(34,14,556,56))
	heading_marks.draw.connect(func():
		var ink:=Color("98543998")
		var pivot:=Vector2(480,167)
		heading_marks.draw_line(Vector2(0,55),Vector2(556,55),ink,1.8,true)
		heading_marks.draw_arc(pivot,145,3*PI/2-.48,3*PI/2+.48,32,ink,1.6,true)
		var pages:=ceili(entries.size()/5.0)
		for i in pages:
			var ray:=Vector2.UP.rotated(lerpf(-.46,.46,float(i)/maxi(1,pages-1)))
			var len_tick:=18 if i==catalog_page else (10 if i%5==0 else 5)
			heading_marks.draw_line(pivot+ray*145,pivot+ray*(145+len_tick),Color("853c2b") if i==catalog_page else ink,3.5 if i==catalog_page else 1.7,true))
	var caption:=UI.label(selector,t("星空收藏","Sky collection"),Rect2(34,22,500,40),28)
	caption.name="StarChartTitle"
	caption.add_theme_color_override("font_color",Color("734730"))
	for i in range(catalog_page*5,mini(catalog_page*5+5,entries.size())):
		var row:Dictionary=entries[i]
		var b:=UI.ink_action(selector,str(row["en" if locale=="en" else "zh"]),Rect2(34,80+(i%5)*76,556,60),select_target.bind(i))
		b.name="ChooseNebula_"+str(row.id)
		preload("res://scripts/ui/postal_finish.gd").link(b)
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		for mode in ["normal","hover","pressed","hover_pressed","disabled"]:
			b.get_theme_stylebox(mode).content_margin_left=79
		UI.fit_action(b,25,17)
		var ordinal:=UI.paper_heading(b,"%02d"%(i+1),Rect2(6,0,54,60),21)
		ordinal.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		ordinal.add_theme_color_override("font_color",Color("9c4830") if i==selected else Color("796348"))
		if i==selected:
			b.draw.connect(func():
				b.draw_arc(Vector2(33,30),21,-.34,TAU-.45,32,Color("ab503ace"),2.1,true))
		b.mouse_entered.connect(space.anticipate.bind(row))
		b.focus_entered.connect(space.anticipate.bind(row))
		if i==selected:b.grab_focus()
	var count:int=ceili(entries.size()/5.0)
	var page:=OptionButton.new()
	page.name="StarChartPage"
	UI.apply_button_style(page)
	page.flat=true
	page.add_theme_font_override("font",UI.ACTION_FONT)
	page.add_theme_font_size_override("font_size",23)
	page.add_theme_color_override("font_color",Color("3e5f5a"))
	page.get_popup().max_size.y=390
	for index in count:
		page.add_item("%d – %d"%[index*5+1,mini(index*5+5,entries.size())])
	page.select(catalog_page)
	page.item_selected.connect(func(index:int):_catalog_turn(index-catalog_page))
	UI.place(page,selector,Rect2(153,470,242,52))
	var prev:=UI.ink_action(selector,"◀",Rect2(34,472,80,48),_catalog_turn.bind(-1));prev.name="PreviousStarChart";prev.disabled=catalog_page==0
	var next:=UI.ink_action(selector,"▶",Rect2(432,472,72,48),_catalog_turn.bind(1));next.name="NextStarChart";next.disabled=catalog_page==count-1
	UI.paper_close(selector,Rect2(540,470,52,52),_fold_selector).name="FoldStarChart"
func _catalog_turn(step:int)->void:
	catalog_page=clampi(catalog_page+step,0,ceili(entries.size()/5.0)-1);_show_catalog_page()
func toggle_explanation()->void:
	if not _enabled() or ui_hidden:return
	_stop_travel()
	if is_instance_valid(explanation):_fold_explanation();return
	_fold_selector();dragging=false
	var entry:Dictionary=entries[selected]
	instruments.hide()
	explanation=Control.new();explanation.name="NebulaExplanation";UI.place(explanation,chrome,Rect2(736,140,820,650))
	var paper:=UI.paper_leaf(explanation,Rect2(0,0,820,650))
	var heading:=UI.paper_heading(explanation,str(entry["en" if locale=="en" else "zh"]),Rect2(36,22,690,54),30)
	heading.add_theme_color_override("font_color",Color("734730"))
	heading.draw.connect(func():
		heading.draw_line(Vector2(0,59),Vector2(paper.size.x-72,59),Color("98543998"),1.8,true))
	var column:=VBoxContainer.new()
	UI.place(column,explanation,Rect2(36,92,748,482))
	column.add_theme_constant_override("separation",12)
	var content:=UI.body(column,t("观测笔记\n","Observation\n")+str(entry.get("fact_en" if locale=="en" else "fact_zh",""))+"\n\n"+t("仰望片刻\n","A moment under the sky\n")+str(entry.get("poem_en" if locale=="en" else "poem_zh","")),Rect2(0,0,748,338),23)
	content.size_flags_vertical=Control.SIZE_EXPAND_FILL
	content.name="NebulaStory";content.add_theme_font_override("normal_font",UI.ACTION_FONT);content.add_theme_constant_override("line_separation",5)
	var provenance:=UI.body(column,t("影像来源：","Image credit: ")+str(entry.credit)+"\n"+str(entry.license)+"\n"+t("全景底图：NASA/GSFC/SVS · Ernie Wright。外围云气与纵深为艺术重建。","Sky: NASA/GSFC/SVS · Ernie Wright. Surrounding clouds and depth are artistic reconstructions."),Rect2(36,444,748,130),16)
	provenance.fit_content=true
	provenance.scroll_active=false
	provenance.name="NebulaProvenance";provenance.add_theme_constant_override("line_separation",2)
	provenance.add_theme_font_override("normal_font",UI.ACTION_FONT)
	var link:=LinkButton.new();link.name="NebulaSourceLink";link.text=t("查看原始图源 ↗","Open original image ↗");link.uri=str(entry.source)
	link.add_theme_font_override("font",UI.ACTION_FONT);link.add_theme_font_size_override("font_size",22)
	link.add_theme_color_override("font_color",Color("3e5f5a"));link.add_theme_color_override("font_hover_color",Color("557e75"));link.add_theme_color_override("font_pressed_color",Color("283c39"))
	UI.place(link,explanation,Rect2(36,584,650,44))
	var close:=UI.paper_close(explanation,Rect2(732,26,52,52),_fold_explanation);close.name="CloseNebulaExplanation";close.grab_focus()
func _fold_explanation()->void:
	if is_instance_valid(explanation):explanation.get_parent().remove_child(explanation);explanation.queue_free()
	explanation=null
	if not is_instance_valid(selector):instruments.show()
	if is_instance_valid(plane) and plane.is_visible_in_tree():plane.grab_focus()
func select_target(index:int)->void:
	_stop_travel()
	if not _enabled() or not persist():return
	var next:=clampi(index,0,entries.size()-1)
	if next!=selected:
		_dissolve_target()
		selected=next
		_load_target();dirty=true;persist()
	_fold_selector()

func _dissolve_target()->void:
	if is_instance_valid(fade):fade.kill()
	if is_instance_valid(transition):transition.hide()
	if not is_instance_valid(selector) or not finder_frame:return
	if not is_instance_valid(transition):
		transition=TextureRect.new()
		transition.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		transition.mouse_filter=MOUSE_FILTER_IGNORE
		plane.add_child(transition)
		transition.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	transition.texture=finder_frame.get_texture()
	transition.modulate.a=1.0
	transition.show()
	fade=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_property(transition,"modulate:a",0.0,.60)
	fade.tween_callback(transition.hide)
func _fold_selector()->void:
	if is_instance_valid(selector):selector.get_parent().remove_child(selector);selector.queue_free()
	selector=null
	if not is_instance_valid(explanation):instruments.show()
	if plane.focus_mode!=FOCUS_NONE and plane.is_visible_in_tree():plane.grab_focus()
func request_close()->void:
	if ui_hidden:restore_interface();return
	if is_instance_valid(explanation):_fold_explanation();return
	if is_instance_valid(selector):_fold_selector();return
	if snapshot_busy or not _stop_travel() or not persist():return
	dragging=false;closed.emit.call_deferred()
func checkpoint_for_quit()->bool:return not snapshot_busy and persist()
func capture_image()->Image:
	if snapshot_busy:return null
	_stop_travel()
	_clear_traces()
	snapshot_busy=true;dragging=false
	render.size=EXPOSURE_SIZE
	space.exposure_quality(true)
	await get_tree().process_frame
	_request_render()
	await RenderingServer.frame_post_draw
	var pixels:Image=render.get_texture().get_image()
	space.exposure_quality(false)
	render.size=_preview_size()
	_request_render()
	snapshot_busy=false
	return pixels
func refresh_language(language:String)->void:
	locale=language
	_update_title()
	instruments.get_node("FindStarChart").text=t("寻找星图","Find a nebula")
	instruments.get_node("HideObservationUI").text=t("隐藏界面","Hide interface")
	instruments.get_node("ExplainNebula").text=t("讲解与图源","Notes & credits")
	restore_hint.text=t("右键或 E 恢复界面","Right-click or press E to restore")
	if is_instance_valid(selector):_fold_selector()
	if is_instance_valid(explanation):_fold_explanation()
func photo_metadata()->Dictionary:
	var e:Dictionary=entries[selected]
	return {"sources":entries.duplicate(true),"source":e.source,"credit":e.credit,"license":e.license,"background_source":"https://svs.gsfc.nasa.gov/3895/","background_credit":"NASA/Goddard Space Flight Center Scientific Visualization Studio; Ernie Wright","treatment":"Unaltered survey photographs in a continuous sky with selected published scientific models. Render scale, travel paths, cloud lighting and areas without a published mesh are artistic reconstructions.","structure_source":space.structure_source,"telescope":true,"object":e.id,"yaw":yaw,"pitch":pitch,"distance":distance,"travel":[travel.x,travel.y,travel.z],"station":station,"render_size":[EXPOSURE_SIZE.x,EXPOSURE_SIZE.y]}

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		dragging=false
		_stop_travel()
