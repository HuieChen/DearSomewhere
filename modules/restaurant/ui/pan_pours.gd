extends Node2D
const Marks = preload("res://modules/restaurant/world/seasoning_marks.gd")
## Fixed-counter pours. The side-view pan still owns temperature, inventory,
## capacity and portions. The player chooses the landing point in its top view.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Art = preload("res://modules/restaurant/assets/sprite_library.gd")
const FLOOD_ML := 1350.0
const RACK_AT := Vector2(1188,163)
const JAR_SIZE := Vector2(72,64)
const TruckArt = preload("res://modules/restaurant/assets/truck_art.gd")
var _wood:Texture2D
var service
var lens
var game
var oil: Button
var drain: Button
var flood_ml := 0.0
var tap := 0
var keyboard_tap := false
var time := 0.0
var _id := ""
var _art: TextureRect
var _start := Vector2.ZERO
var _point := Vector2.ZERO
var _drag := false
var _dosed := false
var _next := 0.0
var _hover: TextureRect
var _hover_age := 0.0
var _hover_name := ""
var _spray := 0.0
var _drip := Vector2.ZERO
var _tint := Color.WHITE
var _powder := false
var _thick := false
var _last_spice := ""
const KETTLE_PATH := "res://modules/restaurant/assets/enamel_kettle.png"
const KETTLE_CENTRE := Vector2(581,515)
const SPOUT := Vector2(1442,458)
var _kettle:Texture2D
var _spout := Vector2.ZERO
var _stream := 0.0
var _target := Vector2.ZERO

func install(flow, water:Button) -> void:
	name = "PanPours"
	_wood = TruckArt.texture("board")
	_kettle = preload("res://scripts/rebuild/authored_bitmap.gd").texture(KETTLE_PATH)
	service = flow
	game = flow.game
	lens = game.pan_closeup
	z_index = 6
	water.button_down.connect(_start_water.bind(1))
	water.button_up.connect(_stop_water)
	drain = game._dock_button(lens,"Drain" if service.english else "舀出",Callable(),112,24)
	drain.name = "DrainWater"
	drain.position = Vector2(25,water.position.y)
	drain.button_down.connect(_start_water.bind(-1))
	drain.button_up.connect(_stop_water)
	drain.hide()
	# One readily accessible bottle shares the same physical stock as the rack.
	oil = Button.new()
	oil.name = "CookingOil"
	oil.position = Vector2(1269,186)
	oil.size = Vector2(108,148)
	oil.accessibility_name = game.ingredient_label("oil")
	oil.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	lens.add_child(oil)
	var bottle := TextureRect.new()
	bottle.texture = Art.food("oil")
	bottle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bottle.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bottle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottle.size = oil.size-Vector2(12,16)
	bottle.position = Vector2(6,8)
	bottle.pivot_offset = bottle.size*.5
	oil.add_child(bottle)
	attach(oil,bottle,"oil")

# Three shallow shelves in the clear space above the handle. Each jar
# retains its own hit area, but the painted wood supports the whole set.
func draw_shelves() -> void:
	var rack:Control = service.rack
	var frame := Rect2(-11,-12,406,230)
	rack.draw_style_box(UI.label_stock(Color("593a27",.24),Vector2.ZERO),Rect2(frame.position+Vector2(3,7),frame.size))
	rack.draw_style_box(UI.label_stock(Color("915b38"),Vector2.ZERO),frame)
	rack.draw_style_box(UI.label_stock(Color("dbad72"),Vector2.ZERO),frame.grow(-3))
	for row in 3:
		var y := row*70.0
		var shelf := Rect2(-5,y-4,394,69)
		rack.draw_texture_rect_region(_wood,shelf,Rect2(60,6,324,92),Color("fff0d5"))
		rack.draw_rect(Rect2(-5,y-4,394,6),Color("764528",.24))
		rack.draw_rect(Rect2(-5,y+61,394,6),Color("8a5536"))
		rack.draw_rect(Rect2(-5,y+60,394,4),Color("efc488"))
		for column in 5:
			if row*5+column>=service._spices.size(): break
			var at := Vector2(column*78+36,y+54)
			rack.draw_set_transform(at,0,Vector2(1,.24))
			rack.draw_circle(Vector2(3,5),24,Color("613c26",.23),true,-1,true)
			rack.draw_set_transform(Vector2.ZERO)

func attach(button:Button, art:TextureRect, id:String) -> void:
	var on_shelf:bool = button.get_parent()==service.rack
	for state:String in ["normal","pressed","hover","focus","hover_pressed"]:
		if on_shelf:
			var tint := Color("fff0c5",.0 if state=="normal" else .27)
			button.add_theme_stylebox_override(state,UI.label_stock(tint,Vector2(2,2)))
		else:
			button.add_theme_stylebox_override(state,UI.label_stock(Color("fff2d3"),Vector2(4,4)))
	button.mouse_entered.connect(_highlight.bind(art,button.accessibility_name))
	button.mouse_exited.connect(_unhighlight.bind(art))
	button.gui_input.connect(_hand.bind(button,art,id))
	# Pointer events are accepted below. Default keyboard activation retains
	# the same quick pour and uses the same inventory as a tap.
	button.pressed.connect(_quick.bind(id))

func _highlight(art:TextureRect, caption:String) -> void:
	_hover = art
	_hover_name = caption
	_hover_age = 0.0

func _unhighlight(art:TextureRect) -> void:
	if _hover==art: _hover = null
	art.scale = Vector2.ONE
	art.rotation = 0.0
	art.z_index = 0

func _quick(id:String) -> void:
	if busy() or not lens.visible or game.modal.visible: return
	lens.stop_gesture()
	var target:Vector2 = lens.CENTER
	if service._pour(id,target,false): _splash(id,target)

func _hand(event:InputEvent,button:Button,art:TextureRect,id:String) -> void:
	if game.modal.visible or service.phase!="pan": return
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
			cancel()
			button.accept_event()
			return
		if event.button_index!=MOUSE_BUTTON_LEFT: return
		button.accept_event()
		if event.canceled:
			cancel()
			return
		if event.pressed:
			cancel()
			lens.stop_gesture()
			_id = id
			_art = art
			_start = lens.get_global_transform_with_canvas().affine_inverse()*button.get_global_transform_with_canvas()*event.position
			_point = _start
			_dosed = false
			_drag = false
			_next = .13
			art.scale = Vector2.ONE*1.08
			button.grab_focus()
		elif _id==id:
			_move(button,event.position)
			if _drag and not _dosed and _over_pan(): _drop()
			var quick := not _drag and button.get_rect().has_point(button.position+event.position)
			cancel()
			if quick: _quick(id)
	elif event is InputEventMouseMotion and _id==id:
		if event.button_mask&MOUSE_BUTTON_MASK_LEFT: _move(button,event.position)
		else: cancel()
		button.accept_event()

func _move(button:Button, p:Vector2) -> void:
	_point = lens.get_global_transform_with_canvas().affine_inverse()*button.get_global_transform_with_canvas()*p
	if _point.distance_to(_start)>8: _drag = true
	if _drag: _art.visible = false
	queue_redraw()

func _over_pan() -> bool:
	return _point.distance_to(lens.CENTER)<lens.RIM-3.0

func _drop() -> void:
	_dosed = true
	if service._pour(_id,_point,true):
		_splash(_id,_point)
		_next = .205
	else: _next = INF

func _splash(id:String, p:Vector2) -> void:
	var item:Dictionary = game._definition(id)
	_tint = Color.from_string(str(item.get("color","dca33a")),Color("dca33a"))
	_powder = game.world.get_dispense_mode(item)=="powder"
	_last_spice = id
	_thick = game.world.get_dispense_mode(item)=="squeeze" or id in ["honey","yogurt"]
	_drip = p
	_spray = .23
	queue_redraw()

func busy() -> bool:
	return tap!=0 or not _id.is_empty()

func cancel() -> bool:
	if not busy(): return false
	_stop_water()
	if is_instance_valid(_art):
		_art.visible = true
		_unhighlight(_art)
	_art = null
	_id = ""
	_drag = false
	queue_redraw()
	return true

func _notification(what:int) -> void:
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT or what==NOTIFICATION_APPLICATION_FOCUS_OUT or (what==NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree()):
		cancel()

func _start_water(direction:int, from_key:=false) -> void:
	if service.phase!="pan" or game.modal.visible: return
	cancel()
	# A free hand works the tap. Cancel a live stroke (e.g. keyboard
	# interruption), but don't discard a grip between two stirs.
	if not lens._keep_grip or (not lens._hover_carry and lens._dwell<=0):
		lens.stop_gesture()
	service.rack.hide()
	tap = direction
	keyboard_tap = from_key
	game.world.audio.play_effect("drop_water",.72)
	game.world.audio.ui_dispense_id = "water"
	game.world.audio.ui_dispense_mode = "pour"
	game.world.audio.ui_pressure = .95
	service.pour_time = 0.0
	# The first drops land even when down and up arrive in one frame.
	_flow(12.0)

func _stop_water() -> void:
	if tap==0: return
	tap = 0
	keyboard_tap = false
	game.world.audio.ui_dispense_mode = ""
	lens.note("水量 %d 毫升"%roundi(game.world.pan.water_ml),"%d ml"%roundi(game.world.pan.water_ml))

func _flow(volume:float) -> void:
	var w = game.world
	var pot = w.pan
	if tap<0:
		var out := minf(volume,pot.water_ml)
		if out>0:
			var tint:Color = pot.medium.appearance(pot.water_ml)
			pot.medium.take_fraction(out/pot.water_ml)
			pot.water_ml -= out
			pot.runoff.received_ml += out
			pot.runoff._receive_sink(out,tint)
		if pot.water_ml<.001 and flood_ml<.001: _stop_water()
	else:
		var incoming := minf(volume,w.pan_free_ml())
		var excess := minf(volume-incoming,FLOOD_ML-flood_ml)
		if incoming>0:
			pot.water_heat = (pot.water_heat*pot.water_ml+22*incoming)/(pot.water_ml+incoming)
			pot.water_ml += incoming
			pot.tap_aeration = .6
		pot.water_input_ml += incoming+excess
		# A fixed counter has no reachable sink. Keep this overflow separate
		# from the free kitchen's floor until it runs down the drain.
		if excess>0:
			if game.session.heating: game._change_heat("off")
			pot.overflow_water_ml += excess
			flood_ml += excess
			# A trickle over the lip must not open the spice tray and
			# consume the next pause. Only bring it into view when afloat.
			if flood_ml>FLOOD_ML*.30 and not service.rack.visible: service.rack.show()
	lens._splash = .95

func drain_spill(dt:float) -> void:
	if tap>0 or flood_ml<=0: return
	var out := minf(flood_ml,dt*(800 if tap<0 else 210))
	flood_ml -= out
	game.world.pan.runoff.received_ml += out
	game.world.pan.runoff._receive_sink(out)

func refresh() -> void:
	oil.visible = not service.rack.visible
	drain.visible = game.world.pan.water_ml>=1.0 or flood_ml>0 or tap<0
	if is_instance_valid(_hover) and not _hover.is_visible_in_tree(): _unhighlight(_hover)

func advance(dt:float) -> void:
	time += dt
	refresh()
	var afloat := smoothstep(.30,.84,flood_ml/FLOOD_ML)
	service.rack.position = RACK_AT+Vector2(8*sin(time*1.45),-6+5*cos(time*2.3))*afloat
	oil.position = Vector2(1269,186)+Vector2(19*sin(time*1.85),11*cos(time*2.7))*afloat
	oil.rotation = -.12*afloat*sin(time*2.2)
	for id in service._spices:
		var jar:TextureRect = service._spices[id]
		var phase := time*2.8+float(jar.get_parent().get_index())
		jar.position = Vector2(3,3)+Vector2(3*sin(phase),7*cos(phase))*afloat
		if jar!=_hover: jar.rotation = sin(phase)*afloat*.21
	if tap!=0:
		_flow(dt*(450.0 if tap>0 else 580.0))
		if tap>0 and game.session.heating and flood_ml>0: game._change_heat("off")
	_stream = move_toward(_stream,1.0 if tap>0 else 0.0,dt*(4.6 if tap>0 else 3.9))
	if _drag:
		if _over_pan():
			_next -= dt
			if _next<=0: _drop()
		else: _next = .13
	if is_instance_valid(_hover) and not busy():
		_hover_age += dt
		# Lift only the painted bottle. Neighbours keep their hit areas.
		var raise_by:float = .12 if _hover.get_parent()==oil else .37
		_hover.z_index = 1
		_hover.scale = Vector2.ONE*(1.0+raise_by*smoothstep(0,.16,_hover_age))
		_hover.rotation = -.085*smoothstep(0,.16,_hover_age)
		if _hover_age>.45 and _hover_age-dt<=.45: lens.note(_hover_name,_hover_name)
	_spray = maxf(_spray-dt,0)
	queue_redraw()

# The jet begins in the oval opening of the painted spout. The pitcher
# and the origin share one transform throughout the tilt and recovery.
func _kettle_pose() -> void:
	var reach := smoothstep(0.0,.72,_stream)
	var tilt := smoothstep(.20,1.0,_stream)
	var at := Vector2(-245,211).lerp(Vector2(362,203),reach)
	var angle := lerpf(-.18,.59,tilt)+sin(time*2.7)*.012*tilt
	var pose := Transform2D(angle,Vector2.ONE*.245,0.0,at)
	_spout = pose*(SPOUT-KETTLE_CENTRE)
	draw_set_transform(at+Vector2(5,14),angle,Vector2.ONE*.245)
	draw_texture(_kettle,-KETTLE_CENTRE,Color(.17,.11,.055,.16))
	draw_set_transform_matrix(pose)
	draw_texture(_kettle,-KETTLE_CENTRE)
	draw_set_transform(Vector2.ZERO)

func _jet(t:float) -> Vector2:
	return _spout.lerp(_target,t)+Vector2(19+sin(t*12-time*14)*.75,-33)*4*t*(1-t)

func _ribbon(lo:float,hi:float,left:float,right:float,color:Color) -> void:
	if hi-lo<.008: return
	var strip := PackedVector2Array()
	strip.resize(42)
	for i in 21:
		var u := i*.05
		var t := lerpf(lo,hi,u)
		var width := (7.5+5.6*sin(t*PI)+1.2*sin(17*t-time*17))*smoothstep(.32,.83,_stream)
		var p := _jet(t)
		var normal := (_jet(t+.01)-_jet(t-.01)).normalized().orthogonal()
		strip[i] = p+normal*width*left
		strip[41-i] = p+normal*width*right
	draw_colored_polygon(strip,color)

func _draw_water() -> void:
	if not _kettle: return
	_kettle_pose()
	_target = lens.CENTER+lens._float_pan+Vector2(-102,4)+Vector2(3*sin(time*2.7),2*cos(time*2.1))
	if tap<=0 and _stream<.89:
		for i in 3:
			var t := (.89-_stream)*1.91-i*.22
			if t<=0 or t>=1: continue
			var bead := _target+Vector2(-137*(1-t),-127*(1-t*t))
			draw_circle(bead,6-i,Color("a0d2ca",.8),true,-1,true)
			draw_circle(bead-Vector2.ONE*1.5,2,Color("fff9d8",.84),true,-1,true)
		return
	if _stream<.72: return
	var lo := 0.0
	var hi := smoothstep(.72,1.0,_stream) if tap>0 else 1.0
	var hit := smoothstep(.86,1,hi)
	if hit>0:
		draw_set_transform(_target,0,Vector2(1,.81))
		draw_circle(Vector2.ZERO,27,Color("427679",.26*hit),true,-1,true)
		for i in 3:
			var t := fposmod(i/3.0+time*1.28,1)
			var r := 15+82*t
			var fade := (1-t)*hit
			var a := 1.9+i*2.39+.12*sin(time*3)
			draw_arc(Vector2.ZERO,r,a,a+2.32,30,Color("fff8d9",.77*fade),3.6,true)
			draw_arc(Vector2.ZERO,r+2,a+2.70,a+4.35,20,Color("bfe6da",.68*fade),4.4,true)
		draw_set_transform(Vector2.ZERO)
	_ribbon(lo,hi,-1.08,1.02,Color("477a7b",.36))
	_ribbon(lo,hi,-.94,1.0,Color("95c7bf",.58))
	_ribbon(lo,hi,-.55,.24,Color("cef0dd",.4))
	_ribbon(lo,hi,.45,.76,Color("fcf8df",.39))
	for i in 4:
		var u := fposmod(time*1.26+i*.25,1)
		var t := .74*u+.26*u*u
		_ribbon(maxf(lo,t-.083),minf(hi,t),-.78,-.53,Color("fffbe2",.85))
	if hit<=0: return
	draw_circle(_target,13,Color("c8e7d8",.82*hit),true,-1,true)
	for i in 9:
		var u := fposmod(time*(2.0+.22*(i%3))+i*.37,1)
		var p := _target+Vector2.from_angle(2.4*i)*(10+u*(22+i%4*5))
		p.y -= 4*u*(1-u)*(7+i%3*4)
		var r := 2.4+(1-u)*3.6
		draw_circle(p,r,Color("d6f1df",.82*(1-u*u)*hit),true,-1,true)
		draw_circle(p+Vector2(-1,-1),r*.58,Color("fffae2",.84*(1-u*u)*hit),true,-1,true)

func _draw() -> void:
	if not is_instance_valid(lens): return
	if _stream>0: _draw_water()
	if _spray>0:
		var t := 1.0-_spray/.23
		var c := Color(_tint,1.0-t)
		if _powder:
			for i in 10:
				var d := Vector2.from_angle(2.4*i)
				Marks.grain(self,_last_spice,_drip+d*(5+t*(15+i)),2.6,i*.66+t,c)
		elif _thick:
			# Only the lip of a viscous fold moves on impact.
			var at := _drip-Vector2(0,3.0*(1.0-t))
			draw_circle(at,6.0+6.0*t,c,true,-1,true)
			draw_arc(at,5+3*t,3.55,4.68,10,Color(c.lightened(.46),1.0-t),2.0,true)
		else:
			for i in 5:
				var d := Vector2.from_angle(2.4*i)
				draw_circle(_drip+d*(6+t*(16+i*2)),2.0+.64*(i%3),c,true,-1,true)
	if not _drag or not is_instance_valid(_art): return
	var texture := _art.texture
	if texture==null: return
	var extent := texture.get_size()*(144.0/texture.get_height())
	var in_pan := _over_pan()
	var angle := -2.22 if in_pan else -.34
	var stream_origin := _point-Vector2(0,37)
	if in_pan:
		if _dosed and _spray>0 and _last_spice==_id:
			_ingredient_stream(_id,stream_origin,_point)
		elif not _dosed:
			draw_arc(_point,11,.5,5.6,18,Color(1,.94,.78,.76),2,true)
	var pinch := 1.0-.13*smoothstep(.0,.19,_spray) if in_pan else 1.0
	var origin := stream_origin if in_pan else _point-Vector2(0,extent.y*.43).rotated(angle)
	draw_set_transform(origin,angle,Vector2(pinch,1))
	draw_texture_rect(texture,Rect2(Vector2(-extent.x*.5,0),extent),false)
	draw_set_transform(Vector2.ZERO)

func _ingredient_stream(id:String,mouth:Vector2,landing:Vector2) -> void:
	var item:Dictionary = game._definition(id)
	var tone := Color.from_string(str(item.get("color","dca33a")),Color("dca33a"))
	var mode := str(item.get("dispense_mode","pour"))
	if mode=="powder":
		for i in 13:
			var u := fposmod(time*3.9+i*.077,1.0)
			var at := mouth.lerp(landing,u*u)+Vector2((2+u*11)*sin(75*i),0)
			Marks.grain(self,id,at,2.8 if id=="cumin" else 2.0,i*.47+u,tone)
		return
	var thick := mode=="squeeze"
	var honey := id=="honey"
	var width := 7.6 if thick else (2.4 if honey else 3.6)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 14:
		var u := i/13.0
		var wobble := sin(PI*u)*sin(u*5-time*14)
		var axis := mouth.lerp(landing,u)+Vector2(wobble*(1.0 if thick else 2.1),0)
		var r := width*(1.0-.45*u+.13*wobble)
		if thick or honey: r += width*smoothstep(.71,1.0,u)
		left.append(axis-Vector2(r,0))
		right.append(axis+Vector2(r,0))
	right.reverse()
	draw_colored_polygon(left+right,Color(tone,1.0 if thick else .79))
	draw_polyline(left,Color(tone.lightened(.42),.86),1.7,true)
