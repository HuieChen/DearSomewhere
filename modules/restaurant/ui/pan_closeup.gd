extends Control
## Straight-down camera on the same skillet. The illustrated hob is independent
## of the room painting. This view never creates, moves or re-registers a meal.
const BACKGROUND := "res://modules/restaurant/assets/pan_above.png"
const Plate = preload("res://modules/restaurant/ui/plating_canvas.gd")
const Pan = preload("res://modules/restaurant/world/pan_geometry.gd")
const Art = preload("res://modules/restaurant/assets/truck_art.gd")
const Reactions = preload("res://modules/restaurant/world/cooking_reactions.gd")
const CENTER := Vector2(791,436)
const RIM := 349.0
var game: Node
var english: bool
var knob: Control
var heat_name: Label
var back: Button
var hint: Label
var backdrop: Texture2D
var pieces: Dictionary = {}
var _top: Node2D
var _transition: Tween
var _leaving := false
var _last := Vector2.INF
var _time := 0.0
var _splash := 0.0
var _wet := 0.0
var _steam := 0.0
var _touched := {}
var _tool: Texture2D

func _ready() -> void:
	name = "PanCloseup"
	hide()
	size = Vector2(1600,900)
	pivot_offset = CENTER
	clip_contents = true
	english = game.context.get("locale","zh") == "en"
	_top = Node2D.new()
	add_child(_top)
	_top.draw.connect(_paint_surface)
	back = game._dock_button(self, "Back to counter" if english else "回到台面", leave, 194, 29)
	back.position = Vector2(43,44)
	knob = preload("res://modules/restaurant/ui/stove_knob.gd").new()
	knob.english = english
	knob.size = Vector2(114,92)
	# Centre the live control inside the recessed socket of the new painting.
	knob.scale = Vector2.ONE*2.43
	knob.position = Vector2(1326,673)-knob.CENTER*knob.scale
	knob.heat_selected.connect(game._change_heat)
	add_child(knob)
	heat_name = game.truck_room.object_caption(self,"",Rect2(1220,783,212,49),28)
	hint = game.truck_room.object_caption(self,"",Rect2(44,793,298,50),26)
	set_process(false)

func enter() -> void:
	var w = game.world
	if visible or not w.controls_enabled or game.modal.visible or not w.pan.on_stove() or w.plated: return
	if w._knife_held or is_instance_valid(w._held) or w.has_active_utensil() or w.lid.active or w.plate.active or w.pan.faucet_dragging: return
	if not w.lid.parked:
		game._notify("Lift the lid first." if english else "先把锅盖放回架子上。")
		return
	if backdrop == null:
		# A standard Godot export has an imported PNG. Incremental builds carry
		# the same lossless source in the update archive.
		if FileAccess.file_exists(BACKGROUND):
			var pixels := Image.new()
			if pixels.load_png_from_buffer(FileAccess.get_file_as_bytes(BACKGROUND)) == OK:
				backdrop = ImageTexture.create_from_image(pixels)
		else:
			backdrop = load(BACKGROUND)
		if backdrop == null: return
	_tool = Art.texture("spatula")
	_leaving = false
	w.set_controls_enabled(false,true)
	show()
	set_process(true)
	_process(0.0)
	# Keep the room completely behind the new shot. A crossfade would put
	# the guest in the pan and briefly expose two competing stove dials.
	# A little overscan keeps the frame covered throughout the settle.
	scale = Vector2.ONE*1.024
	_transition = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_transition.tween_property(self,"scale",Vector2.ONE,.18)

func stop_gesture() -> void:
	_last = Vector2.INF
	_touched.clear()
	knob.finish_turn()

func leave(immediate := false) -> void:
	if not visible or (_leaving and not immediate): return
	_leaving = true
	stop_gesture()
	if _transition: _transition.kill()
	if immediate:
		_finish()
		return
	_transition = create_tween()
	_transition.tween_property(self,"scale",Vector2.ONE*1.018,.105).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_transition.tween_callback(_finish)

func _finish() -> void:
	hide()
	set_process(false)
	for record in pieces.values(): record.art.queue_free()
	pieces.clear()
	_leaving = false
	game.world.set_controls_enabled(not game.modal.visible)
	game._update_hud()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and visible and is_instance_valid(knob):
		stop_gesture()

func _process(dt: float) -> void:
	var w = game.world
	if not w.pan.on_stove() or w.truck_burner.charred or w.material_play.power_out:
		leave(true)
		return
	_time += dt
	_splash = maxf(0.0,_splash-dt*1.7)
	var heat: String = game.session.heat_level if game.session.heating else "off"
	knob.sync_heat(heat,w.reactions.pan_c,not _leaving and w.truck_burner.wet_seconds<=0.0)
	heat_name.text = (["Heat off","Low heat","Medium heat","High heat"] if english else ["炉火已关","小火","中火","大火"])[knob.level_index]
	if w.truck_burner.wet_seconds>0.0: heat_name.text = "Wet burner" if english else "炉头还没干"
	_wet = clampf(w.pan.water_ml/300.0,0,1)
	_steam = smoothstep(61.0,99.0,w.pan.water_heat)*minf(1.0,_wet*6)
	var live := {}
	for body: RigidBody2D in w._foods.get_children():
		if body.is_queued_for_deletion() or body.get_meta("plated",false) or body.get_meta("on_board",false): continue
		var id := body.get_instance_id()
		if not w.pan.contains_food(body) and not (pieces.has(id) and body.get("turning")==true): continue
		var source := body.get_node_or_null("FoodArt") as Node2D
		if source == null: source = body.get_node_or_null("SauceBlob") as Node2D
		if source == null: continue
		live[id] = true
		if not pieces.has(id):
			var art := Plate.copy_paint(source)
			add_child(art)
			# Separate stacked slices along the newly visible axis. Preserve
			# this lane while stirring instead of sorting by a jittering y.
			var lane := 0.0
			if body.get_meta("cut",false):
				lane = 104.0 if pieces.size()%2 else -80.0
			var outline: PackedVector2Array = body.get_meta("fragment_polygon",PackedVector2Array())
			if outline.size()>=3: outline = Geometry2D.convex_hull(outline)
			pieces[id] = {"body":body,"art":art,"depth":0.0,"lane":lane,"outline":outline}
		var record: Dictionary = pieces[id]
		var face: Node2D = record.art
		if body.has_meta("thermal"):
			face.set("thermal",body.get_meta("thermal"))
			face.set("heat",body.get_meta("cooking_heat",0.0))
			face.set("softness",body.get_meta("softness",0.0))
			face.set("coating",body.get_meta("surface_sauce",{}))
			_steam = maxf(_steam,.25*smoothstep(60.0,104.0,float(body.get_meta("thermal").get("core_c",22.0))))
		# Lateral motion is the actual pan-local position. Depth is a bounded
		# presentation coordinate for the side-view pile, never a second body.
		var pos: Vector2 = w.pan.local_point(body.position)-Pan.CENTER
		record.depth = move_toward(record.depth,0.0,dt*6.0)
		var at := Vector2(pos.x*2.48,(pos.y+8.0)*3.25+record.depth+record.lane)
		face.rotation = body.rotation-w.pan.angle
		face.scale = source.scale*2.18
		# Respect the longest actual corner rather than assuming every
		# fragment is a circle with its centre on the grip.
		var safe := 256.0
		var direction := at.normalized()
		var basis := Transform2D(face.rotation,face.scale,0.0,Vector2.ZERO)
		for vertex: Vector2 in record.outline:
			var v := basis*vertex
			var along := direction.dot(v)
			safe = minf(safe, sqrt(maxf(0,RIM*RIM-v.length_squared()+along*along))-along)
		face.position = CENTER+at.limit_length(maxf(0.0,safe))
	for id in pieces.keys():
		if not live.has(id):
			pieces[id].art.queue_free()
			pieces.erase(id)
	if _top.get_index()!=get_child_count()-1: move_child(_top,-1)
	hint.visible = not pieces.is_empty() or _wet>0.0
	hint.text = "Drag to stir" if english else "按住划动，翻拌"
	queue_redraw()
	_top.queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if _leaving: return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			leave()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			stop_gesture()
			if event.pressed and event.position.distance_to(CENTER)<RIM: _last = event.position
			elif event.pressed and Rect2(1170,390,372,93).has_point(event.position): leave()
		accept_event()
	elif event is InputEventMouseMotion and _last.is_finite():
		if not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			stop_gesture()
			return
		var p: Vector2 = CENTER+(event.position-CENTER).limit_length(RIM-23)
		_sweep(_last,p)
		_last = p
		accept_event()

func _sweep(a: Vector2,b: Vector2) -> void:
	var step := (b-a).limit_length(68)
	if step.length()<.5: return
	var w = game.world
	var contact := false
	for id in pieces:
		var record: Dictionary = pieces[id]
		var body: RigidBody2D = record.body
		if not is_instance_valid(body) or body.freeze or not w.pan.contains_food(body): continue
		var at: Vector2 = record.art.position
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at,a,b))>74: continue
		var distance := step.length()/2.55
		if body.has_meta("thermal"):
			w.reactions.stir(body,distance,false)
			_touched[id] = float(_touched.get(id,0.0))+distance
			if _touched[id]>38.0 and step.y < -3.0 and body.has_method("turn_over"):
				body.turn_over(w,step.length())
				_touched[id] = -1000.0
		record.depth = clampf(record.depth+step.y*.65,-105.0,105.0)
		var pos: Vector2 = w.pan.local_point(body.position)-Pan.CENTER
		# No forced teleport. Push tangentially, taper at the walls and
		# leave the existing contacts in charge of the landing.
		var toward := step.x if step.x*pos.x<=0.0 else step.x*(1.0-smoothstep(45.0,86.0,absf(pos.x)))
		body.apply_central_impulse(Vector2(clampf(toward*.58,-14,14),0)*body.mass)
		if not contact:
			w.audio.play_effect(w.audio.food_stir_profile(body),.65)
			w.audio.play_effect("stir_metal",.42)
			contact = true
	if _wet>0.0:
		_splash = minf(1.0,_splash+step.length()*.013)
		w.pan.medium.stir(step.length()*.3)
		if not contact: w.audio.play_effect("stir_water",.53)

func _draw() -> void:
	if not backdrop: return
	var frame := backdrop.get_size()*maxf(size.x/backdrop.get_width(),size.y/backdrop.get_height())
	draw_texture_rect(backdrop,Rect2((size-frame)*.5,frame),false)
	if _wet>0.0:
		var broth: Color = game.world.pan.medium.appearance(game.world.pan.water_ml)
		broth.a = clampf(broth.a*(.62+.26*sqrt(_wet)),.15,.8)
		var radius := lerpf(257,346,sqrt(_wet))
		draw_circle(CENTER,radius,broth,true,-1,true)
		draw_arc(CENTER,radius-3,3.43,4.92,48,Color(1,.96,.77,.4),4,true)
		for i in 4:
			var start := i*1.57+_time*.26
			draw_arc(CENTER,radius-12-i*5-sin(_time*3+i)*5,start,start+.58,18,Color(1,1,.9,.09+.21*_splash),3,true)
	for record in pieces.values():
		var outline: PackedVector2Array = record.outline
		if outline.size()<4: continue
		outline.resize(outline.size()-1)
		if game.world.pan.water_ml < 12.0 and record.body.get("turning") != true:
			var at: Vector2 = record.art.position + Vector2(0,11)
			var room := RIM - CENTER.distance_to(at)
			var spread := minf(room,clampf(float(record.body.get_meta("cut_radius",22.0))*2.1,18.0,63.0))
			Reactions.draw_food_juices(self,record.body,at,Vector2(spread,spread*.42))
		draw_set_transform(record.art.position+Vector2(3,6),record.art.rotation,record.art.scale)
		draw_colored_polygon(outline,Color(.07,.04,.02,.13))
	draw_set_transform(Vector2.ZERO)

func _paint_surface() -> void:
	# A shallow wash over the submerged part joins the food to the liquid.
	# Its strength follows the quantity left, including after ladling.
	if _wet>0:
		var tint: Color = game.world.pan.medium.appearance(game.world.pan.water_ml)
		tint.a = .14*sqrt(_wet)
		_top.draw_circle(CENTER,lerpf(257,346,sqrt(_wet)),tint,true,-1,true)
	if _wet>0 and _steam>0:
		for i in int(44*_steam):
			var phase := fposmod(_time*(.8+i%4*.13)+i*.31,1.0)
			var at := CENTER+Vector2.from_angle(i*2.39996)*(94+i%9*20)
			_top.draw_arc(at,1+phase*(5+i%5),.1,5.4,14,Color(1,1,.88,(1.0-phase)*.7),1.9,true)
	if _steam>.01:
		for i in 7:
			var phase := fposmod(_time*.39+i*.371,1.0)
			var at := CENTER+Vector2.from_angle(i*2.4)*156-Vector2(0,phase*112)
			_top.draw_set_transform(at,sin(_time+i)*.45,Vector2(.77,1.33))
			for j in 5:
				_top.draw_circle(Vector2.ZERO,phase*45+19+j*8,Color(1,.95,.84,sin(PI*phase)*_steam*.027),true,-1,true)
		_top.draw_set_transform(Vector2.ZERO)
	if _last.is_finite():
		_top.draw_set_transform(_last,.67,Vector2.ONE*1.68)
		var rect := Rect2(Vector2(-42,-31),_tool.get_size())
		_top.draw_texture_rect(_tool,Rect2(rect.position+Vector2(5,7),rect.size),false,Color(.12,.09,.08,.3))
		_top.draw_texture_rect(_tool,rect,false)
		_top.draw_set_transform(Vector2.ZERO)
