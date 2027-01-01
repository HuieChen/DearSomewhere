extends Control
## The board camera projects the live board bodies. Only the knife's actual
## intersection with a body can ask the shared cutting model for a split.
const Art = preload("res://modules/restaurant/assets/truck_art.gd")
const Plate = preload("res://modules/restaurant/ui/plating_canvas.gd")
const Cutting = preload("res://modules/restaurant/domain/cutting_material.gd")
const CENTER := Vector2(793,445)
# Scale from the grip so the original pickup point stays under the hand.
const REST := Vector2(1448.46,597)
# Fit the basket first. Adjust the carrot inside its reserved space only.
const CARROT_SCALE := .95
const ZOOM := 4.14
const SMALL_ZOOM := 5.15
var _zoom := ZOOM
var _projections := {}
const EDGE_HEEL := Vector2(79,101)
const EDGE_TIP := Vector2(178,8)
const EDGE_CENTRE := (EDGE_HEEL + EDGE_TIP)*.5
# A 394-unit edge spans 38% of the 1040-unit working surface.
const KNIFE_SCALE := 2.90
# Grip a little closer to the bolster. At the bottom of a full board
# the heel must clear the food before the pointer leaves the window.
const GRIP := Vector2(42,118)
const HANDLE_END := Vector2(10,144)
const PICKUP_SLOP := 9.0
# Include the flared sides and rounded butt of the wooden grip, with
# a few pixels of tolerance at 960 wide. Keep the metal out of reach.
const HANDLE := [
	Vector2(-1,136),Vector2(-1,143),Vector2(10,156),
	Vector2(18,156),Vector2(86,102),Vector2(67,79),
]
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
var _sample := Vector2.INF
var _armed := false
var _picked_up := false
var _stroke := false
var _grip_mode := false
var _anchor := GRIP
var _grip_offset := Vector2.ZERO
var _rise_start := Vector2.INF
# A short tap may finish before the knife has crossed from the rail.
const REACH_TIME := .095
var _reach_from := Vector2.INF
var _reach_elapsed := 0.0
var _tap_released := false
var _reach_time := REACH_TIME
# Keep one follow-up press while the current cut lands. Never replay
# a long backlog after the cook has stopped clicking.
var _next_tap := Vector2.INF
var _next_held := false
var _repeat_at := Vector2.INF
var _repeat_batch := ""
var _repeat_left := 0.0
var _step_over := Vector2.ZERO
var _pickup_at := Vector2.INF
var _bounce := 0.0
var _draw_through := Vector2.ZERO
var _press_shift := Vector2.ZERO
var _pressure := 0.0
var _contact_time := .14
var _cut_resistance := .3
var _lift := 0.0
var _angle := -.76
var _travel_angle := cut_angle(Vector2.LEFT)
# Turn about the active contact, even at low pointer sampling rates.
const QUARTER_TIME := .128
# A frame spent elsewhere (window focus, for example) cannot consume
# a whole new wrist movement on the first draw after that frame.
const MAX_WRIST_STEP := 1.0/24.0
var _usual_frame := 1.0/60.0
var _turn_duration := 0.0
var _turn_elapsed := 0.0
var _turn_arc := 0.0
var _turn_entry := 0.0
var _turn_speed := 0.0
var _carry_from := Vector2.INF
var _carry_progress := 0.0
var _turn_remaining := 0.0
var _turning:bool:
	get: return not is_zero_approx(_turn_remaining)
var _tip_for := 0.0
var _transition: Tween
var _heat_shown := ""
var _hover_height := 0.0
var _hovered := false
var _locked_axis := false
var _free_angle := 0.0
var _aim := Vector2.INF
var _press_at := Vector2.INF
var _dwell := 0.0
var _hits := 0
var _held_batch := ""
var _chop_at := Vector2.INF
var _last_contact := Vector2.INF
const HOLD_TIME := .235
const CUT_SPACING := 48.0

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
	mouse_exited.connect(func(): _hovered = false)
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
		backdrop = Art.counter_texture(Art.BOARD)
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
	_armed = false
	_next_tap = Vector2.INF
	_next_held = false
	_repeat_left = 0.0
	_step_over = Vector2.ZERO
	_carry_from = Vector2.INF
	_turn_remaining = 0.0
	_turn_speed = 0.0
	_pressure = 0.0
	_end_stroke()
	_locked_axis = false
	_hover_height = 0.0
	_hovered = false
	_tip_for = 0.0
	if is_instance_valid(hint): hint.text = ""
	_anchor = GRIP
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
	_projections.clear()
	game.world.set_meta("closeup_live",false)
	game.world.set_controls_enabled(not game.modal.visible and not is_instance_valid(game.service))
	game._next_step()

func _notification(what:int) -> void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT] and visible: stop_gesture()

func note(zh:String,en:String) -> void:
	hint.text = en if english else zh
	_tip_for = 1.65

# Each batch has its own place on the overhead board. Cuts inherit that
# place so a stroke never changes scale, moves the target or repacks its
# neighbours. The original bodies and their destination in the pan stay live.
func _frame_food() -> void:
	var groups:Dictionary = game.prep.batches()
	_projections.clear()
	if groups.is_empty(): return
	var boxes := {}
	var largest := Vector2.ZERO
	for uid in groups:
		var bounds := Rect2()
		for body:RigidBody2D in groups[uid]:
			var shape:PackedVector2Array = body.get_meta("fragment_polygon")
			var pose := Transform2D(body.rotation,body.get_meta("thermal_shape",Vector2.ONE),0.0,body.position)
			var box := Rect2(body.position,Vector2.ZERO)
			for vertex in shape: box = box.expand(pose*vertex)
			bounds = bounds.merge(box) if bounds.has_area() else box
		boxes[uid] = bounds
		largest = largest.max(bounds.size)
	# Use the whole height for a long vegetable. Stacking the shorter ones
	# alongside it avoids shrinking every ingredient to fit identical cells.
	var keys := boxes.keys()
	keys.sort_custom(func(a,b): return boxes[a].get_center().x<boxes[b].get_center().x)
	var longest := maxf(1,maxf(largest.x,largest.y))
	var desired := clampf(320.0/longest,ZOOM,SMALL_ZOOM)
	desired = minf(desired,520.0/longest)
	var columns := []
	for key in keys: columns.append([key])
	_zoom = _fitted_scale(columns,boxes,desired)
	if keys.size()>=3 and _zoom<desired:
		var order := keys.duplicate()
		order.sort_custom(func(a,b): return boxes[a].size.y>boxes[b].size.y)
		var stacked := []
		var count := ceili(order.size()*.5)
		for i in count:
			var column := [order[i]]
			if i>=count*2-order.size(): column.append(order[count*2-1-i])
			stacked.append(column)
		var alternative := _fitted_scale(stacked,boxes,desired)
		if alternative>_zoom:
			columns = stacked
			_zoom = alternative
	var widths := PackedFloat32Array()
	var span := 0.0
	for column in columns:
		var width := _column_size(column,boxes).x*_zoom
		widths.append(width)
		span += width
	var gap := minf(88,(BOARD_AREA.size.x-span)/columns.size())
	var x := CENTER.x-(span+gap*(columns.size()-1))*.5
	for i in columns.size():
		var height := _column_size(columns[i],boxes).y*_zoom
		var space := minf(88,(BOARD_AREA.size.y-height)/columns[i].size())
		var y:float = CENTER.y-(height+space*(columns[i].size()-1))*.5
		for key in columns[i]:
			var box:Rect2 = boxes[key]
			var at := Vector2(x+widths[i]*.5,y+box.size.y*_zoom*.5)
			# Keep the whole batch on one scale when the knife separates it.
			var zoom := _zoom * (CARROT_SCALE if groups[key][0].get_meta("id")=="carrot" else 1.0)
			_projections[key] = Transform2D(0.0,Vector2.ONE*zoom,0.0,at-box.get_center()*zoom)
			y += box.size.y*_zoom+space
		x += widths[i]+gap

func _column_size(column:Array,boxes:Dictionary) -> Vector2:
	var extent := Vector2.ZERO
	for key in column:
		extent.x = maxf(extent.x,boxes[key].size.x)
		extent.y += boxes[key].size.y
	return extent

func _fitted_scale(columns:Array,boxes:Dictionary,desired:float) -> float:
	# Padding allows for the separated pieces, exposed side and contact shadow.
	var width := 0.0
	var fit := desired
	for column in columns:
		var extent := _column_size(column,boxes)
		width += extent.x
		fit = minf(fit,(BOARD_AREA.size.y-56*column.size())/maxf(1,extent.y))
	return minf(fit,(BOARD_AREA.size.x-56*columns.size())/maxf(1,width))

func _projection_for(body:RigidBody2D) -> Transform2D:
	if body != null: return _projections[body.get_meta("batch_uid",str(body.get_instance_id()))]
	if _projections.size()==1: return _projections.values()[0]
	return Transform2D(0.0,Vector2.ONE*_zoom,0.0,CENTER-game.world.cutting_board.rect().get_center()*_zoom)

func project(p:Vector2,body:RigidBody2D=null) -> Vector2:
	return _projection_for(body)*p

func unproject(p:Vector2,body:RigidBody2D=null) -> Vector2:
	return game.world.to_global(_projection_for(body).affine_inverse()*p)

func _process(dt:float) -> void:
	if game.modal.visible and _armed: stop_gesture()
	if game.modal.visible: _hovered = false
	# Moving over bare wood never lifts the parked knife.
	_hover_height = move_toward(_hover_height,1.0 if _hovered and not _armed else 0.0,dt*10)
	mouse_default_cursor_shape = Control.CURSOR_CROSS if _armed else (Control.CURSOR_POINTING_HAND if _hovered else Control.CURSOR_ARROW)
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
		var idle := ("Oil / Pan" if english else "油和锅") if is_instance_valid(game.service) else ("Pan view" if english else "看锅里")
		swap.text = labels.get(heat,idle)
		swap.accessibility_name = swap.text
	var live := {}
	var sliced := false
	var has_egg := false
	var bodies:Array = game.world._foods.get_children()
	for body in bodies:
		if game.prep.available(body) and not _projections.has(body.get_meta("batch_uid",str(body.get_instance_id()))):
			_frame_food()
			break
	for body in bodies:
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
			if not body.get_meta("cut",false):
				Sprites.prepare_cut(Sprites.art_id(body.get_meta("definition",{})))
			var art := Plate.copy_paint(source)
			# The original alpha preserves gaps between leaves and cut faces.
			var shadow := Plate.copy_paint(source)
			# Both views use the exact cut already computed on the real piece.
			if source.has_method("copy_sections_to"):
				source.copy_sections_to(art)
				source.copy_sections_to(shadow)
			shadow.modulate = Color(.21,.105,.02,.21)
			add_child(shadow)
			move_child(shadow,0)
			add_child(art)
			faces[id] = {"art":art,"body":body,"shadow":shadow}
		var face:Node2D = faces[id].art
		var projection := _projection_for(body)
		# Keep the last actual size on each cut even if the board closes
		# before the player adds the batch from the pan view.
		if body.get_meta("prep_zoom",0.0)!=projection.x.x:body.set_meta("prep_zoom",projection.x.x)
		var pose := projection*Transform2D(body.rotation,body.position)
		face.transform = pose*source.transform
		faces[id].shadow.transform = face.transform
		faces[id].shadow.position += Vector2(3,5+body.board_height*projection.x.x)
		var poly: PackedVector2Array = body.get_meta("fragment_polygon")
		faces[id].outline = pose.scaled_local(body.get_meta("thermal_shape",Vector2.ONE))*poly
	for id in faces.keys():
		if not live.has(id):
			faces[id].art.queue_free()
			faces[id].shadow.queue_free()
			faces.erase(id)
	if _hand.get_index()!=get_child_count()-1: move_child(_hand,-1)
	_tip_for -= dt
	# A new gesture may have arrived at the end of a long frame. None
	# of the time before the press belongs to its first visible step.
	if dt>0.0 and dt<=MAX_WRIST_STEP:
		_usual_frame = clampf(dt,1.0/120.0,1.0/30.0)
	var next_step := minf(dt,MAX_WRIST_STEP)
	var first_step := _usual_frame if dt>MAX_WRIST_STEP else next_step
	_bounce = maxf(0,_bounce-(first_step if _bounce==_contact_time else next_step))
	if _bounce==0.0 and not _reach_from.is_finite(): _step_over = Vector2.ZERO

	_lift = move_toward(_lift,1.0 if _armed else 0.0,dt*10.0)
	# Compress the shadow as soon as the button goes down. Only real
	# contact sinks the edge, so a cancelled press never shows a chop.
	_pressure = move_toward(_pressure,1.0 if _stroke and _hits==0 else 0.0,dt*18.0)
	if _armed:
		if not _turning and not _grip_mode:
			var arc := angle_difference(_angle,_travel_angle)
			if not is_zero_approx(arc): _start_turn(arc)
		if _turning: _advance_turn(first_step if _turn_elapsed==0.0 else next_step)
	_repeat_left = maxf(0.0,_repeat_left-dt)
	if _reach_from.is_finite():
		_reach_elapsed += first_step if _reach_elapsed==0.0 else next_step
		if _reach_elapsed>=_reach_time: _finish_reach()
	elif _next_tap.is_finite():
		_advance_tap()
	elif _stroke:
		_hold_cut(dt)
	if _tip_for<=0:
		if _armed:
			hint.text = "Hold to chop · Wheel/R to turn · Tap wood to rest" if english else "按住连切 · 滚轮或 R 转刀 · 点空处放下"
		elif faces.is_empty():
			if is_instance_valid(game.service): hint.text = "Take more from the fridge or cupboard." if english else "可以再去冰箱或柜子拿一些。"
			else: hint.text = "Choose an ingredient to put on the board." if english else "点「取食材」，挑一样放上案板。"
		elif has_egg and is_instance_valid(game.service):
			hint.text = "Add to pan, then tap the rim to crack the egg." if english else "点「备菜下锅」，再点锅沿磕开鸡蛋。"
		elif sliced:
			hint.text = "Ready for the pan. Tap Add to pan." if english else "切好了，可以下锅。"
		else:
			hint.text = "Click food to cut · Hold to chop · Swipe handle up" if english else "点食材切一刀 · 按住连切 · 握柄上划"
	# The grip can be off screen while the edge still covers the caption.
	var over_hint := false
	if _armed:
		var pose := _knife_pose()
		var strip := hint.get_rect().grow(52)
		for point:Vector2 in [HANDLE_END,GRIP,EDGE_HEEL,EDGE_CENTRE,EDGE_TIP]:
			if strip.has_point(pose*point):
				over_hint = true
				break
	hint.modulate.a = move_toward(hint.modulate.a,0.0 if over_hint else 1.0,dt*10.0)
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

# The same cut has two headings. Choose the end closest to the last
# heading instead of flipping the handle when a diagonal crosses 45°.
func _follow_cut(travel:Vector2) -> void:
	var target := cut_angle(travel)
	var arc := absf(angle_difference(_travel_angle,target))
	if arc > PI*.5+.0001: target = wrapf(target+PI,-PI,PI)
	if absf(angle_difference(_travel_angle,target))<.0001: return
	_travel_angle = target
	_start_turn(angle_difference(_angle,target))

# A short Hermite arc about the point in the hand. Repeated notches
# inherit speed, but reversing the wheel never coasts in the old direction.
func _start_turn(arc:float, manual := false) -> void:
	_turn_arc = arc
	_turn_remaining = arc
	_turn_elapsed = 0.0
	if is_zero_approx(arc):
		_angle = _travel_angle
		_turn_speed = 0.0
		return
	var quarters := absf(arc)/(PI*.5)
	# A tip pivoting about the grip sweeps farther than either end of
	# a centred edge. Allow it another frame without delaying the input.
	var beat := QUARTER_TIME if manual else .112
	if _anchor==GRIP: beat = .148
	_turn_duration = minf(.265,beat*pow(quarters,.62))
	_turn_entry = clampf(_turn_speed*_turn_duration/arc,.30,2.0)

func _advance_turn(dt:float) -> void:
	_turn_elapsed += dt
	if _turn_elapsed>=_turn_duration:
		_angle = _travel_angle
		_turn_speed = 0.0
		_turn_remaining = 0.0
		return
	var t := _turn_elapsed/_turn_duration
	var u := 1.0-t
	_turn_remaining = _turn_arc*u*u*(1.0+(2.0-_turn_entry)*t)
	_turn_speed = _turn_arc*u*(6.0*t+_turn_entry*(1.0-3.0*t))/_turn_duration
	_angle = wrapf(_travel_angle-_turn_remaining,-PI,PI)

func _contact_depth() -> float:
	if _bounce<=0.0: return 0.0
	# Put the weight into the first few frames, then let harder foods
	# keep their longer recovery. There is no pause before a second cut.
	var t := 1.0-_bounce/_contact_time
	var attack := lerpf(.31,.21,_cut_resistance)
	if t<attack: return 1.0-pow(1.0-t/attack,2.0)
	return 1.0-smoothstep(attack,1.0,t)

func _knife_pose(parked := false, heading := _angle) -> Transform2D:
	# Reflect across the diagonal heel-to-tip axis, not the bitmap's x axis.
	# The spine now stays above the cutting edge with the handle on the right.
	var sink := _contact_depth()
	var rock := lerpf(.006,.028,_cut_resistance)*sink
	var angle := heading + rock + 2.0*(EDGE_TIP-EDGE_HEEL).angle()
	var at := _blade + Vector2(0,5*sink)
	# Lift only during the approach. Land on the selected point without
	# dragging the blade backwards along the cut on mouse release.
	if _reach_from.is_finite():
		at.y -= 16.0*sin(PI*clampf(_reach_elapsed/_reach_time,0,1))
	if _reach_from.is_finite():
		at = _reach_from.lerp(at+_step_over,smoothstep(0.0,_reach_time,_reach_elapsed))
	if not _armed and not parked:
		# Lift the grip against its own shadow without leaving its hit area.
		at += Vector2(-3,-8)*_hover_height
		angle -= .012*_hover_height
	if _bounce > 0 and _armed:
		# Reach the near end, draw through, then lift back to the mouse.
		# Both endpoints have zero offset, even on an extra-wide vegetable.
		var phase := 1.0-_bounce/_contact_time
		var feed := smoothstep(0.0,.32,phase)*(1.0-smoothstep(.55,1.0,phase))
		var draw := smoothstep(0.0,.24,phase)*(1.0-smoothstep(.76,1.0,phase))
		at += _step_over*(1.0-smoothstep(0.0,.48,phase))
		at += feed*_press_shift + draw*_draw_through*(smoothstep(.24,.76,phase)-.5)
	var pose := Transform2D(angle,Vector2(1,-1)*KNIFE_SCALE,0.0,at)
	pose.origin -= pose.basis_xform(_anchor)
	return pose

# A tap crosses the previous cut. A deliberate turn, held chop or handle
# drag keeps the player's edge.
func _press_axis(body:RigidBody2D, continuous := false) -> Vector2:
	if not _picked_up and not _locked_axis and not continuous and body.get_meta("cut",false):
		var cross:Vector2 = body.get_meta("cut_axis",Vector2.ZERO)
		if not cross.is_zero_approx(): return cross.rotated(body.rotation).normalized()
	return (EDGE_TIP-EDGE_HEEL).rotated(_travel_angle).normalized()

func _paint_knife() -> void:
	if not knife: return
	var pose := _knife_pose()
	var down := maxf(_pressure*.55,_contact_depth())
	var height := lerpf(4+5*_lift+5*_hover_height,1.0,down)
	_hand.draw_set_transform_matrix(pose.translated(Vector2(2,height)))
	_hand.draw_texture(knife,Vector2.ZERO,Color(.25,.10,.02,.17))
	_hand.draw_set_transform_matrix(pose)
	_hand.draw_texture(knife,Vector2.ZERO)
	_hand.draw_set_transform(Vector2.ZERO)

func _press_cut(p: Vector2, continuous := false) -> void:
	# A single fast drag can arrive as just down on the handle and up on the fruit.
	# A tap and a handle drop must both land on visible food.
	if not _armed or not BOARD_AREA.has_point(p): return
	for record in faces.values():
		var body: RigidBody2D = record.body
		if not game.prep.available(body) or not game.world._board_cut_candidate(body): continue
		if not Geometry2D.is_point_in_polygon(p,record.outline): continue
		if not _art_hit(record,p): continue
		if continuous and not _held_batch.is_empty() and str(body.get_meta("batch_uid",""))!=_held_batch: continue
		var axis := _press_axis(body,continuous)
		# The press selects a point, not necessarily the middle of the cut.
		# Find both edges on this body only, then centre the knife on their span.
		var reach := axis * BOARD_AREA.size.length()
		var line: PackedVector2Array = game.world._knife_chord(body,unproject(p-reach,body),unproject(p+reach,body))
		if line.is_empty():
			note("换个位置再切。","Try a wider slice.")
		else:
			_follow_cut(axis)
			var before := _hits
			_split(body,line,axis,true)
			if _hits>before and _stroke and p.distance_to(_aim+_step_over)<PICKUP_SLOP:
				_chop_at = _aim
			if _hits==1 and _stroke and _press_at.distance_to(_aim)<PICKUP_SLOP:
				_repeat_at = _press_at
				_repeat_batch = _held_batch
				_repeat_left = .50
		return

func _drop_edge_cut(pose:Transform2D, rise := Vector2.ZERO) -> void:
	if not _armed or not _picked_up: return
	# A fast draw can pass the entire ingredient between two events.
	# Trace the previous heel to the current tip, not the pickup path.
	var a:Vector2=pose*EDGE_HEEL-rise
	var b:Vector2=pose*EDGE_TIP
	var axis:Vector2=(b-a).normalized()
	for record in faces.values():
		var body:RigidBody2D=record.body
		if not game.prep.available(body) or not game.world._board_cut_candidate(body):continue
		# Only the finite, visible blade may press through this ingredient.
		# Its midpoint need not land inside a small mushroom or narrow slice.
		var chord:PackedVector2Array=game.world._knife_chord(body,unproject(a,body),unproject(b,body))
		if chord.is_empty():continue
		var touches:=false
		for fraction:float in [.2,.4,.6,.8]:
			var at:Vector2=project(game.world.to_local(chord[0].lerp(chord[1],fraction)),body)
			if _art_hit(record,at):touches=true;break
		if not touches:continue
		# A drop uses the exact edge already in the hand. Its heading
		# must not be reclassified by the direction of the handle drag.
		_split(body,chord,axis,true)
		return

func _try_cut(p: Vector2) -> void:
	if not _armed or not _origin.is_finite() or not _stroke: return
	if p.distance_to(_chop_at)>=PICKUP_SLOP: _chop_at = Vector2.INF
	if p.distance_to(_aim)>5.0:
		_dwell = 0.0
		_aim = p
	# Accumulate short straight movements, but never bridge a corner with
	# a diagonal. Ignore a few pixels of hand tremor between samples.
	var step := p-_sample
	if step.length_squared() >= 36.0:
		var approach := _sample-_origin
		if approach.length_squared() >= 18.0*18.0 and approach.normalized().dot(step.normalized()) < .80:
			_origin = _sample
		_sample = p
	var delta := p-_origin
	if delta.length() < 12: return
	if _locked_axis:
		# With the edge turned, feed the knife across the slices rather
		# than changing the cut direction to match the mouse again.
		var axis := (EDGE_TIP-EDGE_HEEL).rotated(_travel_angle).normalized()
		if absf(delta.normalized().dot(axis))<.78:
			var steps := mini(48,floori(delta.length()/CUT_SPACING))
			var advance := delta.normalized()*CUT_SPACING
			for i in steps:
				_press_cut(_origin)
				_origin += advance
			return
	elif delta.length()>=24.0:
		_follow_cut(delta)
	var before := _hits
	var w = game.world
	for record in faces.values():
		var body = record.body
		if not game.prep.available(body) or not w._board_cut_candidate(body): continue
		var a := unproject(_origin,body)
		var b := unproject(p,body)
		var line: PackedVector2Array = w._knife_chord(body,a-delta.normalized()*180,b+delta.normalized()*180)
		if line.is_empty(): continue
		var first := project(w.to_local(line[0]),body)
		var last := project(w.to_local(line[1]),body)
		var span := first.distance_to(last)
		if (_origin-first).dot(delta)>0 and not Geometry2D.is_point_in_polygon(_origin,record.outline): continue
		if delta.length()<maxf(16,span*.32): continue
		# The player's finger tracks the middle of a real edge. A push
		# reaching the middle can finish a slice before the pointer exits.
		# Require contact with paint and coverage all the way to the far
		# edge. Touching the near contour or an empty gap stays harmless.
		var ends_on_food := (p-last).dot(delta)<0
		if ends_on_food:
			if (p-first.lerp(last,.5)).dot(delta)<-.001: continue
			if p.distance_to(last)>EDGE_CENTRE.distance_to(EDGE_TIP)*KNIFE_SCALE: continue
			if not Geometry2D.is_point_in_polygon(p,record.outline) or not _art_hit(record,p): continue
		if _locked_axis:
			_press_cut((first+last)*.5)
		else:
			_follow_cut(delta)
			var prior_hits := _hits
			_split(body,line,delta.normalized())
			if ends_on_food and _hits>prior_hits: _chop_at = p
	# Continue from the far end of this sweep. The next sweep can start
	# without a mouse release. Never replay the distance already travelled.
	if _hits!=before:
		# A draw-cut continues to the mouse, even when down and up
		# arrived in a single frame. Recentring on the last piece
		# reverses the stroke and hides the opening under the blade.
		if not _locked_axis: _blade = p
		_origin = p
		_sample = p

func _split(body: RigidBody2D, line: PackedVector2Array, axis: Vector2, press := false) -> void:
	if is_instance_valid(game.service) and not game.prep.has_piece_room(1):
		note("切块够多了，可以下锅了。","Enough pieces. Add them to the pan.")
		return
	var midpoint := (line[0]+line[1])*.5
	var response := Cutting.profile(body.get_meta("definition",{}),body.get_meta("thermal",{}))
	var parts: Array = game.world.split_food(body,axis.orthogonal(),midpoint,6)
	if parts.is_empty():
		note("这里切不开，换个位置或整份下锅。","Try a wider slice, or add it whole.")
	else:
		_draw_through = Vector2.ZERO
		_press_shift = Vector2.ZERO
		_last_contact = project(game.world.to_local(midpoint),body)
		if press and _anchor!=GRIP:
			# When the cut is wider than the edge, draw the blade along it.
			var span := project(game.world.to_local(line[1]),body).distance_to(project(game.world.to_local(line[0]),body))
			var blade_length := EDGE_HEEL.distance_to(EDGE_TIP) * KNIFE_SCALE
			_draw_through = axis * maxf(span - blade_length, 0.0)
			# Keep the selected point when the edge already spans the food.
			var spare := maxf(0.0,blade_length-span)*.5
			_press_shift = _last_contact-_blade
			_press_shift -= axis*clampf(_press_shift.dot(axis),-spare,spare)
		_contact_time = response.contact + _draw_through.length()/1250.0
		_cut_resistance = response.resistance
		_bounce = _contact_time
		_lift = 1.0
		_carry_from = Vector2.INF
		# The cut uses the requested bearing immediately. Keep the live
		# wrist arc and cursor pivot instead of snapping them to the chord.
		_tip_for = 0.0
		_hits += 1
		_held_batch = str(body.get_meta("batch_uid",""))

func _begin_cut(p:Vector2, follow := false) -> void:
	if not _armed or follow:
		_reach_from = _knife_pose()*EDGE_CENTRE
		_reach_elapsed = 0.0
		_reach_time = REACH_TIME if not _armed else clampf(_reach_from.distance_to(p)/6400.0,.05,.095)
	_step_over = Vector2.ZERO
	if not _armed:
		_armed = true
		_hovered = false
		_hover_height = 0.0
		_tip_for = 0.0
		_travel_angle = cut_angle(Vector2.LEFT)
		game.world.audio.play_effect("knife_lift",.55)
	_next_tap = Vector2.INF
	_bounce = 0.0
	_picked_up = false
	_grip_mode = false
	_carry_from = Vector2.INF
	_anchor = EDGE_CENTRE
	_stroke = true
	_origin = p
	_sample = p
	_aim = p
	_blade = p

func _near_seam(p:Vector2) -> bool:
	return _repeat_left>0.0 and p.distance_to(_repeat_at)<PICKUP_SLOP

func _advance_tap() -> void:
	# A new target can be approached once the first edge is down. The
	# original ingredient needs its own separation time before another cut.
	var p := _next_tap
	var seam := _near_seam(p)
	if _bounce>0.0 and (_contact_time-_bounce<.04 or (seam and _bounce>.08)): return
	_next_tap = Vector2.INF
	var target := p
	if seam:
		# Preview the neighbouring slice as the edge lifts. The actual
		# strike still checks the material's cooldown and painted outline.
		target = _next_piece(p,_repeat_batch,true)
		if not target.is_finite(): return
	elif not _food_hit(p):
		return
	var remaining := _bounce
	_press_at = p
	_begin_cut(p,true)
	_reach_time = maxf(_reach_time,remaining+.017)
	_step_over = target-p
	if seam: _held_batch = _repeat_batch
	_tap_released = not _next_held

func _finish_reach() -> void:
	_reach_from = Vector2.INF
	if not _step_over.is_zero_approx():
		_press_cut(_blade+_step_over,true)
	else:
		_try_cut(_blade)
		if _hits==0 and (_tap_released or _blade.distance_to(_press_at)<12.0):
			_press_cut(_blade)
	if _tap_released: _end_stroke()

func _hold_cut(dt:float) -> void:
	# Only a held press over an ingredient advances the edge. No chopping
	# while lifting the handle, crossing bare wood, or resting off the food.
	if _grip_mode or not BOARD_AREA.has_point(_aim): return
	_dwell += dt
	if _dwell<HOLD_TIME or _bounce>0 or _turning: return
	_dwell = 0.0
	if _hits==0:
		_press_cut(_aim,true)
		return
	if _aim.distance_to(_last_contact)>156.0: return
	# A stationary press can keep chopping as the halves move apart.
	# After a draw, parking on wood must not pull the knife back to a piece.
	if not _chop_at.is_finite():
		if not _food_hit(_aim,_held_batch): return
		_chop_at = _aim
	var next := _next_piece(_aim,_held_batch)
	if next.is_finite(): _press_cut(next,true)

func _next_piece(aim:Vector2,batch:String,preview := false) -> Vector2:
	# Move across the same ingredient, following its actual separating
	# halves. Wide pieces come first. Stop when only small dice remain.
	var next := Vector2.INF
	var widest := 0.0
	var normal := (EDGE_TIP-EDGE_HEEL).rotated(_travel_angle).normalized().orthogonal()
	for record in faces.values():
		var body:RigidBody2D = record.body
		if not game.prep.available(body) or str(body.get_meta("batch_uid",""))!=batch: continue
		if not preview and not game.world._board_cut_candidate(body): continue
		if float(body.get_meta("source_fraction",1.0))<.17: continue
		var center := project(body.position,body)
		if center.distance_to(aim)>155.0 or not _art_hit(record,center): continue
		var lo := INF
		var hi := -INF
		for vertex:Vector2 in record.outline:
			var projection := vertex.dot(normal)
			lo = minf(lo,projection)
			hi = maxf(hi,projection)
		if hi-lo>maxf(50.0,widest):
			next = center
			widest = hi-lo
	return next

func _rotate_edge(clockwise := true) -> void:
	# A deliberate turn has a direction, unlike a symmetric swipe cut.
	# Chain quick notches from the last goal, without moving the pivot.
	var start := _angle if _grip_mode and not _turning else _travel_angle
	if not _locked_axis: _free_angle = start
	var turn := PI*.5 if clockwise else -PI*.5
	if not _turning: _turn_remaining = angle_difference(_angle,start)
	# A wheel burst can span several revolutions. Never queue whole spins.
	_travel_angle = wrapf(start+turn,-PI,PI)
	_start_turn(fmod(_turn_remaining+turn,TAU),true)
	# Undoing a turn restores the previous free sweep as well as its pose.
	_locked_axis = absf(angle_difference(_free_angle,_travel_angle)) > .001
	# Turning while lifting must not discard the remaining contact offset.
	# The two motions can finish together, around the same held point.
	_dwell = 0.0
	if _stroke:
		_origin = _aim
		_sample = _aim
	_hand.queue_redraw()

func _rest_knife() -> void:
	game.world.audio.play_effect("knife_rest",.6)
	stop_gesture()

func _input(event:InputEvent) -> void:
	if not visible or not _armed or game.modal.visible: return
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.alt_pressed or event.ctrl_pressed or event.meta_pressed: return
	if event.keycode==KEY_R or event.physical_keycode==KEY_R: _rotate_edge(not event.shift_pressed)
	elif event.keycode==KEY_SPACE or event.physical_keycode==KEY_SPACE: _rest_knife()
	else: return
	get_viewport().set_input_as_handled()

func handle_point() -> Vector2:
	return _knife_pose()*GRIP

func _handle_hit(p:Vector2) -> bool:
	var polygon := PackedVector2Array(HANDLE)
	if Geometry2D.is_point_in_polygon(_knife_pose().affine_inverse()*p,polygon): return true
	return _hover_height>0.0 and Geometry2D.is_point_in_polygon(_knife_pose(true).affine_inverse()*p,polygon)

func _food_hit(p:Vector2,batch := "") -> bool:
	for record in faces.values():
		var body:RigidBody2D=record.body
		if not game.prep.available(body) or not Geometry2D.is_point_in_polygon(p,record.outline):continue
		if not batch.is_empty() and body.get_meta("batch_uid","")!=batch:continue
		if _art_hit(record,p):return true
	return false

func _art_hit(record:Dictionary,p:Vector2) -> bool:
	var definition:Dictionary=record.body.get_meta("definition",{})
	var at:Vector2=record.art.transform.affine_inverse()*p
	if record.body.get_meta("cut",false):at=(at-record.art.art_offset)/Sprites.displayed_scale(definition)
	return Sprites.alpha_at(Sprites.art_id(definition),at)>.35

func _pick_knife(p:Vector2) -> void:
	_pickup_at = p
	_repeat_left = 0.0
	# A second press on the wood is a re-grip, even partway through
	# the handoff. Change the pivot without moving the painted knife.
	# Sink and feed are already applied in _knife_pose, exactly once.
	var pose := _knife_pose()
	var grip := _blade+pose.basis_xform(GRIP-_anchor) if _armed else pose*GRIP
	if not _armed:
		_turn_remaining = 0.0
		_travel_angle = cut_angle(Vector2.LEFT)
		game.world.audio.play_effect("knife_lift",.55)
	_armed = true
	_hovered = false
	_hover_height = 0.0
	_tip_for = 0.0
	_picked_up = true
	_grip_mode = true
	_anchor = GRIP
	_blade = grip
	_grip_offset = grip-p
	_rise_start = grip
	_carry_from = p
	_carry_progress = 0.0
	_origin = Vector2.INF
	_stroke = false
	_hand.queue_redraw()

func _end_stroke() -> void:
	_reach_from = Vector2.INF
	_tap_released = false
	_rise_start = Vector2.INF
	_pickup_at = Vector2.INF
	_press_at = Vector2.INF
	_aim = Vector2.INF
	_dwell = 0
	_hits = 0
	_held_batch = ""
	_chop_at = Vector2.INF
	_last_contact = Vector2.INF
	_stroke = false
	_origin = Vector2.INF
	_picked_up = false
	_grip_mode = false

# Turning the parked knife into the hand can put its blade above nearby
# food. That rotation must never count as the player lowering the edge.
func _still_lifting(p:Vector2) -> bool:
	if not _pickup_at.is_finite(): return false
	if p.distance_squared_to(_pickup_at)<PICKUP_SLOP*PICKUP_SLOP: return true
	_pickup_at = Vector2.INF
	return false

func _grip_motion(p:Vector2) -> void:
	_anchor = GRIP
	_blade = p+_grip_offset
	if _hits>0: return
	var travel := _blade-_rise_start
	# Carrying the handle sideways to line it up, or turning it in place,
	# cannot slice a neighbour. Only a deliberate draw towards the tip can.
	var pose := _knife_pose()
	var edge := pose.basis_xform(EDGE_TIP-EDGE_HEEL).normalized()
	# The parked edge tilts slightly. Accept both screen-up and blade-up.
	var aligned := absf(travel.x)<=18.0 or absf(travel.cross(edge))<=18.0
	if _turning or edge.y>-.98 or travel.y>3.0 or not aligned:
		_rise_start = _blade
	elif travel.y<=-32.0:
		_drop_edge_cut(pose,travel)

func _gui_input(event: InputEvent) -> void:
	if game.modal.visible: return
	if event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and _armed:
			if event.pressed: _rotate_edge(event.button_index==MOUSE_BUTTON_WHEEL_DOWN)
			accept_event()
			return
		if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
			if _armed: _rest_knife()
			elif is_instance_valid(game.service): game.service.shop()
			else: leave()
			accept_event()
			return
		if event.button_index!=MOUSE_BUTTON_LEFT: return
		if event.canceled:
			stop_gesture()
		elif event.pressed:
			if game.prep.cancel(): accept_event(); return
			var p:Vector2 = event.position
			if _armed and _carry_from.is_finite() and _handle_hit(p):
				_pick_knife(p)
				accept_event()
				return
			if is_instance_valid(game.service):
				for record in faces.values():
					if not game.prep.available(record.body) or not game.world._is_whole_egg(record.body) or not _art_hit(record,p): continue
					if _armed: _rest_knife()
					else: game.prep._send([record.body])
					accept_event()
					return
			if _tap_released and not _food_hit(p) and not _near_seam(p):
				_rest_knife()
				accept_event()
				return
			if _armed and BOARD_AREA.has_point(p) and (_tap_released or _near_seam(p) or (_bounce>0 and _food_hit(p))):
				_next_tap = p
				_next_held = true
				accept_event()
				return
			_press_at = p
			if not _armed and _handle_hit(p):
				_pick_knife(p)
			elif BOARD_AREA.has_point(p) and (_armed or _food_hit(p)):
				_begin_cut(p)
			elif _armed:
				_rest_knife()
		elif _armed:
			if _next_tap.is_finite():
				# A quick correction can arrive as just down and up while the
				# first chop lands. Follow the release once, just like a drag.
				if _next_held: _next_tap = event.position
				_next_held = false
				accept_event()
				return
			if _reach_from.is_finite():
				# Commit at contact even if the mouse moves away after a quick click.
				_blade = event.position
				_tap_released = true
				accept_event()
				return
			if _grip_mode:
				if not _still_lifting(event.position):
					_grip_motion(event.position)
					# Down, turn and release can share a single input frame.
					# Test only the final edge, never its arc across the board.
					# On bare wood the wrist can finish easing after release.
					if not _turning: _travel_angle = _angle
					var landing := _knife_pose(false,_travel_angle)
					if _hits==0: _drop_edge_cut(landing)
					var edge := landing*EDGE_CENTRE
					if _hits==0 and BOARD_AREA.has_point(edge):
						_press_cut(edge)
					# A tip-first drop is still held by the grip. A one-pixel
					# correction after release must not move it a whole blade.
					if _anchor == GRIP:
						_carry_from = event.position
						_carry_progress = 0.0
			elif _origin.is_finite():
				_try_cut(event.position)
				if _hits==0:
					# The old dead zone dropped a press as soon as the
					# pointer slipped nine pixels, even on a solid centre.
					if _food_hit(event.position):
						_press_cut(event.position,event.position.distance_to(_press_at)>=24.0)
					elif event.position.distance_to(_press_at)<PICKUP_SLOP:
						_rest_knife()
			_end_stroke()
		accept_event()
	elif event is InputEventMouseMotion:
		if not _armed:
			_hovered = _handle_hit(event.position)
			return
		if _next_tap.is_finite():
			if _next_held:
				if event.button_mask & MOUSE_BUTTON_MASK_LEFT: _next_tap = event.position
				else: _next_tap = Vector2.INF
			accept_event()
			return
		if _tap_released:
			accept_event()
			return
		if (_grip_mode or _stroke) and not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_end_stroke()
		if _grip_mode:
			if _still_lifting(event.position):
				accept_event()
				return
			_grip_motion(event.position)
		elif _stroke:
			if _reach_from.is_finite() and event.position.distance_to(_press_at)>=PICKUP_SLOP:
				_step_over = Vector2.ZERO
			_blade = event.position
			if not _reach_from.is_finite(): _try_cut(_blade)
		else:
			# Do not jump by the length of the knife on the first pixel after
			# pickup. Transfer the grip to the cutting edge over the clear wood.
			if _carry_from.is_finite():
				# Keep the transfer almost linear: a longer blade must not
				# race back against the mouse halfway across the clear wood.
				var distance := maxf(0.0,_carry_from.distance_to(event.position)-3.0)
				var progress := minf(distance/280.0,1.0)
				if distance>264.0:
					var remaining := maxf(0,296.0-distance)
					progress = 1.0-remaining*remaining/(64.0*280.0)
				_carry_progress = maxf(progress,_carry_progress)
				_anchor = GRIP.lerp(EDGE_CENTRE,_carry_progress)
				_blade = event.position+_grip_offset*(1.0-_carry_progress)
				if _carry_progress>=1.0: _carry_from = Vector2.INF
			else:
				_anchor = EDGE_CENTRE
				_blade = event.position
		accept_event()
