extends Node
## Project every street invitation after the camera and the walking figures move.
## All collision tests are in the same panorama, even in a scaled window.
const Art=preload("res://scripts/rebuild/authored_dialogue_art.gd")
const Keeper=preload("res://scripts/rebuild/food_truck_resident.gd")
var host
var world:Control
var keepers:Array[Control]=[]
var residents:Array[Control]=[]
var body_hits:Dictionary={}
var chess:Control
var _heads:Array[Rect2]=[]
var _taken:Array[Rect2]=[]
var _frame:Rect2
var _to_world:Transform2D

func install(game,road:Control)->void:
	host=game
	world=road.world
	process_priority=3
	for child in world.get_children():
		if child.get_script()==Keeper:
			keepers.append(child)
			residents.append(child.portrait)
		elif child is TextureRect and child.has_meta("campaign_resident"):
			residents.append(child)
		elif child is Button and child.has_meta("campaign_resident"):
			body_hits[child]=world.get_node_or_null(NodePath(str(child.get_meta("campaign_resident"))))
	chess=world.get_node_or_null("ChessVisitor") as Control
	road.add_child(self)

func _bounds(item:Control)->Rect2:
	return _to_world*item.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,item.size)

func _head(item:Control)->void:
	if not Art.painted(item):return
	var rect:=_bounds(item)
	if rect.intersects(_frame):_heads.append(rect)

func _process(_delta:float)->void:
	if not is_instance_valid(world) or not is_instance_valid(host.walker):return
	var active:bool=host.view=="world" and not host.busy and not is_instance_valid(host.modal)
	var task:Button=host.campaign.target
	if not is_instance_valid(task) or not world.is_ancestor_of(task):task=null
	var figure:Control=host.campaign.supplied_actor
	var saturday:Control
	if is_instance_valid(figure) and world.is_ancestor_of(figure):
		saturday=figure.get_node_or_null("XiaoliuAtWork/XiaoliuConversation")
	if task and task.has_node("XiaoliuConversation"):saturday=task.get_node("XiaoliuConversation")
	if task and task.has_meta("place_action"):task.visible=active
	if task and task.has_meta("held_by"):
		task.visible=active and Art.painted(task.get_meta("held_by").get_ref() as Control)
	if task and task.has_meta("body_owner"):
		var body:=task.get_meta("body_owner").get_ref() as Control
		task.visible=active and Art.painted(body)
		if task.visible:task.position=body.position
	if is_instance_valid(chess) and is_instance_valid(chess.bubble):chess._sync_bubble()
	for hit:Button in body_hits:
		if not is_instance_valid(hit):continue
		var person:=body_hits[hit] as TextureRect
		hit.visible=active and Art.painted(person)
		if hit.visible:hit.position=person.position
	if not active:
		for keeper in keepers:
			if is_instance_valid(keeper) and is_instance_valid(keeper.bubble):keeper.bubble.hide()
		if saturday:saturday.hide()
		if task and task.has_meta("street_speaker"):task.hide()
		return
	var appointment:bool=task!=null and task.has_meta("street_speaker")
	var guest_ready:bool=is_instance_valid(chess) and is_instance_valid(chess.bubble) and chess.bubble.visible
	if not appointment and not guest_ready and not saturday:
		var chatting:=false
		for keeper in keepers:
			if is_instance_valid(keeper) and keeper.wants_bubble:
				chatting=true
				break
		if not chatting:return
	_to_world=world.get_global_transform_with_canvas().affine_inverse()
	_frame=_to_world*host.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,host.size)
	_heads.clear()
	_taken.clear()
	if host.walker.is_visible_in_tree():
		_heads.append(_to_world*host.walker.get_global_transform_with_canvas()*host.walker._actor_rect())
	for person in residents:_head(person)
	if is_instance_valid(chess):_head(chess.figure)
	if is_instance_valid(figure) and not residents.has(figure):_head(figure)
	for place in host._shop_fronts:
		var front:Dictionary=host._shop_fronts[place]
		var sign:Control=front.hint if front.has("hint") else front.door.get_node("TruckDoorSign")
		if sign.is_visible_in_tree():_taken.append(_bounds(sign))
	# A task takes precedence over optional chat. The visible control is
	# always also the hit target, including the moving community errand.
	if appointment:
		var person:=task.get_meta("street_speaker").get_ref() as Control
		_place(task,person)
		if is_instance_valid(person) and person.is_inside_tree() and person.get_parent().get_script()==Keeper:
			person.get_parent().bubble.position=task.position
	if saturday:_place(saturday,figure)
	if guest_ready:
		_place(chess.bubble,chess.figure)
	for keeper in keepers:
		if is_instance_valid(keeper) and keeper.wants_bubble:
			_place(keeper.bubble,keeper.portrait)

func _place(cue:Control,person:Control)->void:
	if not Art.painted(person) or not world.is_ancestor_of(person) or (person.get_parent().get_script()==Keeper and person.get_parent().entering_shop):
		cue.hide()
		return
	var body:=_bounds(person)
	if not body.has_area() or not _frame.has_point(body.position+body.size*Vector2(.5,.15)):
		cue.hide()
		return
	# Keep the paper tail above the head. Try the other shoulder before
	# giving way to a conversation with higher priority.
	var gap:=Art.HEAD_GAP
	var center:=body.get_center().x
	var first:=Art.cue_left(body,cue.size)
	var best:=INF
	var winner:=Rect2()
	for x:float in [first,center-cue.size.x*.5,center-cue.size.x+16.0,center-16.0]:
		x=clampf(x,_frame.position.x+gap,_frame.end.x-cue.size.x-gap)
		if x>=body.end.x or x+cue.size.x<=body.position.x:continue
		var top:=body.position.y-cue.size.y-gap
		var y:=top
		for other in _heads:
			if other.position.y>=body.position.y:continue
			if other.end.x+gap<=x or x+cue.size.x+gap<=other.position.x:continue
			y=minf(y,other.position.y-cue.size.y-gap)
		if top-y>Art.MAX_HEAD_GAP-gap or y<_frame.position.y+gap:continue
		var area:=Rect2(Vector2(x,y),cue.size)
		if not Art._unoccupied(area,_taken):continue
		if top-y<best:
			best=top-y
			winner=area
			if best<.01:break
	if winner.has_area():
		_taken.append(winner)
		var parent:Control=cue.get_parent()
		cue.position=winner.position if parent==world else parent.get_global_transform_with_canvas().affine_inverse()*world.get_global_transform_with_canvas()*winner.position
		cue.show()
		return
	cue.hide()
