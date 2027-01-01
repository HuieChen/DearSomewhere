extends Node2D
const Tools=preload("res://modules/letter_office/desk_tools.gd")
const Ribbon=preload("res://modules/letter_office/tape_ribbon.gd")
var strokes:=PackedVector2Array()
var office
var path:=PackedVector2Array()
var holding:=""
# Only a mouse drag requires the left button to stay down. Keyboard pickup
# arms the tool without claiming the next mouse movement as a held gesture.
var drawing:=false
var tip:=Vector2.ZERO
var at:=Vector2.ZERO
var anchored:=false
var tape_hint:=false
var knife_angle:=-.55
var sliced:=false
var blade_started:=false
var pinch:=Vector2.ZERO
var remnant:=PackedVector2Array()
var retraction:=1.0
var rewind:Tween

func _ready()->void:
	office=get_parent()
	var saved:Array=office.draft().get("loose_tape",[])
	for p:Array in saved:path.append(Vector2(p[0],p[1]))
	if path.size()>1:
		if not office.draft().get("loose_tape_fitted",false):path=Ribbon.relax(path)
		path=Ribbon.from_roll(path,roll_tip());anchored=path.size()>=2

func enabled()->bool:
	return is_visible_in_tree() and not is_instance_valid(office.modal) and not is_instance_valid(office.packing) and not office.busy

func roll_tip()->Vector2:
	return Tools.AREAS.tape.position+Vector2(9,34)

func on_page(p:Vector2)->bool:
	return office.composer.PAGE.grow(-3).has_point(office.composer.get_global_transform().affine_inverse()*(p))

func persist()->void:
	var coords:Array=[]
	for p in path:coords.append([p.x,p.y])
	office.draft().loose_tape=coords
	office.draft().loose_tape_fitted=true
	office.defer_save()

func start_strip()->void:
	if anchored:return
	if is_instance_valid(rewind):rewind.kill()
	remnant.clear()
	holding="tape";drawing=false;at=roll_tip();path.clear();strokes.clear()
	tape_hint=true
	set_hint("沿信纸拖动，往回拉可以收短。","Pull across the paper. Pull back to shorten.")
	queue_redraw()

func take_knife()->void:
	clear_tape_hint()
	office.queue_redraw()
	holding="knife";drawing=false;sliced=false;at=Tools.AREAS.knife.get_center();tip=at
	if anchored:
		tape_hint=true
		set_hint("用刀尖划过胶带。","Draw the blade across the tape.")
	queue_redraw()

func set_hint(zh:String,en:String)->void:
	if is_instance_valid(office.status):office.status.text=office.t(zh,en)

func clear_tape_hint()->void:
	if not tape_hint:return
	tape_hint=false
	if is_instance_valid(office.status):office.status.text=""

func push_point(p:Vector2)->void:
	at=p
	var pose:Transform2D=office.composer.get_global_transform()
	var local:=pose.affine_inverse()*p
	var area:Rect2=office.composer.PAGE.grow(-Ribbon.WIDTH*.5)
	if area.has_point(local) or not strokes.is_empty():
		var contact:=pose*local.clamp(area.position,area.end)
		if strokes.size()>=520:strokes=Ribbon.relax(strokes)
		Ribbon.feed(strokes,contact)
		path=Ribbon.from_roll(Ribbon.relax(strokes),roll_tip())
	queue_redraw()

func path_length()->float:
	var length:=0.0
	for i in range(1,path.size()):length+=path[i].distance_to(path[i-1])
	return length

func hint_loose_end()->void:
	tape_hint=true
	set_hint("捏住悬空的胶带横拉撕断，或用刻刀划开。","Tug the taut end sideways to tear it, or slice it with the knife.")

func rest_strip()->void:
	if path.size()>=2 and path_length()>5:
		anchored=true
		hint_loose_end()
	else:path.clear()
	holding="";drawing=false;persist();queue_redraw()

func loose_path()->PackedVector2Array:
	var contact:=path[0] if not path.is_empty() else at
	var tangent:=path[0].direction_to(path[1]) if path.size()>1 else Vector2.ZERO
	if holding=="tear":
		return Ribbon.tail(roll_tip(),contact,tangent,pinch,at-pinch)
	return Ribbon.tail(roll_tip(),contact,tangent)

func tug(p:Vector2)->void:
	at=p
	if absf((p-pinch).cross(roll_tip().direction_to(path[0])))>28:
		mounted()
		holding=""
		drawing=false
	queue_redraw()

func recoil(f:float)->void:
	retraction=f
	if f>=1.0:remnant.clear()
	queue_redraw()

func retract()->void:
	if is_instance_valid(rewind):rewind.kill()
	remnant=loose_path()
	retraction=0.0
	rewind=create_tween()
	rewind.tween_method(recoil,0.0,1.0,.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func draw_return(scale_on_desk:float)->void:
	var end:=(remnant.size()-1)*(1.0-retraction)
	if end<.4:return
	var edge:=int(end)
	var short:=remnant.slice(0,edge+1)
	if edge+1<remnant.size() and end>edge:
		short.append(remnant[edge].lerp(remnant[edge+1],end-edge))
	Ribbon.paint(self,short,scale_on_desk,true)

func mounted()->void:
	if path.size()<2:return
	retract()
	var points:=PackedVector2Array()
	for p in path:points.append(office.composer.get_global_transform().affine_inverse()*(p))
	office.composer.add_tape_path(points)
	path.clear();strokes.clear();anchored=false;persist()
	office.audio.play("PAPER_CUT")
	clear_tape_hint()
	queue_redraw()

func distance_to_line(p:Vector2,a:Vector2,b:Vector2)->float:
	if a.is_equal_approx(b):return p.distance_to(a)
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))

func over_tail(p:Vector2)->bool:
	if not anchored or path.size()<2:return false
	var loose:=loose_path()
	for i in range(1,loose.size()):
		if distance_to_line(p,loose[i-1],loose[i])<=12:return true
	return false

func cross_tape(a:Vector2,b:Vector2)->bool:
	if not anchored or path.size()<2:return false
	var segments:=loose_path()
	segments.append_array(path.slice(1))
	for i in range(1,segments.size()):
		if Geometry2D.segment_intersects_segment(a,b,segments[i-1],segments[i])!=null:
			mounted();return true
	return false

func trace_blade(p:Vector2)->void:
	if not drawing or sliced or tip.is_equal_approx(p):return
	# Reject a tap once per stroke. Once moving, even a one-pixel step
	# or the final mouse-up segment can be the one that crosses the tape.
	if not blade_started and tip.distance_to(p)<3.0:return
	blade_started=true
	var previous:=tip
	tip=p
	sliced=cross_tape(previous,p)
	if sliced:return
	var inverse:Transform2D=office.composer.get_global_transform().affine_inverse()
	sliced=office.composer.slice_tape_at(inverse*previous,inverse*p)
	if sliced:office.audio.play("PAPER_CUT")
	else:sliced=cut_print(previous,p)

func cut_print(a:Vector2,b:Vector2)->bool:
	for i in range(office.composer.fragments.size()-1,-1,-1):
		var piece=office.composer.fragments[i]
		if piece.data.get("kind","")=="tape" or not piece.is_visible_in_tree():continue
		var inverse:Transform2D=piece.get_global_transform().affine_inverse()
		var start:Vector2=inverse*a
		var end:Vector2=inverse*b
		var middle:float=piece.size.y*.5
		if Geometry2D.segment_intersects_segment(start,end,Vector2(1,middle),Vector2(piece.size.x-1,middle))==null:continue
		office.composer.selected=piece
		if office.composer.split_selected():
			office.audio.play("PAPER_CUT")
			return true
	return false

func cancel()->bool:
	if holding.is_empty() and not tape_hint and not anchored:return false
	if holding=="tape" or (anchored and holding.is_empty()):
		path.clear();strokes.clear();anchored=false;persist()
	if anchored:hint_loose_end()
	else:clear_tape_hint()
	holding="";drawing=false;queue_redraw();office.queue_redraw()
	return true

func _input(event:InputEvent)->void:
	if not enabled():return
	if event is InputEventKey and event.pressed and event.keycode==KEY_ENTER and not holding.is_empty():
		drawing=false
		if holding=="tape":
			var start:Vector2=office.composer.get_global_transform()*(office.composer.PAGE.position+Vector2(54,88))
			push_point(start);push_point(start+Vector2(75,-4));rest_strip()
		elif anchored:mounted();holding="";queue_redraw();office.queue_redraw()
		else:holding="";clear_tape_hint();queue_redraw();office.open_stock()
		get_viewport().set_input_as_handled();return
	if not event is InputEventMouse:return
	var p:Vector2=event.position
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed and not holding.is_empty():
		cancel()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		# A missed release must not turn a later hover into a tear or a cut.
		if drawing and not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			cancel()
			get_viewport().set_input_as_handled()
			return
		if holding=="tape":push_point(p)
		elif holding=="tear":tug(p)
		elif holding=="knife":
			trace_blade(p)
			if p.distance_to(at)>2:knife_angle=clampf(-.5+(p.y-at.y)*.010,-.92,-.18)
			at=p;queue_redraw()
		else:return
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.canceled:
			if holding.is_empty():return
			cancel()
		elif event.pressed:
			if not Tools.AREAS.tape.has_point(p) and not anchored:clear_tape_hint()
			if holding=="knife":drawing=true;tip=p;blade_started=false
			elif over_tail(p):
				holding="tear";drawing=true;pinch=p;at=p
			elif Tools.AREAS.tape.has_point(p) and not anchored:start_strip();drawing=true
			elif Tools.AREAS.knife.grow(8).has_point(p):take_knife();tip=p;drawing=true;blade_started=false
			else:return
		elif holding=="tape":push_point(p);rest_strip()
		elif holding=="tear":
			tug(p)
			holding="";drawing=false;queue_redraw()
		elif holding=="knife":
			trace_blade(p)
			drawing=false
			if sliced:holding="";clear_tape_hint();queue_redraw();office.queue_redraw()
			elif not Tools.AREAS.knife.grow(16).has_point(p) and not anchored:
				holding="";clear_tape_hint();queue_redraw();office.open_stock()
			else:tip=p;at=p;queue_redraw()
		else:return
	else:return
	get_viewport().set_input_as_handled()

func _notification(what:int)->void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT] and not holding.is_empty():
		cancel()

func _draw()->void:
	if not enabled():return
	var scale_on_desk:float=office.composer.get_global_transform().get_scale().x
	if not remnant.is_empty():draw_return(scale_on_desk)
	if path.size()>1:Ribbon.paint(self,path,scale_on_desk)
	if not path.is_empty() or holding=="tape":
		var contact:=path[0] if not path.is_empty() else at
		if contact.distance_to(roll_tip())>1:
			Ribbon.paint(self,loose_path(),scale_on_desk,true)
	if holding=="knife":
		draw_set_transform(at,knife_angle)
		var rect:=Rect2(Vector2(-2,-14),Tools.AREAS.knife.size)
		draw_texture_rect(Tools.art("knife"),rect,false)

