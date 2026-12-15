extends Control
var road:Control
var target:=Vector2.ZERO
var active:=false
var alpha:=0.0
var age:=0.0
var holding_ground:=false
var last_pointer:=Vector2.ZERO
const STEER_THRESHOLD:=8.0

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	road.world.gui_input.connect(_ground_input)

func _can_steer()->bool:
	return is_visible_in_tree() and (not road.can_walk.is_valid() or road.can_walk.call())

func _input(event:InputEvent)->void:
	# A door or portrait under the pointer must not swallow a change of mind.
	# Modal tools and their own secondary-click actions keep priority.
	if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_RIGHT or not event.pressed:return
	if not road.courier.walking or not _can_steer() or get_viewport().gui_is_dragging():return
	if road.can_interact.is_valid() and not road.can_interact.call():return
	_stop()
	get_viewport().set_input_as_handled()

func _stop()->void:
	holding_ground=false
	road.courier.cancel()
	active=false

func _notification(what:int)->void:
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:holding_ground=false

func _ground_input(event:InputEvent)->void:
	if not _can_steer():
		holding_ground=false
		return
	if event is InputEventMouseMotion:
		if holding_ground and (event.button_mask & MOUSE_BUTTON_MASK_LEFT)==0:holding_ground=false
		if holding_ground and not event.relative.is_zero_approx():_steer(event.position)
		return
	if not event is InputEventMouseButton:return
	if event.canceled:
		holding_ground=false
		return
	if not event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT and holding_ground:
			_steer(event.position)
			holding_ground=false
		return
	if event.button_index==MOUSE_BUTTON_RIGHT:
		_stop();road.world.accept_event();return
	if event.button_index!=MOUSE_BUTTON_LEFT or event.position.y<760:return
	holding_ground=true
	last_pointer=road.world.get_global_transform_with_canvas()*event.position
	road.courier.walk_to(Vector2(event.position.x,872))
	_show_target(road.courier.target)
	road.world.accept_event()

func _steer(at:Vector2)->void:
	# The road moves under a stationary mouse. Measure intent on screen, but
	# give Anne the actual point on the road, even for a quick flick and lift.
	var pointer:Vector2=road.world.get_global_transform_with_canvas()*at
	if absf(pointer.x-last_pointer.x)<STEER_THRESHOLD or at.y<760:return
	if not get_viewport_rect().has_point(pointer):return
	last_pointer=pointer
	road.courier.walk_to(Vector2(at.x,872))
	_show_target(road.courier.target,not active)

func _show_target(at:Vector2,pulse:=true)->void:
	target=at
	if pulse:age=0.0
	active=true
	alpha=1.0
	queue_redraw()

func _process(delta:float)->void:
	if not is_instance_valid(road.courier):return
	var courier=road.courier
	if holding_ground and (not _can_steer() or courier.target.distance_to(target)>2):
		holding_ground=false
	# Observe the walk itself, including approaches started by shop and NPC
	# buttons. Never replace their arrival callback with a marker callback.
	if courier.walking and _can_steer() and courier.foot.distance_to(courier.target)>8:
		if not active or target.distance_to(courier.target)>2:_show_target(courier.target)
		age+=delta
	else:
		active=false
		if alpha<=0:return
		alpha=move_toward(alpha,0.0,delta*8.0)
	queue_redraw()
func _draw()->void:
	if alpha<=0:return
	var radius:=13.0+8.0*exp(-age*9.0)
	var color:=Color(.35,.32,.26,alpha*.7)
	for side in [-1,1]:
		draw_line(target+Vector2(side*radius,-3),target+Vector2(side*(radius+7),0),color,2,true)
		draw_line(target+Vector2(side*radius,3),target+Vector2(side*(radius+7),0),color,2,true)
	draw_circle(target,2.5,color)
