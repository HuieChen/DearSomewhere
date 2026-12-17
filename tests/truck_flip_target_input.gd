extends "res://tests/truck_turner_depth_input.gd"
## --hot-scoop uses the normal basket, board and knife before this two-slice comparison.
## Only the heat clock is stepped. The bodies, toss and contact face use the running pan.
var _early_word := ""

func check_cue(flow, target:Dictionary, other:Dictionary, urgent:bool) -> void:
	var label:Label=flow.heat_note
	verify(not flow.game.pan_closeup.hint.visible,"no second tip competes with a flip")
	verify(flow.plate.get_theme_color("icon_normal_color")==Color.WHITE,"plate keeps its painted colour")
	var delta:Vector2=target.bounds.get_center()-other.bounds.get_center()
	# On a near diagonal the target can be both above and to the left.
	# Read the actual word and check its direction against the two centres.
	var x_word := ("left" if delta.x<0 else "right") if lang=="en" else ("左边" if delta.x<0 else "右边")
	var y_word := ("top" if delta.y<0 else "bottom") if lang=="en" else ("上方" if delta.y<0 else "下方")
	var horizontal := x_word in label.text.to_lower()
	var vertical := y_word in label.text.to_lower()
	var separation := absf(delta.x) if horizontal else absf(delta.y)
	var word := x_word if horizontal else y_word
	print("CUE ",target.bounds.get_center()," vs ",other.bounds.get_center()," ",label.text)
	verify(label.is_visible_in_tree() and label.get_line_count()==1 and label.position.y>=flow.game.pan_closeup.get_node("AddWater").get_rect().end.y+15 and label.get_rect().end.y<=880 and not label.get_rect().intersects(flow.plate.get_rect()),"one clear line below the water controls")
	verify(flow.get("_turn_target")==target.body.get_instance_id(),"alert identifies the hot slice by body")
	verify(horizontal!=vertical and separation>=maxf(42.0,maxf(absf(delta.x),absf(delta.y))*.68),"points to the exposed piece on screen")
	if urgent:
		verify(word==_early_word,"the warning keeps the direction as the neighbour lands")
	else:
		_early_word=word
	verify(("now" in label.text if lang=="en" else "焦" in label.text)==urgent,"correct urgency")

func hot_scoop(view:Control,lower:Dictionary,upper:Dictionary) -> void:
	var game=view.kitchen
	var pan=game.pan_closeup
	var flow=game.service
	# The same lower-right potato during another slice's real toss and landing.
	var axis:int=-1
	for gap:Vector2 in [Vector2(180,177),Vector2(180,216),Vector2(180,202),Vector2(180,184)]:
		axis=flow._direction_axis(gap,axis)
		verify(axis==Vector2.AXIS_X,"neighbour in flight cannot rename the right slice")
	verify(flow._direction_axis(Vector2(16,160),axis)==Vector2.AXIS_Y,"a real push across the pan changes direction")
	verify(flow._direction_axis(Vector2(4,9),axis)<0,"no direction for a stack")
	var cooker=game.world.reactions
	var label:Label=flow.heat_note
	# Use an outward stroke if the halves came to rest in a stack.
	if lower.bounds.get_center().distance_to(upper.bounds.get_center())<85:
		var mid:Vector2=lower.art.position*.6
		await gesture(mid-Vector2(46,0),mid+Vector2(46,0),false)
		await create_timer(.86).timeout
	cooker.set_physics_process(false)
	await heat(view,2)
	if not verify(game.session.heating and game.session.heat_level=="medium","selected medium"):return
	var a:Dictionary=lower.body.get_meta("thermal")
	var b:Dictionary=upper.body.get_meta("thermal")
	for i in 160:
		cooker.advance(.25)
		await process_frame
		if minf(thermal_model.turn_risk(a),thermal_model.turn_risk(b))>=thermal_model.TURN_SOON: break
	await create_timer(.19).timeout
	print("HEAT ",a.get("sear_load")," ",b.get("sear_load"))
	if not verify(minf(thermal_model.turn_risk(a),thermal_model.turn_risk(b))>=thermal_model.TURN_SOON and not game.session.plate().burnt,"two golden undersides"):return
	var first:=lower if thermal_model.turn_risk(a)>thermal_model.turn_risk(b) else upper
	var second:=upper if first==lower else lower
	var before:=label.text
	# Either one is valid when both start browning on the same tick.
	if absf(thermal_model.turn_risk(a)-thermal_model.turn_risk(b))<.045:
		for part in [lower,upper]:
			if part.body.get_instance_id()==flow.get("_turn_target"):
				first=part
				second=upper if first==lower else lower
	check_cue(flow,first,second,false)
	await snap("both")
	var one:Dictionary=first.body.get_meta("thermal")
	var two:Dictionary=second.body.get_meta("thermal")
	var initial:int=one.contact_face
	var neighbour:int=two.contact_face
	var probe:Vector2=first.bounds.get_center()
	print("TAP expect ",first.body.get_instance_id()," at ",probe," grip ",pan._keep_grip," solid ",pan._solid_under(probe)," lane ",pan._separate_lane(first)," transform ",view.container.get_global_transform_with_canvas()*view.viewport.get_final_transform())
	pan.gui_input.connect(func(e):
		if e is InputEventMouseButton: print("RECEIVED ",e.position," down ",e.pressed," grip ",pan._keep_grip," lift ",pan._lift_time," tap ",pan._tap_id))
	await click_at(probe,view)
	print("PICK ",first.body.turning," ",pan._last_flip," ",pan._grip_cursor)
	await create_timer(.81).timeout
	print("TOUCH ",initial,"->",one.contact_face," vs ",neighbour,"->",two.contact_face)
	if not verify(one.contact_face!=initial and two.contact_face==neighbour,"one tap turns only the named slice"):return
	check_cue(flow,second,first,false)
	verify(before!=label.text,"same pan hands off to the other slice")
	await snap("next")
	for i in 48:
		cooker.advance(.25)
		await process_frame
		if thermal_model.turn_risk(two)>=thermal_model.TURN_NOW: break
	await create_timer(.16).timeout
	check_cue(flow,second,first,true)
	verify(not game.session.plate().burnt,"still time to turn the other piece")
	await snap("urgent")
	check_support(pan,first)
	await click_at(second.bounds.get_center(),view)
	await create_timer(.82).timeout
	verify(two.contact_face!=neighbour and one.contact_face!=initial,"both rescued")
	verify(not game.session.plate().burnt and "糊" not in label.text and "now" not in label.text,"no stale warning")
	await snap("rescued")
	check_support(pan,second)
	# Let the other two faces brown. Switching the burner off should
	# dismiss the hint without needing to put the turner down.
	for i in 64:
		cooker.advance(.25)
		await process_frame
		if maxf(thermal_model.turn_risk(a),thermal_model.turn_risk(b))>=thermal_model.TURN_SOON: break
	await create_timer(.17).timeout
	verify(flow.get("_turn_target") in [lower.body.get_instance_id(),upper.body.get_instance_id()],"new side can ask again")
	await heat(view,0)
	verify(flow.get("_turn_target")==0 and not game.session.heating,"shutoff clears target")
	verify(pan._keep_grip,"dial preserves grip")

# Inspect the same projection used by the two draw layers. A centred
# pointer must leave part of the blade visible, with its lip under the cut.
func check_support(pan,part:Dictionary) -> void:
	var hand=pan._draw_hand
	if not verify(hand!=null,"tool drawn on the pan"):return
	var blade:=PackedVector2Array()
	for p in pan.BLADE_CORNERS:
		blade.append(hand.face(p))
	var visible:=Geometry2D.clip_polygons(blade,part.surface)
	var under:=Geometry2D.intersect_polygons(blade,part.surface)
	var outside:=_area(visible)
	var inside:=_area(under)
	print("LIP visible ",outside," under ",inside," seam ",pan._draw_seam)
	verify(outside>inside*.6 and inside>12,"edge carries the bite without hiding the blade")
	verify(not Geometry2D.is_point_in_polygon(hand.face(Vector2(pan.Hand.NECK,0.0)),part.surface),"visible shoulder outside the food")

func _area(polys:Array) -> float:
	var total := 0.0
	for poly:PackedVector2Array in polys:
		var signed_area := 0.0
		for i in poly.size():
			signed_area += poly[i].cross(poly[i-1])
		total += absf(signed_area)*.5
	return total
