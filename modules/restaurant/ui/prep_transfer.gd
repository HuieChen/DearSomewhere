extends Node
## A portion is the original whole ingredient or its surviving board cuts.
## No pantry debit and no direct session admission occur on transfer.
const Session = preload("res://modules/restaurant/domain/kitchen_session.gd")
var game: Node
var english: bool
var pending: Array = []
var _gap := 0.0
var _last_drop: RigidBody2D
var _menu: VBoxContainer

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
	if game.pan_closeup.visible:
		game.pan_closeup.leave(true)
		game._look_at_board()
	elif ready_pan():
		game.board_closeup.leave()
		game._look_in_pan()

func cancel() -> bool:
	var had_input := not pending.is_empty() or is_instance_valid(_menu)
	pending.clear()
	if is_instance_valid(_menu):
		_menu.hide()
		_menu.queue_free()
		_menu = null
	return had_input

func choose(parent:Control) -> void:
	if not pending.is_empty(): return
	if cancel(): return
	parent.stop_gesture()
	var groups := batches()
	if groups.is_empty():
		if game.pan_closeup.visible: switch_view()
		game.board_closeup.note("案板上还没菜，点「取食材」挑一样。","Choose Ingredients to start.")
		return
	if not ready_pan(): return
	if groups.size()==1:
		_send(groups.values()[0])
		return
	_menu = VBoxContainer.new()
	_menu.name = "PreparedPortions"
	_menu.position = Vector2(36,315)
	_menu.add_theme_constant_override("separation",9)
	parent.add_child(_menu)
	for batch in groups.values():
		var def:Dictionary = batch[0].get_meta("definition")
		var label:String = game._word(def.name)
		if batch.size()>1: label += " × %d"%batch.size()
		var choice:Button = game._dock_button(_menu,label,_send.bind(batch),205,24)
		choice.name = "Send_"+str(def.id)

func _send(batch:Array) -> void:
	if not pending.is_empty() or not ready_pan(): return
	var known := {}
	for dish in game.session.dish:
		if not dish.has("liquid_state"): known[dish.get("batch_uid","")] = true
	var volume:float = game.world.pan_free_ml()
	for item in batch:
		if not available(item): cancel(); return
		if game.world._is_whole_egg(item):
			_message("回台面，拿鸡蛋在锅沿磕开。","Crack egg first.")
			return
		known[item.get_meta("batch_uid")] = true
		volume -= item.mass*1000.0/maxf(.2,float(item.get_meta("definition").get("density_g_ml",1.0)))
	if known.size()>Session.CAPACITY or batch.size()+game.session.dish.size()>Session.PHYSICAL_PIECE_CAPACITY or volume<0:
		_message("锅里装不下了，先盛出一些。","Pan is full.")
		return
	cancel()
	if game.board_closeup.visible: switch_view()
	if not game.pan_closeup.visible: return
	_last_drop = null
	pending = batch.duplicate()
	_gap = 0.0
	game.world.audio.play_stock_lift(pending.front())
	_process(0)

func _process(dt:float) -> void:
	if pending.is_empty(): return
	if not game.pan_closeup.visible or game.modal.visible or game.session.phase=="closed" or not ready_pan():
		cancel()
		return
	_gap -= dt
	if _gap>0: return
	if is_instance_valid(_last_drop) and not _last_drop.get_meta("enrolled",false):
		if _gap<-.7:
			cancel()
			_message("等锅里的菜落稳。","Let it settle.")
		return
	var w = game.world
	var piece:RigidBody2D = pending.pop_front()
	if not available(piece): return
	# Find a clear path above the settled food. A raised pile must not be
	# spawned through, and the outside of the rim is never a landing slot.
	var x := 810.0
	var best := -INF
	for slot:float in [810.,765.,855.,785.,835.]:
		var free := 1e6
		for other in w._foods.get_children():
			if other.is_queued_for_deletion() or not other.get_meta("enrolled",false) or other.has_meta("liquid_state"): continue
			var pos:Vector2 = w.pan.local_point(other.position)
			free = minf(free,Vector2(slot,506).distance_to(pos)-float(other.get_meta("cut_radius",24.0)))
		if free>best:
			best = free
			x = slot
	if best<minf(float(piece.get_meta("cut_radius",31.0)),48.0):
		cancel()
		_message("锅里太挤了。","No room yet.")
		return
	piece.stop_board_settle()
	piece.set_meta("on_board",false)
	piece.set_meta("container_location","air")
	piece.position = w.pan.point(Vector2(x,506))
	piece.collision_layer = 16
	piece.collision_mask = 17
	piece.freeze = false
	piece.sleeping = false
	piece.linear_velocity = Vector2(0,30)
	piece.angular_velocity = 0.0
	piece.z_index = 0
	w._soften_pan_release(piece)
	_last_drop = piece
	_gap = .28
