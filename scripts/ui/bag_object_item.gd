extends Button
## Move the illustration inside a stationary pointer and keyboard target.
var artwork:Control
var _rest:Vector2
var _raised:=false
var _held:=false
var _motion:Tween
var _selected:=false

func caption_fits()->bool:
	var caption:=get_node_or_null("ObjectCaption") as Label
	if not caption or not caption.visible:return false
	var font:=caption.get_theme_font("font")
	var extent:=font.get_multiline_string_size(caption.text,HORIZONTAL_ALIGNMENT_CENTER,
		caption.size.x-4,caption.get_theme_font_size("font_size"))
	return extent.y<=caption.size.y and extent.x<=caption.size.x

func mark_selected(chosen:bool)->void:
	if chosen==_selected:return
	_selected=chosen
	var caption:=get_node_or_null("ObjectCaption") as Label
	if caption:caption.add_theme_color_override("font_color",Color("255e55") if chosen else Color("624c37"))
	queue_redraw()

func _draw()->void:
	if not _selected or not is_instance_valid(artwork):return
	var caption:=get_node_or_null("ObjectCaption") as Label
	if not caption or not caption.visible:return
	var mid:=Vector2(size.x*.5,size.y-2)
	draw_line(mid-Vector2(17,0),mid+Vector2(17,0),Color("398072"),3.0,true)

func _ready()->void:
	set_process(false)
	set_meta("owns_interaction_feedback",true)
	var empty:=StyleBoxEmpty.new()
	for state:String in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		add_theme_stylebox_override(state,empty)
	mouse_exited.connect(set_raised.bind(false))
	focus_entered.connect(set_raised.bind(true))
	focus_exited.connect(func():
		if not is_hovered():set_raised(false))
	button_down.connect(_press)
	button_up.connect(_release)
	visibility_changed.connect(func():
		if not is_visible_in_tree():_reset())
	get_window().focus_exited.connect(_reset)

func attach_art(node:Control)->void:
	artwork=node
	_rest=artwork.position

func _gui_input(event:InputEvent)->void:
	# Enter and the map/notebook shortcuts must act on the previewed item.
	if disabled or not event is InputEventMouseMotion or event.button_mask!=0:return
	if not has_focus():grab_focus()
	else:set_raised(true)

func set_raised(raised:bool)->void:
	if not is_instance_valid(artwork) or raised==_raised:return
	_raised=raised
	if not _held:_settle()

func _press()->void:
	if not is_instance_valid(artwork) or disabled or not is_visible_in_tree():return
	_held=true
	set_process(true)
	# Keep contact immediate without jumping the full distance from hover.
	var contact:=_rest+Vector2.DOWN
	artwork.position=artwork.position.move_toward(contact,.65)
	_move(contact,.068)

func _process(_delta:float)->void:
	if disabled:_reset()

func _release()->void:
	if not _held:return
	_held=false
	set_process(false)
	_settle()

func _notification(what:int)->void:
	if what==NOTIFICATION_SCROLL_BEGIN:_release()

func _reset()->void:
	if _motion:_motion.kill()
	set_process(false)
	_held=false
	_raised=false
	if is_instance_valid(artwork):artwork.position=_rest

func _settle()->void:
	if not is_instance_valid(artwork):return
	if disabled or not is_visible_in_tree():_reset();return
	_move(_rest+Vector2.UP*(6 if _raised else 0),.115)

func _move(destination:Vector2,duration:float)->void:
	if _motion:_motion.kill()
	_motion=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion.tween_property(artwork,"position",destination,duration)


# One detent, key or paper arrow exposes one complete row. The selected
# object drives the description and the existing map / book shortcuts.
class Rows extends ScrollContainer:
	const UI=preload("res://scripts/ui/paper_ui.gd")
	const TAP_SLOP:=12.0
	const TURN_DISTANCE:=32.0
	var host:Control
	var grid:GridContainer
	var previous:Button
	var following:Button
	var page:Label
	var current:=0
	var pages:=0
	var column:=0
	var _holding:=false
	var _moving:=false
	var _on_rail:=false
	var _start:=Vector2.ZERO
	var _start_scroll:=0
	var _start_row:=0
	var _start_column:=0
	var _pressed_item:Button

	func _ready()->void:
		set_process_input(false)
		visibility_changed.connect(_cancel_pull)
		get_window().focus_exited.connect(_cancel_pull)
		get_window().size_changed.connect(_cancel_pull)

	func _notification(what:int)->void:
		if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
			_cancel_pull()

	func bind_rows(owner_node:Control,items:GridContainer)->void:
		host=owner_node
		grid=items
		pages=ceili(float(grid.get_child_count())/grid.columns)
		var bag:=get_parent() as Control
		previous=UI.ink_action(bag,"◀",Rect2(548,294,60,57),_move_row.bind(-1))
		previous.name="PreviousBagRow"
		previous.accessibility_name=host._tr("上一排物品","Previous row of items")
		following=UI.ink_action(bag,"▶",Rect2(700,294,60,57),_move_row.bind(1))
		following.name="NextBagRow"
		following.accessibility_name=host._tr("下一排物品","Next row of items")
		page=UI.paper_heading(bag,"",Rect2(608,294,92,57),21)
		page.name="BagRowNumber"
		page.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		for i in grid.get_child_count():
			grid.get_child(i).focus_entered.connect(select_row.bind(i))
		if grid.get_parent() is CenterContainer:
			grid.get_parent().sort_children.connect(_center_grid,CONNECT_DEFERRED)
			_center_grid.call_deferred()
		if grid.get_child_count()%grid.columns:
			grid.sort_children.connect(_center_last_row,CONNECT_DEFERRED)
			_center_last_row.call_deferred()
		select_row(0)
		set_process_input(true)

	func _center_grid()->void:
		if not is_inside_tree() or not is_instance_valid(grid):return
		# The narrow thumb occupies the margin inside the bag. Keep the slot
		# centres on the original axis of the lining and the title below.
		grid.position.x=roundf((size.x-grid.size.x)*.5)

	func _center_last_row()->void:
		if not is_inside_tree() or not is_instance_valid(grid):return
		# Position the actual controls, including their contact areas. Leave
		# each complete row under GridContainer's own layout.
		var count:=grid.get_child_count()
		var remaining:=count%grid.columns
		if not remaining:return
		var gap:=grid.get_theme_constant("h_separation")
		var step:float=grid.get_child(0).size.x+gap
		var left:=roundf((grid.size.x-remaining*step+gap)*.5)
		for i in remaining:
			var slot:=grid.get_child(count-remaining+i) as Button
			slot.position.x=left+step*i

	func select_row(index:int)->void:
		current=index
		column=index%grid.columns
		var row:=floori(float(index)/grid.columns)
		page.text="%d / %d"%[row+1,pages]
		previous.disabled=row==0
		following.disabled=row+1==pages

	func _move_row(step:int)->bool:
		var row:=floori(float(current)/grid.columns)+step
		if row<0 or row>=pages:return false
		# The last row may have only one photo. Page back to the same
		# column unless the player deliberately focused a different object.
		var wanted:=column
		var next:=mini(grid.get_child_count()-1,row*grid.columns+wanted)
		var slot:=grid.get_child(next) as Button
		slot.grab_focus()
		column=wanted
		scroll_vertical=roundi(grid.position.y+slot.position.y)
		return true

	func _live()->bool:
		return is_visible_in_tree() and is_instance_valid(host) and not host.busy and is_instance_valid(host.modal) and host.modal.is_ancestor_of(self) and host._modal_dismissing_id==0

	func _begin_pull(point:Vector2)->void:
		if pages<2 or not Rect2(Vector2.ZERO,size).has_point(point):return
		_start=point
		_start_scroll=scroll_vertical
		_start_row=floori(float(current)/grid.columns)
		_start_column=column
		_holding=true
		_moving=false
		var rail:=get_v_scroll_bar()
		_on_rail=rail.visible and rail.get_rect().has_point(point)
		if _on_rail:return
		# Preserve the ordinary Button down / up path, including selection
		# and keyboard focus. A blank gap between pictures is also draggable.
		var local:Vector2=grid.get_global_transform_with_canvas().affine_inverse()*(get_global_transform_with_canvas()*point)
		for slot:Button in grid.get_children():
			if slot.get_rect().has_point(local):
				_pressed_item=slot
				return
		get_viewport().set_input_as_handled()

	func _disarm()->void:
		if is_instance_valid(_pressed_item):
			# A native scroll cancels the pending button press. The physical
			# release can then clear GUI capture without opening a picture.
			_pressed_item.notification(NOTIFICATION_SCROLL_BEGIN)
		_pressed_item=null

	func _cancel_pull()->void:
		if not _holding:return
		_disarm()
		_holding=false
		scroll_vertical=_start_scroll
		if _live():
			column=_start_column
			_move_row(_start_row-floori(float(current)/grid.columns))

	func _stride()->float:
		return maxf(1,grid.get_child(grid.columns).position.y-grid.get_child(0).position.y)

	func _land(row:int)->void:
		var target:=clampi(row,0,pages-1)
		column=_start_column
		_move_row(target-floori(float(current)/grid.columns))
		if target!=_start_row:host.sound.play("paper")

	func _pull(point:Vector2,release:bool)->void:
		var delta:=_start-point
		if not _moving and delta.length()>=TAP_SLOP:
			_moving=true
			_disarm()
		if release:
			_holding=false
			_pressed_item=null
		if not _moving:return
		var rise:=delta.y if absf(delta.y)>absf(delta.x) else 0.0
		if not release:
			scroll_vertical=_start_scroll+roundi(rise)
			get_viewport().set_input_as_handled()
			return
		var travel:=0
		if absf(rise)>=TURN_DISTANCE:
			travel=signi(roundi(rise))*maxi(1,roundi(absf(rise)/_stride()))
		_land(_start_row+travel)

	func _input(event:InputEvent)->void:
		if not _live():
			_cancel_pull()
			return
		if _holding and event is InputEventMouseMotion:
			if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
				_cancel_pull()
				get_viewport().set_input_as_handled()
			elif not _on_rail:
				_pull(get_global_transform_with_canvas().affine_inverse()*event.position,false)
			return
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			var point:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
			if event.canceled:
				_cancel_pull()
			elif event.pressed:
				_cancel_pull()
				_begin_pull(point)
			elif _holding and _on_rail:
				# Let the existing scrollbar handle its own track and thumb.
				_holding=false
				_land(roundi(scroll_vertical/_stride()))
			elif _holding:
				_pull(point,true)
			return
		if _holding and (event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton) and event.is_pressed():
			_cancel_pull()
		var step:=UI.paper_step(event,self)
		if not step:return
		get_viewport().set_input_as_handled()
		if _move_row(step):host.sound.play("paper")
