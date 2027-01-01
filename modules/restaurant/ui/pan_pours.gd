extends Node2D
const Held = preload("res://modules/restaurant/ui/held_seasoning.gd")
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
# The button never leaves its slot. Only its painted bottle moves.
const DRAG_SLOP := 12.0
const RETURN_TIME := .17
const TIP_TIME := .115
var _caption := Label.new()
var _grip_offset := Vector2.ZERO
var _start_scale := 1.0
var _start_angle := 0.0
var _lift := 0.0
var _tilt := 0.0
var _mouth := Vector2.ZERO
var _returning: TextureRect
var _return_age := 0.0
var _pour_tail := 0.0
var added_water := false
var _approach := 0.0
const REACH := .14
const POUR_TIME := .34
var _return_offset := Vector2.ZERO
var _return_scale := Vector2.ONE
var _return_angle := 0.0
var _spray := 0.0
var _drip := Vector2.ZERO
var _tint := Color.WHITE
var _powder := false
var _thick := false
var _last_spice := ""
const KETTLE_PATH := TruckArt.KETTLE
const KETTLE_CENTRE := Vector2(581,515)
const SPOUT := Vector2(1442,458)
var _kettle:Texture2D
var _enamel:=Sprite2D.new()
var _shade:=Sprite2D.new()
var _spout := Vector2.ZERO
var _stream := 0.0
var _target := Vector2.ZERO

func install(flow, water:Button) -> void:
	name = "PanPours"
	_wood = TruckArt.texture("board")
	_kettle = preload("res://scripts/rebuild/authored_bitmap.gd").texture(KETTLE_PATH)
	for piece:Sprite2D in [_shade,_enamel]:
		piece.show_behind_parent=true
		piece.texture=_kettle
		piece.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		piece.centered=false
		piece.offset=-KETTLE_CENTRE
		piece.hide()
		add_child(piece)
	_shade.self_modulate=Color(.17,.11,.055,.16)
	var enamel_material:=ShaderMaterial.new()
	enamel_material.shader=load("res://modules/restaurant/ui/enamel_light.gdshader")
	_enamel.material=enamel_material
	service = flow
	game = flow.game
	lens = game.pan_closeup
	z_index = 6
	# Use the strip of stove below the handle. Hovering over a jar
	# must never replace the active cooking or turning cue.
	_caption.name = "BottleName"
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.add_theme_font_override("font",UI.ACTION_FONT)
	_caption.add_theme_font_size_override("font_size",25)
	_caption.add_theme_color_override("font_color",UI.INK)
	_caption.add_theme_stylebox_override("normal",UI.Fittings.stock("ticket",Color("fff1ce"),Vector2(13,3)))
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.hide()
	add_child(_caption)
	water.button_down.connect(_start_water.bind(1))
	water.button_up.connect(_release_water_button)
	drain = game._dock_button(lens,"Drain" if service.english else "舀出",Callable(),112,24)
	drain.name = "DrainWater"
	drain.position = Vector2(25,water.position.y)
	drain.button_down.connect(_start_water.bind(-1))
	drain.button_up.connect(_release_water_button)
	drain.hide()
	# One readily accessible bottle shares the same physical stock as the rack.
	oil = Button.new()
	oil.name = "CookingOil"
	oil.position = Vector2(1220,182)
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
	button.pressed.connect(_quick.bind(id,art))

func _highlight(art:TextureRect, caption:String) -> void:
	if busy(): return
	_caption.hide()
	_caption.text = caption
	_caption.size = Vector2(maxf(108,_caption.get_combined_minimum_size().x),48)
	_caption.position = Vector2(roundf(1326-_caption.size.x*.5),504)
	_hover = art
	_hover_age = 0.0

func _unhighlight(art:TextureRect) -> void:
	if _hover==art:
		_hover = null
		_caption.hide()
	if _returning==art or _art==art: return
	art.scale = Vector2.ONE
	art.rotation = 0.0
	art.z_index = 0

func _quick(id:String,art:TextureRect) -> void:
	if busy() or not lens.visible or game.modal.visible: return
	_finish_return()
	lens.stop_gesture()
	var target:Vector2 = lens.CENTER+lens._float_pan
	if not service._pour(id,target,false): return
	# Clicks and keyboard activation commit one dose. Only the painted bottle
	# travels, so another tool can interrupt the animation without a second dose.
	_caption.hide()
	_returning = art
	art.z_index = 7
	_point = target
	_lift = 1.0
	_tilt = 1.0
	_dosed = true
	_start_retraction()
	_return_age = 0
	_approach = REACH
	_pour_tail = POUR_TIME
	_splash(id,target)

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
			_finish_return()
			lens.stop_gesture()
			_id = id
			_art = art
			_start = lens.get_global_transform_with_canvas().affine_inverse()*button.get_global_transform_with_canvas()*event.position
			_point = _start
			_dosed = false
			_drag = false
			_next = .13
			_lift = 0.0
			_tilt = 0.0
			_grip_offset = art.position+art.pivot_offset-event.position
			_start_scale = art.scale.y
			_start_angle = art.rotation
			_caption.hide()
			art.scale = Vector2.ONE*maxf(1.18,_start_scale)
			art.rotation = -.13
			_start_scale = art.scale.y
			_start_angle = art.rotation
			button.grab_focus()
		elif _id==id:
			_move(button,event.position)
			var flick := _drag and not _dosed and _over_pan()
			if flick: _drop()
			var quick := not _drag and button.get_rect().has_point(button.position+event.position)
			if _drag: _begin_return(flick and _next != INF)
			cancel()
			if quick: _quick(id,art)
	elif event is InputEventMouseMotion and _id==id:
		if event.button_mask&MOUSE_BUTTON_MASK_LEFT: _move(button,event.position)
		else: cancel()
		button.accept_event()

func _move(button:Button, p:Vector2) -> void:
	_point = lens.get_global_transform_with_canvas().affine_inverse()*button.get_global_transform_with_canvas()*p
	if not _drag and _point.distance_to(_start)>DRAG_SLOP:
		_drag = true
		_art.z_index = 7
	if _drag: _carry(0)
	queue_redraw()

func _over_pan() -> bool:
	return _point.distance_to(lens.CENTER+lens._float_pan)<lens.RIM-3.0

# Keep the exact grip under the pointer at pickup. Turn on the approach
# rather than swapping between two drawings on a one-pixel rim crossing.
func _carry(dt:float) -> void:
	_pose(dt,_art,_id)

func _pose(dt:float, art:TextureRect, id:String) -> void:
	var gap:float = _point.distance_to(lens.CENTER+lens._float_pan)-lens.RIM
	# Fast drags can leave the shelf between consecutive frames. Lift by
	# travel as well as time, and never shrink again on the way back.
	var travel := clampf((_point.distance_to(_start)-DRAG_SLOP)/160.0,0.0,1.0)
	_lift = maxf(travel,move_toward(_lift,1.0,dt/.105))
	_tilt = move_toward(_tilt,1.0-smoothstep(-5,108,gap),dt/TIP_TIME)
	var lift := smoothstep(0,1,_lift)
	var lean := smoothstep(0,1,_tilt)
	var texture_size := art.texture.get_size()
	var fit := minf(art.size.x/texture_size.x,art.size.y/texture_size.y)
	var nozzle := Held.mouth(id)
	var length := Held.length_for(id)
	# A wide jar held at the back of the pan needs room above its mouth.
	# Ease the perspective over the last hand's breadth of the reach.
	var rim_y:float = lens.CENTER.y+lens._float_pan.y-lens.RIM+3.0
	var width_ratio := maxf(nozzle.x,1.0-nozzle.x)*texture_size.x/texture_size.y
	var far_length := minf(length,(rim_y-17.0)/width_ratio)
	length = lerpf(far_length,length,smoothstep(rim_y,rim_y+128.0,_point.y))
	var scale_factor := lerpf(_start_scale,length/(fit*texture_size.y),lift)
	var extent := texture_size*fit*scale_factor
	# Keep the illustrated lip registered to the pour, including the tube
	# stored cap down. A rigid glass jar never flexes while dispensing.
	var pinch := 1.0
	if id==_last_spice and _dosed and _thick and id!="honey":
		pinch -= lean*.055*smoothstep(0,.19,_spray)
	extent.x *= pinch
	var room := maxf(nozzle.x,1.0-nozzle.x)*extent.x
	var drop := clampf(_point.y-room-6.0,15.0,91.0)
	# At the far rim, lower the wrist towards horizontal. Let the mouth
	# move closer to the pot rather than cropping or shrinking the bottle.
	var rise := clampf((_point.y-drop-room-6.0)/extent.y,-.18,.605)
	var pour_angle := -PI*.5-asin(rise)+(PI if nozzle.y>.5 else 0.0)
	var angle := lerpf(lerpf(_start_angle,-.31,lift),pour_angle,lean)
	var reach := ((Vector2(.5,.5)-nozzle)*extent).rotated(angle)
	var centre := _point+_grip_offset.lerp(Vector2(0,-13),lift)
	centre = centre.lerp(_point-Vector2(0,drop)+reach,lean)
	var axis := Vector2.from_angle(angle).abs()
	var inset := (axis*extent.x+Vector2(axis.y,axis.x)*extent.y)*.5+Vector2.ONE*4.0
	centre = centre.clamp(inset,lens.size-inset)
	_mouth = centre-reach
	var button:Button = art.get_parent()
	var local:Transform2D = button.get_global_transform_with_canvas().affine_inverse()*lens.get_global_transform_with_canvas()
	art.position = local*centre-art.pivot_offset
	art.rotation = angle+local.get_rotation()
	art.scale = Vector2(pinch,1)*scale_factor

func _begin_return(flick:bool) -> void:
	_returning = _art
	_return_age = 0.0
	# A fast release can arrive in the same frame as the first motion.
	# The dose is already registered. Only the painted wrist finishes
	# turning, leaving the pointer free to take the next utensil.
	_pour_tail = (1.0-_tilt)*TIP_TIME+.23 if flick else 0.0
	_start_retraction()

func _start_retraction() -> void:
	_return_offset = _returning.position
	_return_angle = _returning.rotation
	_return_scale = _returning.scale

func _rest(art:TextureRect) -> Vector2:
	return (art.get_parent().size-art.size)*.5

func _finish_return() -> void:
	_approach = 0.0
	_pour_tail = 0.0
	if is_instance_valid(_returning):
		_returning.position = _rest(_returning)
		_returning.rotation = 0
		_returning.scale = Vector2.ONE
		_returning.z_index = 0
	_returning = null

func _settle(dt:float) -> void:
	if not is_instance_valid(_returning): return
	if not _returning.is_visible_in_tree():
		_finish_return()
		return
	if _approach>0:
		_approach = maxf(0.0,_approach-dt)
		var progress := 1.0-smoothstep(0.0,REACH,_approach)
		_pose(0,_returning,_last_spice)
		_returning.position = _return_offset.lerp(_returning.position,progress)
		_returning.rotation = lerp_angle(_return_angle,_returning.rotation,progress)
		_returning.scale = _return_scale.lerp(_returning.scale,progress)
		return
	if _pour_tail>0:
		var step := minf(dt,_pour_tail)
		_pose(step,_returning,_last_spice)
		_pour_tail -= step
		if _pour_tail>0: return
		_start_retraction()
		dt -= step
	_return_age += dt
	if _return_age>=RETURN_TIME:
		_finish_return()
		return
	var u := smoothstep(0,RETURN_TIME,_return_age)
	_returning.position = _return_offset.lerp(_rest(_returning),u)-Vector2(0,34*sin(PI*u))
	_returning.rotation = lerpf(_return_angle,0,u)
	_returning.scale = _return_scale.lerp(Vector2.ONE,u)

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
	_spray = POUR_TIME
	queue_redraw()

func busy() -> bool:
	return tap!=0 or not _id.is_empty()

func cancel() -> bool:
	if not busy(): return false
	_stop_water()
	if is_instance_valid(_art):
		var held := _art
		_art = null
		if _returning!=held: held.position = _rest(held)
		_unhighlight(held)
	_id = ""
	_drag = false
	queue_redraw()
	return true

func _notification(what:int) -> void:
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT or what==NOTIFICATION_APPLICATION_FOCUS_OUT or (what==NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree()):
		cancel()
		_finish_return()
		# An interrupted pour must not resume its stream or its loop sound.
		_stream = 0.0
		_spray = 0.0
		_enamel.hide()
		_shade.hide()
		if is_instance_valid(service) and service.pour_time>0:
			service.pour_time = 0.0
			game.world.audio.ui_dispense_mode = ""
		if is_instance_valid(_hover): _unhighlight(_hover)
		queue_redraw()

func _between_stirs() -> bool:
	return lens._keep_grip and (lens._hover_carry or lens._dwell>0)

func release_at_margin() -> bool:
	if not keyboard_tap and cancel(): return true
	# A resting grip has no mouse stroke to release. The dial still might.
	if not _between_stirs(): return false
	lens.knob.finish_turn()
	return true

func _start_water(direction:int, from_key:=false) -> void:
	if service.phase!="pan" or game.modal.visible: return
	cancel()
	# A free hand works the tap. Cancel a live stroke (e.g. keyboard
	# interruption), but don't discard a grip between two stirs.
	if not _between_stirs():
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

func _release_water_button() -> void:
	# After Esc the player may already have started a new stream with W.
	if not keyboard_tap: _stop_water()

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
			if pot.water_ml<=.001: added_water=false
			pot.runoff.received_ml += out
			pot.runoff._receive_sink(out,tint)
		if pot.water_ml<.001 and flood_ml<.001: _stop_water()
	else:
		var incoming := minf(volume,w.pan_free_ml())
		var excess := minf(volume-incoming,FLOOD_ML-flood_ml)
		if incoming>0:
			pot.water_heat = (pot.water_heat*pot.water_ml+22*incoming)/(pot.water_ml+incoming)
			pot.water_ml += incoming
			added_water=true
			pot.tap_aeration = .6
		pot.water_input_ml += incoming+excess
		# A fixed counter has no reachable sink. Keep this overflow separate
		# from the free kitchen's floor until it runs down the drain.
		if excess>0:
			if game.session.heating: game._change_heat("off")
			pot.overflow_water_ml += excess
			var afloat_at:=FLOOD_ML*.84
			var was_below:=flood_ml<afloat_at
			flood_ml += excess
			if was_below and flood_ml>=afloat_at:
				game._persist_achievements(false,"flooded_kitchen")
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
	drain.visible = game.world.pan.water_ml>.001 or flood_ml>0 or tap<0
	if is_instance_valid(_hover) and not _hover.is_visible_in_tree(): _unhighlight(_hover)

func advance(dt:float) -> void:
	time += dt
	refresh()
	var afloat := smoothstep(.30,.84,flood_ml/FLOOD_ML)
	service.rack.position = RACK_AT+Vector2(8*sin(time*1.45),-6+5*cos(time*2.3))*afloat
	oil.position = Vector2(1220,182)+Vector2(19*sin(time*1.85),11*cos(time*2.7))*afloat
	oil.rotation = -.12*afloat*sin(time*2.2)
	for id in service._spices:
		var jar:TextureRect = service._spices[id]
		if jar==_returning or jar==_art: continue
		var phase := time*2.8+float(jar.get_parent().get_index())
		jar.position = _rest(jar)+Vector2(3*sin(phase),7*cos(phase))*afloat
		if jar!=_hover: jar.rotation = sin(phase)*afloat*.21
	if tap!=0:
		_flow(dt*(450.0 if tap>0 else 580.0))
		if tap>0 and game.session.heating and flood_ml>0: game._change_heat("off")
	_stream = move_toward(_stream,1.0 if tap>0 else 0.0,dt*(4.6 if tap>0 else 3.9))
	_enamel.visible=_stream>0
	_shade.visible=_enamel.visible
	if _enamel.visible:_kettle_pose()
	_settle(dt)
	if _drag:
		_carry(dt)
		if _over_pan():
			_next -= dt
			if _next<=0: _drop()
		else: _next = .13
	if is_instance_valid(_hover) and _hover!=_returning and not busy():
		_hover_age += dt
		# Lift only the painted bottle. Neighbours keep their hit areas.
		var raise_by:float = .12 if _hover.get_parent()==oil else .37
		_hover.z_index = 1
		_hover.scale = Vector2.ONE*(1.0+raise_by*smoothstep(0,.16,_hover_age))
		_hover.rotation = -.085*smoothstep(0,.16,_hover_age)
		if _hover_age>=.18: _caption.show()
	if _approach<=0: _spray = maxf(_spray-dt,0)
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
	_enamel.transform=pose
	_shade.transform=pose.translated(Vector2(5,14))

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
	if _approach>0:return
	if _spray>0:
		var t := 1.0-_spray/POUR_TIME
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
	if _pour_tail>0 and _tilt>.92 and _spray>0:
		_ingredient_stream(_last_spice,_mouth,_drip)
		return
	if not _drag or not is_instance_valid(_art): return
	if not _over_pan(): return
	if _dosed and _spray>0 and _last_spice==_id:
		_ingredient_stream(_id,_mouth,_point)
	elif not _dosed:
		# A small contact shadow and glint mark the first drop.
		draw_circle(_point,8,Color("48291c",.28),true,-1,true)
		draw_arc(_point,9,-2.8,-.4,16,Color("fff3ce",.9),2.8,true)

func _ingredient_stream(id:String,mouth:Vector2,landing:Vector2) -> void:
	var item:Dictionary = game._definition(id)
	var tone := Color.from_string(str(item.get("color","dca33a")),Color("dca33a"))
	var mode:String = game.world.get_dispense_mode(item)
	if mode=="powder":
		var scatter := 25.0 if id in ["salt","sugar"] else 17.0
		for i in 23:
			var u := fposmod(time*3.5+i/23.0,1.0)
			var at := mouth.lerp(landing,u*u)+Vector2((2+u*scatter)*sin(75*i),0)
			Marks.grain(self,id,at,2.8 if id=="cumin" else 2.0,i*.47+u,tone)
		return
	var thick := mode=="squeeze"
	var honey := id=="honey"
	var width := 7.6 if thick else (2.4 if honey else 3.6)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 14:
		var u := i/13.0
		var wobble := sin(PI*u)*sin(u*5-time*(6.0 if honey else 14.0))
		var axis := mouth.lerp(landing,u)+Vector2(wobble*(1.0 if thick else 2.1),0)
		var r := width*(1.0-.45*u+.13*wobble)
		if thick or honey: r += width*smoothstep(.71,1.0,u)
		left.append(axis-Vector2(r,0))
		right.append(axis+Vector2(r,0))
	right.reverse()
	draw_colored_polygon(left+right,Color(tone,1.0 if thick else .79))
	draw_polyline(left,Color(tone.lightened(.42),.86),1.7,true)
