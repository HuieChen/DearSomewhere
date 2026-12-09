extends RefCounted
## PlayerFilm optional stop. Use after the post office exit, with the town map
## available and no mandatory dialogue open (any day, spare daytime is best).
## If Arthur has mail, choose his chess invitation. Never replace a finished save.
## Returns to the chess street with the board saved and the map usable.

static func play(d) -> bool:
	if not await d.travel("chess_stall"):
		return _fail("the map did not arrive at the chess stall")
	var bubble: Control = d.node("ChessConversation")
	if not is_instance_valid(bubble) or not bubble.is_visible_in_tree():
		return _fail("the seated resident has no visible speech bubble")
	var guest: String = bubble.get_parent().guest
	await d.click_at(bubble.get_global_transform_with_canvas() * (bubble.size * .5))
	if not await _answer(d, "yes") or not await _answer(d, "gomoku"):
		return false
	var board: Control = await _visible(d, "PlayingBoard", 5.0)
	if not is_instance_valid(board) or board.get_parent().mode != "gomoku":
		return _fail("the selected gomoku board did not open")
	var model = board.model
	if not model.result.is_empty():
		return _fail("this resident already has a finished game in this save")
	var first: int = model.moves.size()
	var replies := 0
	for turn in 7:
		if not await _wait_for_opponent(d, model):
			return false
		if not model.result.is_empty():
			break
		var before: int = model.moves.size()
		var index := _point(model)
		if index < 0:
			return _fail("there is no empty intersection")
		await d.click_at(board.get_global_transform_with_canvas() * board.center(index))
		if model.moves.size() <= before or model.cells[index] != 1:
			return _fail("the visible intersection did not receive Anne's stone")
		if not await _wait_for_opponent(d, model):
			return false
		if model.moves.size() >= before + 2 and model.cells[model.moves[before + 1]] == -1:
			replies += 1
		await d.settle(.26)
		if not model.result.is_empty():
			break
	if replies == 0 or model.moves.size() <= first:
		return _fail("no exchange of black and white stones was observed")
	var count: int = model.moves.size()
	print("FILM_GOMOKU guest=", guest, " size=", model.n, " moves=", count, " replies=", replies, " result=", model.result)
	await d.settle(.8)
	if not await d.click("LeaveTable"):
		return _fail("the close mark could not be clicked")
	await d.wait_ready()
	var record: Dictionary = d.host.campaign.journey.state.chess_corner.get(guest + "/gomoku", {})
	if is_instance_valid(d.host.modal) or d.host.view != "world" or record.get("moves", []).size() != count:
		return _fail("the table did not close onto the street with the moves saved")
	return true

static func _answer(d, id: String) -> bool:
	var until := Time.get_ticks_msec() + 14500
	while Time.get_ticks_msec() < until:
		var dialog = d.host.modal
		if is_instance_valid(dialog) and dialog.name == "ChessInvitation":
			var choice := dialog.find_child("Choice_" + id, true, false) as Button
			if is_instance_valid(choice) and choice.is_visible_in_tree() and not choice.disabled:
				await d.settle(.35)
				return await d.click("Choice_" + id)
			# Nanxing's invitation includes Anne's reply before the choices.
			var advance := dialog.find_child("AdvanceDialogue", true, false) as BaseButton
			if is_instance_valid(advance) and advance.is_visible_in_tree() and not advance.disabled:
				await d.settle(.35)
				await d.click_at(advance.get_global_transform_with_canvas() * (advance.size * .5))
		await d.settle(.16)
	return _fail("no selectable dialogue reply: " + id)

static func _visible(d, id: String, seconds: float) -> Control:
	var until := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < until:
		var control: Control = d.node(id)
		if is_instance_valid(control) and control.is_visible_in_tree():
			return control
		await d.settle(.12)
	return null

static func _wait_for_opponent(d, model) -> bool:
	var until := Time.get_ticks_msec() + 4500
	while model.side == -1 and model.result.is_empty() and Time.get_ticks_msec() < until:
		await d.settle(.12)
	if model.side == -1 and model.result.is_empty():
		return _fail("the seated opponent did not reply")
	return true

static func _point(model) -> int:
	# Read only the visible stones. Extend Anne's line, taking a winning
	# intersection or blocking an immediate five when it is on the board.
	var n: int = model.n
	var middle := Vector2i(n / 2, n / 2)
	var best := -1
	var best_score := -INF
	for i in model.cells.size():
		if model.cells[i] != 0:
			continue
		var at := Vector2i(i % n, i / n)
		var score: float = -Vector2(at).distance_squared_to(Vector2(middle)) * .02
		for axis: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i(1,1), Vector2i(1,-1)]:
			for color: int in [1,-1]:
				var length := 1
				var open_ends := 0
				for signum: int in [-1,1]:
					var step := axis * signum
					var p := at + step
					while Rect2i(0,0,n,n).has_point(p) and model.cells[p.y*n+p.x] == color:
						length += 1
						p += step
					if Rect2i(0,0,n,n).has_point(p) and model.cells[p.y*n+p.x] == 0:
						open_ends += 1
				if length >= 5:
					score += 100000 if color == 1 else 90000
				elif open_ends > 0:
					score += pow(length,3) * open_ends * (1.0 if color == 1 else .35)
		if score > best_score:
			best_score = score
			best = i
	return best

static func _fail(reason: String) -> bool:
	push_error("Gomoku film: " + reason)
	return false
