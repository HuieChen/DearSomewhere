extends Node
## A portion is the original whole ingredient or its surviving board cuts.
## No pantry debit and no direct session admission occur on transfer.
const Session = preload("res://modules/restaurant/domain/kitchen_session.gd")
var game: Node
var english: bool
var pending: Array = []
var _gap := 0.0
# One tilt of the board. The stagger belongs to the pour, not to each cut.
const POUR_SPAN := .28
const MAX_STAGGER := .055
var _interval := 0.0
var _falling: Array[RigidBody2D] = []
var _settling := 0.0
var rim_egg: Control

func install(parent:Control) -> void:
	var add:Button = game._dock_button(parent,"Add to pan" if english else "备菜下锅",choose.bind(parent),194)
	add.name = "AddPrep"
	add.position = Vector2(43,178)
	var on_pan:bool = parent==game.pan_closeup
	var swap:Button = game._dock_button(parent,("Chop" if english else "去切菜") if on_pan else ("Pan view" if english else "看锅里"),switch_view,194)
	swap.name = "SwapView"
	swap.position = Vector2(43,245)
	parent.visibility_changed.connect(func():
		if not parent.visible: cancel())

func available(body) -> bool:
	return is_instance_valid(body) and not body.is_queued_for_deletion() and body.get_meta("on_board",false) and not body.get_meta("plated",false) and not body.get_meta("enrolled",false) and not body.get_meta("is_container",false) and not body.get_meta("dispensed",false) and body!=game.world._held

func batches() -> Dictionary:
	var groups := {}
	for body in game.world._foods.get_children():
		if not available(body): continue
		var key:String = body.get_meta("batch_uid",str(body.get_instance_id()))
		if not groups.has(key): groups[key] = []
		groups[key].append(body)
	return groups

func place_held() -> void:
	var w = game.world
	var rect:Rect2 = w.cutting_board.rect()
	var spot := rect.get_center()
	var widest := -1.0
	for offset in [0,-100,100,-53,53]:
		var point:Vector2 = rect.get_center()+Vector2(offset,0)
		var clearance := INF
		for body in w._foods.get_children():
			if available(body): clearance = minf(clearance,point.distance_to(body.position))
		if clearance>widest:
			widest = clearance
			spot = point
	w._held.position = spot
	w._held.linear_velocity = Vector2.ZERO
	w._held.angular_velocity = 0
	w.drop_held(false,false)

func _message(zh:String,en:String) -> void:
	if game.board_closeup.visible: game.board_closeup.note(zh,en)
	else: game.pan_closeup.note(zh,en)

func ready_pan() -> bool:
	var w = game.world
	if not w.lid.parked:
		_message("先把锅盖放回架子。","Lift the lid first.")
	elif not w.pan.on_stove() or w.pan.active or w.pan.falling:
		_message("先把锅放回炉架。","Pan off stove.")
	elif w.plated or w.truck_burner.charred or w.material_play.power_out:
		_message("请先回台面查看。","Check counter.")
	else: return true
	return false

func switch_view() -> void:
	if is_instance_valid(game.service):
		if game.pan_closeup.visible: game.service.board()
		else: game.service.pan()
		return
	if game.pan_closeup.visible:
		game.pan_closeup.leave(true)
		game._look_at_board()
	elif ready_pan():
		game.board_closeup.leave()
		game._look_in_pan()

func cancel() -> bool:
	var had_input := not pending.is_empty() or is_instance_valid(rim_egg)
	if is_instance_valid(rim_egg):
		if rim_egg.opening and game.pan_closeup.visible and game.session.phase!="closed":
			return true
		rim_egg.hide()
		rim_egg.queue_free()
		rim_egg = null
	for body in _falling:
		if is_instance_valid(body) and body.has_meta("from_board"): body.remove_meta("from_board")
	_falling.clear()
	pending.clear()
	return had_input

func choose(parent:Control) -> void:
	if not pending.is_empty() or _settling>0 or is_instance_valid(rim_egg): return
	if cancel(): return
	parent.stop_gesture()
	var groups := batches()
	if groups.is_empty():
		if game.pan_closeup.visible: switch_view()
		if is_instance_valid(game.service): game.service.shop()
		else: game.board_closeup.note("案板上还没菜，点「取食材」挑一样。","Choose Ingredients to start.")
		return
	# One press tips the whole board. Keep each cut's physics identity, and
	# leave shells for last so a rim strike cannot block the other portions.
	var pieces := []
	var eggs := []
	for batch in groups.values():
		for body in batch:
			if game.world._is_whole_egg(body): eggs.append(body)
			else: pieces.append(body)
	pieces.append_array(eggs)
	_send(pieces)

static func _volume(kg:float, definition:Dictionary) -> float:
	return kg*1000.0/maxf(.2,float(definition.get("density_g_ml",1.0)))

func has_piece_room(extra:int) -> bool:
	var count := extra
	for batch in batches().values():
		count += batch.size()
	return game.session.has_portion_room(false,count)

# The player can ladle out water, but cannot undo oil. Reserve space for
# everything already committed, including cuts still falling off the board.
func space_after_draining() -> float:
	var w = game.world
	var space:float = w.PAN_CAPACITY_ML - (w.pan_contents_ml()-w.pan.water_ml)
	for batch in batches().values():
		for item in batch:
			space -= _volume(item.mass,item.get_meta("definition"))
	for item in _falling:
		if is_instance_valid(item) and not item.is_queued_for_deletion() and not item.get_meta("enrolled",false) and not item.get_meta("pending",false):
			space -= _volume(item.mass,item.get_meta("definition"))
	return space

func fits_after_draining(ids:Array) -> bool:
	var space := space_after_draining()
	for id in ids:
		var definition:Dictionary = game._definition(id)
		space -= _volume(clampf(float(definition.get("mass",.15)),.01,3.0),definition)
	return space>=-.001

func _send(batch:Array) -> void:
	if not pending.is_empty() or _settling>0 or not ready_pan(): return
	var known := {}
	for dish in game.session.dish:
		if not dish.has("liquid_state"): known[dish.get("batch_uid","")] = true
	var volume:float = game.world.pan_free_ml()
	for item in batch:
		if not available(item): cancel(); return
		if game.world._is_whole_egg(item) and not is_instance_valid(game.service):
			_message("回台面，拿鸡蛋在锅沿磕开。","Crack egg first.")
			return
		known[item.get_meta("batch_uid")] = true
		volume -= _volume(item.mass,item.get_meta("definition"))
	if known.size()>Session.CAPACITY or not game.session.has_portion_room(false,batch.size()) or volume<-.001:
		if is_instance_valid(game.service) and volume<-.001 and volume+game.world.pan.water_ml>=-.001:
			_message("锅太满了，先去锅里倒掉一点水。","Drain some water first.")
		else:
			_message("锅里装不下了，先盛出一些。","Pan is full.")
		return
	cancel()
	if game.board_closeup.visible: switch_view()
	if not game.pan_closeup.visible: return
	pending = batch.duplicate()
	var solids := 0
	for item in batch:
		if not game.world._is_whole_egg(item): solids += 1
	_interval = minf(MAX_STAGGER, POUR_SPAN / maxi(1,solids-1))
	_gap = 0.0
	game.world.audio.play_stock_lift(pending.front())
	_process(0)

# Compare in the vessel's coordinates. A tall stalk is not a disk, and
# the rendered skillet scales the two axes by different amounts.
func _pan_bounds(body:RigidBody2D) -> Rect2:
	var outline:PackedVector2Array = body.get_meta("fragment_polygon",PackedVector2Array())
	var pose:Transform2D = game.world.pan.transform_pan().affine_inverse()*body.transform
	if outline.is_empty():
		var extent := Vector2.ONE*float(body.get_meta("cut_radius",24.0))
		return Rect2(pose.origin-extent,extent*2.0)
	var deform:Vector2 = body.get_meta("thermal_shape",Vector2.ONE)
	var box := Rect2(pose*(outline[0]*deform),Vector2.ZERO)
	for vertex in outline:
		box = box.expand(pose*(vertex*deform))
	return box

func _landing(piece:RigidBody2D) -> Vector2:
	var w = game.world
	var bounds := _pan_bounds(piece)
	bounds.position -= w.pan.local_point(piece.position)
	var occupied: Array[Rect2] = []
	for other in w._foods.get_children():
		if other.is_queued_for_deletion() or other.has_meta("liquid_state"): continue
		if not other.get_meta("enrolled",false) and not _falling.has(other): continue
		occupied.append(_pan_bounds(other))
	# A long piece may block the centre at release height even when the
	# pan is almost empty. Try a lane beside it, then lift just enough for
	# the full incoming outline to clear it. Retain the guard at both rims.
	var lanes := [810.0,765.0,855.0,785.0,835.0]
	# Rows overlap in time, never in collision space. Reserve the leading
	# pieces even before they reach the sensor, then feed the next row.
	for lift: float in [0.0,8.0,16.0,24.0,32.0,42.0,54.0,66.0,80.0,96.0]:
		var best := -INF
		var landing := Vector2.INF
		for x:float in lanes:
			var aim := Vector2(x,506.0-lift)
			var incoming := Rect2(aim+bounds.position,bounds.size)
			if incoming.position.x<702 or incoming.end.x>918: continue
			var clearance := INF
			for box in occupied:
				var gap := (box.get_center()-incoming.get_center()).abs()-(box.size+incoming.size)*.5
				if gap.x<4 and gap.y<4:
					clearance = -INF
					break
				clearance = minf(clearance,gap.max(Vector2.ZERO).length_squared())
			if clearance>best:
				best = clearance
				landing = aim
		if landing.is_finite(): return landing
		if lift==0.0: lanes.append_array([704.0-bounds.position.x,916.0-bounds.end.x])
	return Vector2.INF

func knock_egg() -> bool:
	if pending.is_empty() or not ready_pan() or not available(pending.front()): return false
	var piece:RigidBody2D = pending.front()
	var w = game.world
	if not w._is_whole_egg(piece): return false
	w._pickup(piece)
	if w._held!=piece: return false
	pending.pop_front()
	w.audio.play_effect("egg_crack")
	w._crack_egg(w.pan.point(Vector2(810,543)))
	_settling = .82
	return true

func _process(dt:float) -> void:
	_settling = maxf(0,_settling-dt)
	if pending.is_empty() and _falling.is_empty(): return
	if not game.pan_closeup.visible or game.modal.visible or game.session.phase=="closed" or not ready_pan():
		cancel()
		return
	var w = game.world
	for i in range(_falling.size()-1,-1,-1):
		var body := _falling[i]
		if not is_instance_valid(body) or body.is_queued_for_deletion() or body.get_meta("enrolled",false):
			_falling.remove_at(i)
		elif w.pan.contains_food(body):
			w._on_pan_entered(body)
			_falling.remove_at(i)
		elif not body.has_meta("from_board") or w._time-float(body.get_meta("from_board"))>1.0:
			_falling.remove_at(i)
		else:
			_settling = maxf(_settling,.05)
	if is_instance_valid(rim_egg) or pending.is_empty(): return
	# Keep fractional frame time, including frames longer than a stagger.
	_gap -= dt
	while not pending.is_empty() and _gap<=0.0:
		if not available(pending.front()):
			pending.pop_front()
			continue
		var piece:RigidBody2D = pending.front()
		if is_instance_valid(game.service) and w._is_whole_egg(piece):
			# Keep the actual shell on the board until the player strikes it.
			if not _falling.is_empty(): return
			rim_egg = preload("res://modules/restaurant/ui/egg_rim.gd").new()
			rim_egg.egg = piece
			game.pan_closeup.add_child(rim_egg)
			return
		var landing := _landing(piece)
		if not landing.is_finite():
			if _gap>-.7: return
			cancel()
			_message("锅里太挤了。","No room yet.")
			return
		pending.pop_front()
		_release(piece,landing)
		_gap += _interval

func _release(piece:RigidBody2D,landing:Vector2) -> void:
	var w = game.world
	# Keep the depth of the cut relative to its neighbours as the board
	# tips. No change to the side-view collision or the actual cut angle.
	var board_at:Vector2 = piece.position-w.cutting_board.rect().get_center()
	var depth := clampf(board_at.y*3.45+board_at.x*.95,-142,142)
	piece.set_meta("board_depth",depth)
	piece.stop_board_settle()
	piece.set_meta("on_board",false)
	piece.set_meta("container_location","air")
	piece.set_meta("from_board",w._time)
	piece.position = w.pan.point(landing)
	piece.collision_layer = 16
	piece.collision_mask = 17
	piece.freeze = false
	piece.sleeping = false
	piece.linear_velocity = Vector2(0,70)
	piece.angular_velocity = 0.0
	piece.z_index = 0
	w._soften_pan_release(piece)
	_falling.append(piece)
	_settling = .38
