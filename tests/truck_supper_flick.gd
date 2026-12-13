extends "res://tests/truck_supper_rounds.gd"

# Take a loaded pan to the tap and back via the normal D5 hot order. Flick
# towards food, let go while still above the rim, wait for the head, then
# recover the dropped spatula through its artwork and finish the order.
func run() -> void:
	variant_id = 4
	await super.run()

# inspect_pan already stirs a real ingredient. Compare each physical body
# to its own work before lifting the spatula. Do not reset the simulation.
var work_before: Dictionary = {}

func active_pieces() -> int:
	var count := 0
	for piece in w._foods.get_children():
		if float(piece.get_meta("thermal",{}).get("stir_work",0))>work_before[piece.get_instance_id()]:
			count+=1
	return count

func tool_point(spatula, first: int, last: int) -> Vector2:
	for x in range(first,last,3):
		var point: Vector2 = w.to_local(spatula.to_global(Vector2(x,0)))
		if spatula.can_pick(point):
			return point
	return Vector2.INF

func stroke_sample(tool) -> Dictionary:
	var tip: Vector2 = tool.position+Vector2(-14,0).rotated(tool.rotation)
	var gap := INF
	var strokes := []
	for piece in w._foods.get_children():
		gap = minf(gap,tip.distance_to(piece.position))
		strokes.append(float(piece.get_meta("thermal",{}).get("stir_work",0.0)))
	return {"frame":frames_observed,"tip":str(tip),"nearest":gap,"work":strokes,"held":tool.active,"moving":tool.releasing,"face_count":_blade_food.size(),"angle":tool.rotation}

var _blade_food: Dictionary = {}

func _face_entered(_rid: RID, body: Node, _index: int, local_shape: int) -> void:
	if not is_instance_valid(body) or body.get_parent()!=w._foods:return
	var key:=body.get_instance_id()
	var name_tag:=str(body.get_meta("id",""))
	report.face_touch.append([frames_observed,local_shape,name_tag,str(body.position)])
	if local_shape==0:_blade_food[key]=true

func _face_left(_rid: RID, body: Node, _index: int, local_shape: int) -> void:
	if is_instance_valid(body) and local_shape==0:_blade_food.erase(body.get_instance_id())

func stir() -> bool:
	stage("flick")
	work_before.clear()
	for piece in w._foods.get_children():
		work_before[piece.get_instance_id()] = float(piece.get_meta("thermal",{}).get("stir_work",0))
	report["before_flick"] = work_before.values()
	var tool = w._spatula
	report.face_touch=[]
	tool.rigid.body_shape_entered.connect(_face_entered)
	tool.rigid.body_shape_exited.connect(_face_left)
	var start := tool_point(tool,-24,19)
	if not require(start.is_finite(),"exposed part of spatula"):return false
	await act(start,"move")
	await act(start,"down")
	if not require(tool.active,"lift metal spatula"):return false
	var above: Vector2 = pan.point(Vector2(810,468))
	var up := Vector2(start.x,maxf(435.0,start.y-92.0))
	await swipe(start,up,16)
	await swipe(up,above,46)
	await pause(.3)
	var pick: Vector2 = pan.point(Vector2(810,576))
	var destination := pick
	var nearest: float = INF
	for piece in w._foods.get_children():
		var distance: float = piece.position.distance_squared_to(pick)
		if distance<nearest:
			nearest = distance
			destination = piece.position
			report["aimed_at"] = str(piece.position)
			report["selected"] = str(piece.get_meta("id",""))
	var grab: Vector2 = (tool.grip.local_anchor-Vector2(-14,0)).rotated(tool.grip.target_angle)
	var target := destination+grab
	await capture_pan("12a-before-flick")
	await swipe(above,target,2)
	await act(target,"up")
	var release := stroke_sample(tool)
	report["stroke"] = [release]
	report["pending"] = tool.releasing
	report["held"] = tool.active
	report["stir_at_release"] = active_pieces()
	report["release_gap"] = tool.rigid.to_global(tool.grip.local_anchor).distance_to(tool.grip.target)
	report["mouse_up_head"] = str(tool.position)
	check(tool.releasing and not tool.active and active_pieces()==0 and release.nearest>35.0, "released above pan before contact")
	await capture_pan("12b-let-go")
	var ticks := 0
	while tool.releasing and ticks<215:
		ticks+=1
		await physics_frame
		report.stroke.append(stroke_sample(tool))
		if not report.has("first_contact_tick") and active_pieces()>0:
			report["first_contact_tick"] = frames_observed-int(release.frame)
			report["contact_head"] = str(tool.position)
	report["release_ticks"] = frames_observed-int(release.frame)
	report["stirred"] = active_pieces()
	var touched := false
	for contact in report.face_touch:
		if contact[1] == 0 and contact[0] > release.frame:
			touched = true
	check(touched, "the blade face physically meets food after release")
	var settled: Array = stroke_sample(tool).work
	await pause(.2)
	check(stroke_sample(tool).work == settled, "settled contact does not add more work")
	tool.rigid.body_shape_entered.disconnect(_face_entered)
	tool.rigid.body_shape_exited.disconnect(_face_left)
	await capture_pan("12c-contact")
	print("FLICK ", report.stir_at_release, " -> ", report.stirred, " gap ",report.release_gap," ticks ",ticks)
	check(not tool.active and not tool.releasing and report.stirred>0, "the released head still agitates the ingredients at real contact")
	check(first_escape.is_empty() and game.session.dish.size()==3, "all three pieces remain in the pan after the flick")
	var handle := tool_point(tool,46,116)
	if not handle.is_finite():handle = tool_point(tool,-21,46)
	if not require(handle.is_finite(),"visible grip after release"):return false
	await act(handle, "move")
	await act(handle, "down")
	if not require(tool.active,"recover the utensil and return it to the cup"):return false
	var mouth: Vector2 = tool.cup_mouth().get_center()
	var lift := handle-Vector2(0,92)
	await swipe(handle,lift,27)
	await swipe(lift,mouth-Vector2(0,100),46)
	await swipe(mouth-Vector2(0,100),mouth,24)
	await act(mouth,"up")
	await pause(.95)
	return require(not tool.active and (tool.storing or tool.docked), "the cup takes the spatula")
