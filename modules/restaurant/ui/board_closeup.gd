extends Control
## The board camera projects the live board bodies. Only the knife's actual
## intersection with a body can ask the shared cutting model for a split.
const Art = preload("res://modules/restaurant/assets/truck_art.gd")
const Plate = preload("res://modules/restaurant/ui/plating_canvas.gd")
const Cutting = preload("res://modules/restaurant/domain/cutting_material.gd")
const Board = "res://modules/restaurant/assets/board_above.png"
const CENTER := Vector2(793,445)
const REST := Vector2(1451,461)
const ZOOM := 3.08
const EDGE_HEEL := Vector2(79,101)
const EDGE_TIP := Vector2(178,8)
const EDGE_CENTRE := (EDGE_HEEL + EDGE_TIP)*.5
const KNIFE_SCALE := 1.9
const GRIP := Vector2(37,122)
const HANDLE := [Vector2(1,141),Vector2(16,149),Vector2(83,102),Vector2(64,85)]
const BOARD_AREA := Rect2(269,89,1040,704)
const Sprites = preload("res://modules/restaurant/assets/sprite_library.gd")
var game: Node
var english: bool
var backdrop: Texture2D
var knife: Texture2D
var faces := {}
var hint: Label
var _hand := Node2D.new()
var _blade := REST
var _origin := Vector2.INF
var _armed := false
var _picked_up := false
var _stroke := false
var _grip_mode := false
var _anchor := Vector2(91,75)
var _grip_offset := Vector2.ZERO
var _bounce := 0.0
var _draw_through := Vector2.ZERO
var _contact_time := .14
var _cut_resistance := .3
var _lift := 0.0
var _angle := -.76
var _travel_angle := cut_angle(Vector2.LEFT)
var _tip_for := 0.0
var _transition: Tween
var _heat_shown := ""

func _ready() -> void:
	name = "BoardCloseup"
	hide()
	size = Vector2(1600,900)
	pivot_offset = CENTER
	clip_contents = true
	english = game.context.get("locale","zh") == "en"
	knife = Art.texture("knife")
	add_child(_hand)
	_hand.draw.connect(_paint_knife)
	var back:Button = game._dock_button(self,"Back to counter" if english else "回到台面",leave,194,29)
	back.name = "BoardBack"
	back.position = Vector2(43,44)
	var stock:Button = game._dock_button(self,"Ingredients" if english else "取食材",_stock,194)
	stock.name = "BoardStock"
	stock.position = Vector2(43,111)
	hint = game.truck_room.object_caption(self,"",Rect2(390,805,806,58),28)
	set_process(false)

func _stock() -> void:
	stop_gesture()
	if is_instance_valid(game.service):
		game.service.shop()
		return
	stop_gesture()
	game._board_stock = true
	game._show_pantry()

func enter() -> void:
	if visible or game.modal.visible: return
	if not backdrop:
		if FileAccess.file_exists(Board):
			var pixels := Image.new()
			if pixels.load_png_from_buffer(FileAccess.get_file_as_bytes(Board)) == OK:
				backdrop = ImageTexture.create_from_image(pixels)
		else:
			backdrop = load(Board)
	if not backdrop: return
	game.world.set_controls_enabled(false,true)
	game.world.set_meta("closeup_live",true)
	show()
	set_process(true)
	_tip_for = 0
	_heat_shown = ""
	_process(0)
	if not visible: return
	scale = Vector2.ONE*1.024
	_transition = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_transition.tween_property(self,"scale",Vector2.ONE,.18)

func stop_gesture() -> void:
	_stroke = false
	_origin = Vector2.INF
	_picked_up = false
	_grip_mode = false
	_armed = false
	_anchor = Vector2(91,75)
	_blade = REST
	_bounce = 0
	_angle = -.76
	_hand.queue_redraw()

func leave() -> void:
	if not visible: return
	stop_gesture()
	if _transition: _transition.kill()
	hide()
	set_process(false)
	_blade = REST
	_bounce = 0
	_lift = 0
	_angle = -.76
	for record in faces.values():
		record.art.queue_free()
		record.shadow.queue_free()
	faces.clear()
	game.world.set_meta("closeup_live",false)
	game.world.set_controls_enabled(not game.modal.visible and not is_instance_valid(game.service))
	game._next_step()

func _notification(what:int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and visible: stop_gesture()

func note(zh:String,en:String) -> void:
	hint.text = en if english else zh
	_tip_for = 1.65

func project(p:Vector2) -> Vector2:
	return CENTER + (p-game.world.cutting_board.rect().get_center())*ZOOM

func unproject(p:Vector2) -> Vector2:
	return game.world.to_global(game.world.cutting_board.rect().get_center()+(p-CENTER)/ZOOM)

func _process(dt:float) -> void:
	if game.modal.visible and _armed: stop_gesture()
	mouse_default_cursor_shape = Control.CURSOR_CROSS if _armed else (Control.CURSOR_POINTING_HAND if _handle_hit(get_local_mouse_position()) else Control.CURSOR_ARROW)
	if game.world.truck_burner.charred or game.world.material_play.power_out:
		leave()
		return
	# The pan still cooks while the player slices. Keep its live setting
	# on the existing view switch instead of covering the board with a HUD.
	var heat:String = game.session.heat_level if game.session.heating else "off"
	if heat != _heat_shown:
		_heat_shown = heat
		var swap:Button = get_node("SwapView")
		var labels := {"low":"Pan · Low","medium":"Pan · Med","high":"Pan · High"} if english else {"low":"看锅 · 小火","medium":"看锅 · 中火","high":"看锅 · 大火"}
		swap.text = labels.get(heat,"Pan view" if english else "看锅里")
		swap.accessibility_name = swap.text
	var live := {}
	var sliced := false
	var has_egg := false
	for body in game.world._foods.get_children():
		if not game.prep.available(body): continue
		var id:int = body.get_instance_id()
		var source:Node2D = body.get_node_or_null("FoodArt")
		if not source: continue
		live[id] = true
		has_egg = has_egg or game.world._is_whole_egg(body)
		sliced = sliced or bool(body.get_meta("cut",false))
		if not faces.has(id):
			# Prepare the registered inside material while the ingredient is put
			# on the board, not during the first physical knife contact.
			preload("res://modules/restaurant/assets/cut_state_library.gd").interior_texture(str(body.get_meta("id","")))
			var art := Plate.copy_paint(source)
			# The original alpha preserves gaps between leaves and cut faces.
			var shadow := Plate.copy_paint(source)
			shadow.modulate = Color(.21,.105,.02,.21)
			add_child(shadow)
			move_child(shadow,0)
			add_child(art)
			faces[id] = {"art":art,"body":body,"shadow":shadow}
		var face:Node2D = faces[id].art
		face.transform = Transform2D(body.rotation,project(body.position))*source.transform
		face.scale *= ZOOM
		faces[id].shadow.transform = face.transform
		faces[id].shadow.position += Vector2(3,5+body.board_height)
		var poly: PackedVector2Array = body.get_meta("fragment_polygon")
		faces[id].outline = Transform2D(body.rotation,body.get_meta("thermal_shape",Vector2.ONE)*ZOOM,0.0,project(body.position))*poly
	for id in faces.keys():
		if not live.has(id):
			faces[id].art.queue_free()
			faces[id].shadow.queue_free()
			faces.erase(id)
	if _hand.get_index()!=get_child_count()-1: move_child(_hand,-1)
	_tip_for -= dt
	_bounce = maxf(0,_bounce-dt)
	var lifted := _armed or _bounce>0
	_lift = move_toward(_lift,1.0 if lifted else 0.0,dt*7.2)
	_angle = lerp_angle(_angle,_travel_angle if lifted else -.76,1-exp(-dt*22))
	if not lifted: _blade = _blade.lerp(REST,1-exp(-dt*25.0))
	if _tip_for<=0:
		if faces.is_empty():
			if is_instance_valid(game.service): hint.text = "Take more from the fridge or cupboard." if english else "可以再去冰箱或柜子拿一些。"
			else: hint.text = "Choose an ingredient to put on the board." if english else "点「取食材」，挑一样放上案板。"
		elif has_egg and is_instance_valid(game.service) and not _armed:
			hint.text = "Tap the egg, then tap the pan rim." if english else "点鸡蛋，再点锅沿磕开。"
		else:
			if _armed:
				hint.text = "Press or swipe to cut. Right-click to put the knife down." if english else "按下或划过切开，右键放下刀。"
			elif sliced:
				hint.text = "Ready for the pan. Pick up the knife to slice more." if english else "切好了，可以下锅；拿刀可继续切。"
			else:
				hint.text = "Pick up the knife by its handle first." if english else "先拿起右侧的刀柄。"
	_hand.queue_redraw()
	queue_redraw()

func _draw() -> void:
	if not backdrop: return
	var frame := backdrop.get_size()*maxf(size.x/backdrop.get_width(),size.y/backdrop.get_height())
	draw_texture_rect(backdrop,Rect2((size-frame)*.5,frame),false)

func cut_angle(travel: Vector2) -> float:
	# The tip stays left on crosscuts and away from the cook on lengthwise cuts.
	var edge := travel.normalized()
	if absf(edge.x) >= absf(edge.y):
		if edge.x > 0: edge = -edge
	elif edge.y > 0:
		edge = -edge
	return wrapf(edge.angle()-(EDGE_TIP-EDGE_HEEL).angle(),-PI,PI)

func _knife_pose() -> Transform2D:
	# Reflect across the diagonal heel-to-tip axis, not the bitmap's x axis.
	# The spine now stays above the cutting edge with the handle on the right.
	var sink := sin(PI*clampf(_bounce/_contact_time,0,1))
	var rock := lerpf(.006,.028,_cut_resistance)*sink
	var angle := _angle + rock + 2.0*(EDGE_TIP-EDGE_HEEL).angle()
	var at := _blade + Vector2(0,5*sink)
	if _bounce > 0 and not _armed:
		at += _draw_through * (smoothstep(0.0,1.0,1.0-_bounce/_contact_time)-.5)
	var pose := Transform2D(angle,Vector2(1,-1)*KNIFE_SCALE,0.0,at)
	pose.origin -= pose.basis_xform(_anchor)
	return pose

func _paint_knife() -> void:
	if not knife: return
	var pose := _knife_pose()
	_hand.draw_set_transform_matrix(pose.translated(Vector2(2,4+3*_lift)))
	_hand.draw_texture(knife,Vector2.ZERO,Color(.25,.10,.02,.17))
	_hand.draw_set_transform_matrix(pose)
	_hand.draw_texture(knife,Vector2.ZERO)
	_hand.draw_set_transform(Vector2.ZERO)

func _press_cut(p: Vector2) -> void:
	# A single fast drag can arrive as just down on the handle and up on the fruit.
	# A tap and a handle drop must both land on visible food.
	if not _armed or not BOARD_AREA.has_point(p): return
	var axis := (EDGE_TIP-EDGE_HEEL).rotated(_travel_angle).normalized()
	for record in faces.values():
		var body: RigidBody2D = record.body
		if not game.prep.available(body) or not game.world._board_cut_candidate(body): continue
		if not Geometry2D.is_point_in_polygon(p,record.outline): continue
		var definition: Dictionary = body.get_meta("definition")
		var local: Vector2 = record.art.transform.affine_inverse()*p
		if body.get_meta("cut",false):
			local = (local - record.art.art_offset)/Sprites.displayed_scale(definition)
		if Sprites.alpha_at(Sprites.art_id(definition),local)<.35: continue
		# A tap has no stroke direction. Cross the preceding cut so a second
		# press separates the pieces instead of sliding one under its neighbour.
		if not _picked_up and body.get_meta("cut",false):
			var cross: Vector2 = body.get_meta("cut_axis",Vector2.ZERO)
			if not cross.is_zero_approx():
				axis = cross.rotated(body.rotation).normalized()
		# The press selects a point, not necessarily the middle of the cut.
		# Find both edges on this body only, then centre the knife on their span.
		var reach := axis * BOARD_AREA.size.length()
		var line: PackedVector2Array = game.world._knife_chord(body,unproject(p-reach),unproject(p+reach))
		if line.is_empty():
			note("换个位置再切。","Try a wider slice.")
		else:
			_travel_angle = cut_angle(axis)
			_split(body,line,axis,true)
		return

func _drop_edge_cut() -> void:
	if not _armed or not _picked_up: return
	var pose:=_knife_pose()
	var a:Vector2=pose*EDGE_HEEL
	var b:Vector2=pose*EDGE_TIP
	var axis:Vector2=(b-a).normalized()
	for record in faces.values():
		var body:RigidBody2D=record.body
		if not game.prep.available(body) or not game.world._board_cut_candidate(body):continue
		# Only the finite, visible blade may press through this ingredient.
		# Its midpoint need not land inside a small mushroom or narrow slice.
		var chord:PackedVector2Array=game.world._knife_chord(body,unproject(a),unproject(b))
		if chord.is_empty():continue
		var touches:=false
		for fraction:float in [.2,.4,.6,.8]:
			var at:Vector2=project(game.world.to_local(chord[0].lerp(chord[1],fraction)))
			if _art_hit(record,at):touches=true;break
		if not touches:continue
		_travel_angle=cut_angle(axis)
		_split(body,chord,axis,true)
		return

func _try_cut(p: Vector2) -> void:
	if not _armed or not _origin.is_finite() or not _stroke: return
	var delta := p-_origin
	if delta.length() < 12: return
	_travel_angle = cut_angle(delta)
	var a := unproject(_origin)
	var b := unproject(p)
	var w = game.world
	for record in faces.values():
		var body = record.body
		if not game.prep.available(body) or not w._board_cut_candidate(body): continue
		var line: PackedVector2Array = w._knife_chord(body,a-delta.normalized()*180,b+delta.normalized()*180)
		if line.is_empty(): continue
		var first := project(w.to_local(line[0]))
		var last := project(w.to_local(line[1]))
		if (p-last).dot(delta)<0 or (_origin-first).dot(delta)>0 and not Geometry2D.is_point_in_polygon(_origin,record.outline): continue
		if delta.length()<maxf(16,first.distance_to(last)*.32): continue
		_split(body,line,delta.normalized())
		return

func _split(body: RigidBody2D, line: PackedVector2Array, axis: Vector2, press := false) -> void:
	var midpoint := (line[0]+line[1])*.5
	var response := Cutting.profile(body.get_meta("definition",{}),body.get_meta("thermal",{}))
	var parts: Array = game.world.split_food(body,axis.orthogonal(),midpoint,6)
	_stroke = false
	_picked_up = false
	_grip_mode = false
	if parts.is_empty():
		note("这里切不开，换个位置或整份下锅。","Try a wider slice, or add it whole.")
	else:
		_draw_through = Vector2.ZERO
		if press:
			# When the cut is wider than the edge, draw the blade along it.
			var span := project(game.world.to_local(line[1])).distance_to(project(game.world.to_local(line[0])))
			var blade_length := EDGE_HEEL.distance_to(EDGE_TIP) * KNIFE_SCALE
			_draw_through = axis * maxf(span - blade_length, 0.0)
		_contact_time = response.contact + _draw_through.length()/1250.0
		_cut_resistance = response.resistance
		_bounce = _contact_time
		_lift = 1.0
		_angle = _travel_angle
		_anchor = EDGE_CENTRE
		_blade = project(game.world.to_local(midpoint))
		note("切好了。还可以再切，或点「备菜下锅」。","Slice again or tap Add to pan.")

func handle_point() -> Vector2:
	return _knife_pose()*GRIP

func _handle_hit(p:Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(_knife_pose().affine_inverse()*p,PackedVector2Array(HANDLE))

func _food_hit(p:Vector2) -> bool:
	for record in faces.values():
		var body:RigidBody2D=record.body
		if not game.prep.available(body) or not Geometry2D.is_point_in_polygon(p,record.outline):continue
		if _art_hit(record,p):return true
	return false

func _art_hit(record:Dictionary,p:Vector2) -> bool:
	var definition:Dictionary=record.body.get_meta("definition",{})
	var at:Vector2=record.art.transform.affine_inverse()*p
	if record.body.get_meta("cut",false):at=(at-record.art.art_offset)/Sprites.displayed_scale(definition)
	return Sprites.alpha_at(Sprites.art_id(definition),at)>.35

func _pick_knife(p:Vector2) -> void:
	var grip := handle_point()
	_armed = true
	_picked_up = true
	_grip_mode = true
	_anchor = GRIP
	_blade = grip
	_grip_offset = grip-p
	_travel_angle = cut_angle(Vector2.LEFT)
	_angle = _travel_angle
	_origin = Vector2.INF
	_stroke = false
	game.world.audio.play_effect("knife_lift",.55)
	note("拿好了。拖动刀刃，或在食材上按下划切。","Knife in hand. Move its edge, or press and swipe on the food.")

func _end_stroke() -> void:
	_stroke = false
	_origin = Vector2.INF
	_picked_up = false
	_grip_mode = false
	# Keep the knife in hand between cuts. Its handle remains at the last grip,
	# rather than teleporting to the parked knife after every release.
	if _bounce<=0 and _armed:
		var grip := handle_point()
		_anchor = GRIP
		_blade = grip
		_grip_offset = grip-get_local_mouse_position()

func _grip_motion(p:Vector2) -> Vector2:
	_blade = p+_grip_offset
	return _knife_pose()*EDGE_CENTRE

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
			if _armed:
				game.world.audio.play_effect("knife_rest",.6)
				stop_gesture()
			elif is_instance_valid(game.service): game.service.shop()
			else: leave()
			accept_event()
			return
		if event.button_index!=MOUSE_BUTTON_LEFT: return
		if event.canceled:
			stop_gesture()
		elif event.pressed:
			if game.prep.cancel(): accept_event(); return
			if is_instance_valid(game.service):
				for record in faces.values():
					if not game.world._is_whole_egg(record.body) or not _art_hit(record,event.position): continue
					if _armed:
						note("鸡蛋不用切，右键放下刀。","Put the knife down with a right-click.")
					else:
						stop_gesture()
						game.prep._send([record.body])
					accept_event()
					return
			if not _armed:
				if _handle_hit(event.position): _pick_knife(event.position)
				elif BOARD_AREA.has_point(event.position): note("先拿起右侧的刀柄。","Pick up the knife by its handle first.")
			elif BOARD_AREA.has_point(event.position):
				var edge:Vector2=_knife_pose()*EDGE_CENTRE
				# In hand, the handle follows the pointer. A blank start must
				# not be mistaken for grabbing that same handle a second time.
				# Use the real edge only when it is ALREADY touching visible food;
				# otherwise the pointer's complete stroke is the intended cut.
				if not _food_hit(event.position) and _food_hit(edge):
					var grip:=handle_point()
					_grip_mode = true
					_picked_up = true
					_anchor = GRIP
					_blade = grip
					_grip_offset = grip-event.position
					_origin = edge
					_stroke = true
				else:
					_picked_up = false
					_grip_mode = false
					_anchor = EDGE_CENTRE
					_stroke = true
					_origin = event.position
					_blade = _origin
			elif _handle_hit(event.position):
				_grip_mode = true
				_picked_up = true
				_grip_offset = handle_point()-event.position
				_anchor = GRIP
				_blade = event.position+_grip_offset
		elif _armed:
			if _grip_mode:
				var edge := _grip_motion(event.position)
				if _origin.is_finite(): _try_cut(edge)
				# Dropping the edge onto the food is the second physical cutting path.
				if _picked_up:
					_drop_edge_cut()
					# A wide ingredient may need the existing visible draw-through.
					# That fallback still requires real food under the edge midpoint.
					if _picked_up and BOARD_AREA.has_point(edge): _press_cut(edge)
			elif _origin.is_finite():
				_try_cut(event.position)
				if _stroke and event.position.distance_to(_origin)<5: _press_cut(event.position)
			_end_stroke()
		accept_event()
	elif event is InputEventMouseMotion and _armed:
		if _bounce>0 and not _stroke and not _grip_mode:
			accept_event()
			return
		if _grip_mode:
			var edge := _grip_motion(event.position)
			if event.button_mask&MOUSE_BUTTON_MASK_LEFT:
				if not _origin.is_finite() and BOARD_AREA.has_point(edge):
					_origin = edge
					_stroke = true
				_try_cut(edge)
		elif event.button_mask&MOUSE_BUTTON_MASK_LEFT and _stroke:
			_blade = event.position
			_try_cut(_blade)
		else:
			if _anchor!=GRIP:
				var grip := handle_point()
				_anchor = GRIP
				_blade = grip
				_grip_offset = grip-event.position
			_blade = event.position+_grip_offset
		accept_event()
