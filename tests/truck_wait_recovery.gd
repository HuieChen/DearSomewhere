extends "res://tests/truck_counter_service_input.gd"
## Set SHOP_QA_DAYS=1. The first customer and all completed orders follow
## the street test. Only the time left on the abandoned order is shortened.
func next_meal(view: Control, number: int) -> bool:
	if number == 2:
		if not await wait_for_replacement(view): return false
	return await super.next_meal(view, number)

func wait_for_replacement(view: Control) -> bool:
	var game = view.kitchen
	var session = game.session
	var flow = game.service
	if not await finish_line(view,"order"): return false
	if not await wait_stage(flow,"ready"): return false
	await click(flow.start,view)
	if not await wait_stage(flow,"basket"): return false
	await click(flow.basket.slots.get_node("tomato"),view)
	await click(flow.basket.next,view)
	if not await wait_stage(flow,"board"): return false
	var expected_wait := float(session.current_customer.patience)
	var label: Label = game.clock_label
	verify(label.is_visible_in_tree() and "2/3" in label.text and ":" not in label.text,"position instead of time of day")
	verify(session.customer_wait > 0 and session.customer_wait <= expected_wait,"customer owns wait")
	if not await repeat_cut(view): return false
	# Esc cancels the held tool before opening the pause menu.
	if not verify(game.board_closeup._armed,"knife still held after the second cut"): return false
	key(KEY_ESCAPE)
	await process_frame
	if not verify(not game.board_closeup._armed and not game.modal.visible and game.board_closeup.visible,"first escape puts the knife down and stays at the board"): return false
	key(KEY_ESCAPE)
	await create_timer(.18).timeout
	if not verify(game._modal_kind == "pause","pause a timed order"): return false
	var frozen: float = session.customer_wait
	await create_timer(.65).timeout
	verify(is_equal_approx(session.customer_wait,frozen),"pause does not spend this order's time")
	key(KEY_ESCAPE)
	await create_timer(.32).timeout
	verify(game.board_closeup.visible and session.customer_wait < frozen,"resume and count down")
	var missed: int = session.missed
	session.customer_wait = 1.7
	await create_timer(.16).timeout
	verify(label.text == ("Guest 2/3 · 2s left" if lang=="en" else "客人 2/3 · 还可等 2 秒"),"rounded remaining seconds")
	await snap("second-wait")
	if not await wait_stage(flow,"feedback",7.0): return false
	verify(session.missed == missed+1 and session.served == 1,"departure is not service")
	verify(not game.board_closeup.visible and not label.is_visible_in_tree(),"no stale board or countdown in feedback")
	await snap("second-left")
	if not await finish_line(view,"feedback"): return false
	if not await wait_stage(flow,"order"): return false
	verify(session.served == 1 and session.missed == missed+1,"same place in queue")
	verify(game.prep.batches().is_empty() and session.dish.is_empty(),"no abandoned ingredients on next order")
	verify(is_equal_approx(session.customer_wait,float(session.current_customer.patience)),"full new wait budget")
	return true

func repeat_cut(view: Control) -> bool:
	var board = view.kitchen.board_closeup
	if not verify(board.faces.size() == 1,"one tomato on the board"): return false
	var food: RigidBody2D = board.faces.values()[0].body
	var centre: Vector2 = board.project(food.position,food)
	var mass := food.mass
	var to_window: Transform2D = view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform()
	var press := InputEventMouseButton.new()
	press.position = to_window*board.handle_point()
	press.global_position = press.position
	press.button_index = MOUSE_BUTTON_LEFT
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.pressed = true
	root.push_input(press,true)
	await process_frame
	if not verify(board._armed and board.faces.size()==1,"take the handle without slicing the tomato"): return false
	# The hand now holds the grip. Place the blade midpoint over the tomato.
	var bearing: Vector2 = board._knife_pose().basis_xform(board.EDGE_TIP - board.EDGE_HEEL).normalized()
	var target: Vector2 = centre - board._knife_pose().basis_xform(board.EDGE_CENTRE - board.GRIP)
	var move := InputEventMouseMotion.new()
	move.position = to_window*target
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	move.global_position = move.position
	root.push_input(move,true)
	await create_timer(.42).timeout
	var pose: Transform2D = board._knife_pose()
	var edge: Vector2 = pose*board.EDGE_CENTRE
	verify(bearing.dot(pose.basis_xform(board.EDGE_TIP - board.EDGE_HEEL).normalized())>.999 and board.handle_point().distance_to(target)<4,"drag preserves the blade angle and the point held")
	verify(edge.distance_to(centre)<8,"knife follows the selected point")
	await snap("knife-over-tomato")
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = move.position
	release.global_position = release.position
	root.push_input(release,true)
	await create_timer(.52).timeout
	if not verify(board.faces.size()==2,"press to split a tomato"):return false
	await snap("first-cut")
	var half: RigidBody2D = board.faces.values()[0].body
	await click_at(board.project(half.position,half),view)
	await create_timer(.52).timeout
	if not verify(board.faces.size()==3,"tap the half again"):return false
	await snap("second-cut")
	var parts: Array = board.faces.values()
	var after := 0.0
	for i in parts.size():
		after += parts[i].body.mass
		for j in range(i):
			verify(Geometry2D.intersect_polygons(parts[i].outline,parts[j].outline).is_empty(),"recut pieces stay separate")
	return verify(absf(after-mass)<.00001,"cut twice without losing food")
