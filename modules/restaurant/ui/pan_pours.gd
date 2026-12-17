extends Node2D
## Fixed-counter pours. The side-view pan still owns temperature, inventory,
## capacity and portions. The player chooses the landing point in its top view.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Art = preload("res://modules/restaurant/assets/sprite_library.gd")
const FLOOD_ML := 1350.0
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
var _stream := 0.0
var _target := Vector2.ZERO

func install(flow, water:Button) -> void:
	name = "PanPours"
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

func attach(button:Button, art:TextureRect, id:String) -> void:
	# Dark glass on cream stock, pale salt and sauces on toasted linen.
	var stock := Color("ffd897") if id in ["salt","mayonnaise","sugar","cumin","curry"] else Color("fff2d3")
	for state:String in ["normal","pressed","hover","focus","hover_pressed"]:
		button.add_theme_stylebox_override(state,UI.label_stock(stock if state=="normal" else Color("ffcf7d"),Vector2(4,4)))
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
	service.rack.position = Vector2(1180,162)+Vector2(8*sin(time*1.45),-6+5*cos(time*2.3))*afloat
	oil.position = Vector2(1269,186)+Vector2(19*sin(time*1.85),11*cos(time*2.7))*afloat
	oil.rotation = -.12*afloat*sin(time*2.2)
	for id in service._spices:
		var jar:TextureRect = service._spices[id]
		var phase := time*2.8+float(jar.get_parent().get_index())
		jar.position = Vector2(4,4)+Vector2(3*sin(phase),7*cos(phase))*afloat
		if jar!=_hover: jar.rotation = sin(phase)*afloat*.21
	if tap!=0:
		_flow(dt*(450.0 if tap>0 else 580.0))
		if tap>0 and game.session.heating and flood_ml>0: game._change_heat("off")
	_stream = move_toward(_stream,1.0 if tap>0 else 0.0,dt*10)
	if _drag:
		if _over_pan():
			_next -= dt
			if _next<=0: _drop()
		else: _next = .13
	if is_instance_valid(_hover) and not busy():
		_hover_age += dt
		_hover.scale = Vector2.ONE*(1.0+.12*smoothstep(0,.12,_hover_age))
		_hover.rotation = -.085*smoothstep(0,.16,_hover_age)
		if _hover_age>.45 and _hover_age-dt<=.45: lens.note(_hover_name,_hover_name)
	_spray = maxf(_spray-dt,0)
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(lens): return
	if _stream>0:
		_target = lens.CENTER+Vector2(-120,28)
		var stream := PackedVector2Array()
		for j in 18:
			var t := j/17.0
			stream.append(_target+Vector2(-175+175*t,-500*(1-t*t))+Vector2(2*sin(time*28+t*12),0))
		draw_polyline(stream,Color(.58,.81,.90,.64),18*_stream,true)
		draw_polyline(stream,Color(.98,1,1,.82),4*_stream,true)
		for i in 4:
			var t := fposmod(i/4.0+time*1.8,1)
			draw_arc(_target,6+55*t,.2,5.6,32,Color(.78,.94,1,(1-t)*_stream),2.6,true)
	if _spray>0:
		var t := 1.0-_spray/.23
		for i in 7:
			var a := Vector2.from_angle(2.4*i)
			draw_circle(_drip+a*(6+t*22),1.8 if _powder else 3.5,Color(_tint,1.0-t),true,-1,true)
	if not _drag or not is_instance_valid(_art): return
	var texture := _art.texture
	if texture==null: return
	var extent := texture.get_size()*(144.0/texture.get_height())
	var in_pan := _over_pan()
	var angle := -2.22 if in_pan else -.34
	var stream_origin := _point-Vector2(0,37)
	if in_pan:
		if _spray>0 or not _dosed:
			if _powder:
				for i in 11: draw_circle(stream_origin+Vector2(5*sin(75*i),fposmod(time*6+i*.13,1)*38),2.1,_tint)
			else: draw_line(stream_origin,_point,_tint,5,true)
		draw_arc(_point,11,.5,5.6,18,Color(1,.94,.78,.76),2,true)
	var pinch := 1.0-.13*smoothstep(.0,.19,_spray) if in_pan else 1.0
	var origin := stream_origin if in_pan else _point-Vector2(0,extent.y*.43).rotated(angle)
	draw_set_transform(origin,angle,Vector2(pinch,1))
	draw_texture_rect(texture,Rect2(Vector2(-extent.x*.5,0),extent),false)
	draw_set_transform(Vector2.ZERO)
