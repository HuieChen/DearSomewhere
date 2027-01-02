extends Control
## Exact supplied map: destination feedback stays on a small paper caption.

const PhysicalArt=preload("res://scripts/rebuild/physical_art.gd")
const SOURCE_REGION:=Rect2(128,12,1875,1341)
# Rectangles follow buildings in the new scroll's original source pixels.
const SOURCE_HOTSPOTS=[
	["post_office",Rect2(744,689,195,213)], ["chess_stall",Rect2(501,908,281,285)],
	["bookstore",Rect2(497,612,222,195)], ["tarot_shop",Rect2(500,378,264,179)],
	["record_store",Rect2(780,247,194,211)], ["statue",Rect2(912,463,276,271)],
	["community_center",Rect2(1020,262,284,254)], ["residential",Rect2(1240,622,228,178)],
	["grocery",Rect2(1419,340,125,166)], ["market",Rect2(1650,291,180,158)],
	["food_truck",Rect2(1530,573,233,155)], ["lookout",Rect2(1127,824,403,186)],
	["bus_stop",Rect2(1636,756,272,158)] ]
const DESTINATION_NAMES={
	"post_office":["邮局","Post office"],"chess_stall":["树下棋摊","Chess corner"],
	"bookstore":["书店","Bookshop"],"tarot_shop":["塔罗店","Tarot shop"],
	"record_store":["唱片店","Record shop"],"statue":["喷泉广场","Fountain square"],
	"community_center":["社区中心","Community center"],"residential":["海阶居民楼","Sea Steps flats"],
	"grocery":["杂货店","Grocery"],"market":["集市","Market"],"food_truck":["餐车","Food truck"],
	"lookout":["观景台","Lookout"],"bus_stop":["公交站","Bus stop"]}
const FADE_SECONDS:=0.16
func _init()->void:set_meta("owns_interaction_feedback",true)
const POST_OFFICE_HUB_COLOR:=Color("2c8f93")
const POST_OFFICE_HUB_INK:=Color("f8efd9")
const POST_LABEL_SIZE:=23
const POST_LABEL_TEAL:=Color("246f76")
const PET_REGIONS=[
	["Paw","dog",Rect2(350,645,115,115)],
	["FountainDog","dog",Rect2(958,462,160,155)],
	["BookCat","cat",Rect2(530,622,55,88)]]
func install_pet_regions()->void:
	for entry in PET_REGIONS:
		var button:=Button.new()
		button.name="Pet_"+str(entry[0]);button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		button.tooltip_text=""
		for state:String in ["normal","hover","pressed","focus"]:button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		add_child(button)
		var landmark:String={"FountainDog":"statue","BookCat":"bookstore"}.get(entry[0],"")
		if not landmark.is_empty():
			button.mouse_entered.connect(func():_sync_pointer_hover(get_viewport().get_mouse_position()))
			button.mouse_exited.connect(func():_sync_pointer_hover(get_viewport().get_mouse_position()))
		button.pressed.connect(func():
			var host:=_host()
			if host!=null and not host.busy:host.sound.play(str(entry[1])))
	_layout_pets()
	resized.connect(_layout_pets)
func _layout_pets()->void:
	var art:=map_texture()
	var ratio:=minf(size.x/art.get_width(),size.y/art.get_height())
	var origin:=(size-art.get_size()*ratio)*.5
	for entry in PET_REGIONS:
		var button:Control=get_node("Pet_"+str(entry[0]))
		button.position=origin+(entry[2].position-SOURCE_REGION.position)*ratio
		button.size=entry[2].size*ratio
static func hotspot_entries()->Array:
	var entries:=SOURCE_HOTSPOTS.duplicate(true)
	for entry in entries:entry[1].position-=SOURCE_REGION.position
	return entries

var _focused_destination:Button
var _hovered_destination:Button
var _pressed_destination:Button
var _keyboard_navigation:=false
var _last_pointer_position:=Vector2.INF
var spread_mail:=false
var _caption:Label
var _name_hit:Button
var _name_at_press:Button
var _postal_hit:Button
var _caption_alpha:=0.0
var _caption_target:Button
var _sources:Array[String]=[]
var _source_index:=0
var _source_label:Label
var _source_button:Button
var _source_title:String

# Long passages use the same page turn as witness accounts. Measure the live
# typeface and keep the full text available without reducing the reading size.
static func source_pages(sources:Array[String],label:Label,max_lines:int=2)->Array[String]:
	var pages:Array[String]=[]
	for source in sources:
		var rest:=source
		label.text=rest
		while label.get_line_count()>max_lines:
			var low:=1
			var high:=rest.length()
			while low<high:
				var pivot:=(low+high+1)>>1
				label.text=rest.left(pivot)
				if label.get_line_count()<=max_lines:low=pivot
				else:high=pivot-1
			var cut:=low
			for i in range(low-1,low/2,-1):
				if rest[i] in "。！？；，.?!,; ":
					cut=i+1
					break
			pages.append(rest.left(cut).strip_edges())
			rest=rest.substr(cut).strip_edges()
			label.text=rest
		if not rest.is_empty():pages.append(rest)
	return pages

# Keep the recorded words intact for bookmarks and language changes.
# Narrow an uneven pair of lines towards the shortest two-line measure.
static func layout_source(label:Label,words:String,paged:bool)->void:
	var width:=1211.0 if paged else 1460.0
	label.text=words
	label.size=Vector2(width,98)
	var right:=width
	if label.get_line_count()==2 and not "\n" in words:
		var left:=width*.5
		for probe in 5:
			var test:=ceilf((left+right)*.5)
			label.size.x=test
			if label.get_line_count()>2:left=test
			else:right=test
	# A narrow trial can briefly require three lines. Resolve wrapping
	# at the chosen width before resetting the height of the actual leaf.
	label.size.x=right
	label.get_line_count()
	label.size.y=98
	label.position.x=24+floorf((width-right)*.5)

func bind_sources(sources:Array[String],caption:Label,button:Button,title:String)->void:
	_sources=sources
	_source_label=caption
	_source_button=button
	_source_title=title
	_display_source()

func turn_source(direction:int)->void:
	if _sources.size()<2:return
	_source_index=posmod(_source_index+direction,_sources.size())
	_display_source()

func _display_source()->void:
	layout_source(_source_label,_sources[_source_index],true)
	preload("res://scripts/ui/navigation_mark.gd").caption(_source_button,"%s  %d / %d  ▶" % [_source_title,_source_index+1,_sources.size()])
	preload("res://scripts/ui/paper_ui.gd").fit_action(_source_button,21)
	_source_button.accessibility_name=_source_button.tooltip_text+" · "+_source_button.text
const HOVER_GAP_GRACE:=0.16
var _press_amount:=0.0
var _pointer_in_gap:=false
var _pointer_gap_elapsed:=0.0
var points:Array[Vector2]=[]
var current_destination:=""
var current_index:=0
var target_index:=0
var _hub_phase:=0.0
var _hub_ring:Node2D
var _landmarks:Array[Button]=[]
var _departing:=false
var _label_widths:Dictionary={}
var _label_font:Font
var _post_style:StyleBoxFlat

func _label_width(value:String,pt:int)->float:
	var font:=_caption.get_theme_font("font")
	if font!=_label_font:
		_label_font=font
		_label_widths.clear()
	if not _label_widths.has(pt):_label_widths[pt]={}
	var at_size:Dictionary=_label_widths[pt]
	if not at_size.has(value):
		at_size[value]=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	return at_size[value]

func _notification(what:int)->void:
	if what==NOTIFICATION_THEME_CHANGED:
		_label_widths.clear()
		if is_node_ready():_refresh_layout.call_deferred()
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_pressed_destination=null
		_name_at_press=null
		_hovered_destination=null
		_pointer_in_gap=false
var route_progress:=0.0:
	set(value):route_progress=value;queue_redraw()

func _sync_pointer_hover(viewport_point:Vector2)->Button:
	if _departing:return null
	# Button enter/exit signals can arrive after the pointer has already crossed
	# into another building. Resolve against the current screen position so a
	# stale signal cannot restore the previous destination caption.
	var resolved:=_hotspot_at(viewport_point)
	if not is_instance_valid(resolved):
		# Let a slow hand get from a roof to its name. The narrow gap
		# keeps the name visible but is never itself a travel target.
		if is_instance_valid(_hovered_destination) and is_instance_valid(_name_hit) and _name_hit.visible:
			var point:=get_global_transform_with_canvas().affine_inverse()*viewport_point
			var strip:=_name_hit.get_rect()
			var roof:=_hovered_destination.get_rect()
			var across:=point.x>=maxf(strip.position.x,roof.position.x) and point.x<minf(strip.end.x,roof.end.x)
			if across and point.y>=strip.end.y and point.y<roof.position.y:
				_pointer_in_gap=false
				return null
		# Keep a valid target through a very short empty strip between hit areas.
		# The process loop clears it after the grace window if the pointer really
		# left the map, while a new landmark immediately replaces it.
		if not _pointer_in_gap:
			_pointer_in_gap=is_instance_valid(_hovered_destination)
			_pointer_gap_elapsed=0.0
		_keyboard_navigation=false
		return null
	_pointer_in_gap=false
	_pointer_gap_elapsed=0.0
	var changed:=_keyboard_navigation or resolved!=_hovered_destination or resolved!=_caption_target
	_hovered_destination=resolved
	_last_pointer_position=viewport_point
	_keyboard_navigation=false
	if changed:_show_destination(resolved)
	return resolved

# This runs only after the host accepts a trip. Keep the chosen name and
# pin together until the street replaces the paper, even on a cold arrival.
func mark_departure(place:String)->void:
	var stop:=get_node_or_null("Map_"+place) as Button
	if _departing or not is_instance_valid(stop):return
	_departing=true
	_name_at_press=null
	_keyboard_navigation=false
	_pointer_in_gap=false
	_hovered_destination=null
	_pressed_destination=null
	_press_amount=0.0
	_caption.add_theme_color_override("font_color",POST_OFFICE_HUB_INK)
	_caption_target=stop
	_caption_alpha=1.0
	_update_caption()
	queue_redraw()
	set_process_input(false)
	set_process(false)

func _show_destination(destination:Button)->void:
	if _departing:return
	# Names and pins are input feedback, not tooltips. Resolve them in the same
	# event as the pointer/focus change; movement must not keep resetting a dwell.
	_caption_target=destination
	_caption_alpha=1.0 if is_instance_valid(destination) else 0.0
	_update_caption()
	queue_redraw()

func _refresh_layout()->void:
	if not is_inside_tree():return
	if is_instance_valid(_postal_hit):_hub_ring.position=_post_center()
	_update_caption()
	queue_redraw()

func _update_caption()->void:
	if not is_inside_tree() or not is_instance_valid(_caption):return
	if is_instance_valid(_caption_target):
		var destination:=str(_caption_target.name).trim_prefix("Map_")
		var names:Array=DESTINATION_NAMES.get(destination,[destination,destination])
		var host:=_host()
		_caption.text=host._tr(names[0],names[1]) if host!=null else str(names[0])
	# The post office already has a permanent printed label.
	if is_instance_valid(_caption_target) and _caption_target.name==&"Map_post_office":_caption_alpha=0.0
	_caption.modulate.a=_caption_alpha
	_layout_caption()
	if is_instance_valid(_name_hit):
		_name_hit.visible=is_instance_valid(_caption_target) and _caption_target==_hovered_destination and not _keyboard_navigation and _caption_alpha>.1
		_name_hit.position=_caption.position
		_name_hit.size=_caption.size
	if is_instance_valid(_postal_hit):
		var badge:=_post_badge()
		_postal_hit.position=badge.position
		_postal_hit.size=badge.size

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	# The pulse is the only continuous animation on a resting map.
	# Retain its arc separately instead of rebuilding the entire scroll.
	_hub_ring=Node2D.new()
	_hub_ring.name="PostalRing"
	_hub_ring.modulate.a=.24
	_hub_ring.draw.connect(_draw_ring)
	_hub_ring.hide()
	add_child(_hub_ring)
	_caption=Label.new();_caption.name="MapDestinationCaption"
	_caption.mouse_filter=Control.MOUSE_FILTER_IGNORE;_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;_caption.autowrap_mode=TextServer.AUTOWRAP_OFF
	_caption.add_theme_font_size_override("font_size",28);_caption.add_theme_color_override("font_color",Color("554531"))
	_caption.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	add_child(_caption);_caption.size=Vector2(168,40)
	resized.connect(_refresh_layout);_layout_caption()
	_caption.modulate.a=0.0
	set_meta("post_office_hub_marker",true)
	get_viewport().gui_focus_changed.connect(_map_focus_changed)
	_focus_destination.call_deferred()
func _layout_caption()->void:
	if not is_instance_valid(_caption):return
	var text_width:=_label_width(_caption.text,_caption.get_theme_font_size("font_size"))
	_caption.size=Vector2(clampf(ceilf(text_width)+36.0,132.0,340.0),40)
	var selected:=_caption_target
	if is_instance_valid(selected):
		var anchor:=selected.get_rect().get_center()
		var x:=anchor.x-_caption.size.x*.5
		var y:=selected.position.y-_caption.size.y-12.0
		# Use the neighbouring roofs on this print, not screen coordinates.
		# Both the loose letter and the spread use this same clickable strip.
		match selected.name:
			&"Map_lookout":y=maxf(y,$Map_residential.get_rect().end.y+4.0)
			&"Map_bus_stop":y=maxf(y,$Map_food_truck.get_rect().end.y+4.0)
			&"Map_food_truck":y=maxf(y,$Map_grocery.get_rect().end.y+4.0)
			&"Map_chess_stall":x=minf(x,$Map_post_office.position.x-_caption.size.x-5.0)
			&"Map_tarot_shop":x=minf(x,$Map_record_store.position.x-_caption.size.x-5.0)
			&"Map_bookstore":y=selected.position.y-_caption.size.y-5.0
			&"Map_statue":
				# Below the clock tower but above the fountain dog's eyes.
				y=selected.position.y-_caption.size.y*.6
		_caption.position=Vector2(clampf(x,10,size.x-_caption.size.x-10),clampf(y+2.0*_press_amount,8,size.y-_caption.size.y-8))
	else:_caption.position=Vector2((size.x-_caption.size.x)*.5,42)

func _focus_destination()->void:
	# The host adds the hit regions after this map enters the tree.
	if not is_inside_tree():return
	var preferred:String="Map_"+current_destination
	var first:Button
	for child in get_children():
		if child is Button and str(child.name).begins_with("Map_"):
			# Frontmost building wins on overlapping corners, just as in GUI picking.
			_landmarks.push_front(child)
			child.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
			child.mouse_entered.connect(func():_sync_pointer_hover(get_viewport().get_mouse_position()))
			child.mouse_exited.connect(func():_sync_pointer_hover(get_viewport().get_mouse_position()))
			child.button_down.connect(func():_pressed_destination=child;_show_destination(child))
			child.button_up.connect(func():_pressed_destination=null;queue_redraw())
			if first==null:first=child
			if str(child.name)==preferred:_focused_destination=child
	_name_hit=_label_hit("DestinationNameHit")
	# A drag across roofs can move this same button. Never forward the
	# release to a different stop than the one whose name was pressed.
	_name_hit.button_down.connect(func():_name_at_press=_caption_target)
	_name_hit.pressed.connect(func():
		if not _departing and is_instance_valid(_name_at_press) and _name_at_press==_caption_target:
			_name_at_press.pressed.emit()
		_name_at_press=null)
	_postal_hit=_label_hit("PostalBadgeHit")
	_postal_hit.pressed.connect(get_node("Map_post_office").pressed.emit)
	_hub_ring.show()
	_refresh_layout()
	if is_instance_valid(_focused_destination):_focused_destination.grab_focus()
	elif first!=null:first.grab_focus()
func _label_hit(node_name:String)->Button:
	var button:=Button.new()
	button.name=node_name
	button.focus_mode=Control.FOCUS_NONE
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	button.flat=true
	for state:String in ["normal","hover","pressed","focus"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	add_child(button)
	return button

func _host()->Node:
	var node:=get_parent()
	while node!=null and not node.has_method("_tr"):node=node.get_parent()
	return node
func _map_focus_changed(control:Control)->void:
	if _departing:return
	_focused_destination=control if control is Button and control.get_parent()==self and str(control.name).begins_with("Map_") else null
	if _keyboard_navigation:_show_destination(_focused_destination)
	queue_redraw()

func _hotspot_at(viewport_point:Vector2)->Button:
	var local_point:=get_global_transform_with_canvas().affine_inverse()*viewport_point
	if is_instance_valid(_postal_hit) and _postal_hit.get_rect().has_point(local_point):
		return get_node_or_null("Map_post_office") as Button
	if is_instance_valid(_name_hit) and _name_hit.visible and _name_hit.get_rect().has_point(local_point):
		return _caption_target
	# Mouse-enter signals are not reliable when the pointer crosses a transparent
	# map button at a scaled window size. Resolve against the same source-space
	# rectangles used to build the buttons, so the caption can never keep the
	# previous building while the pointer is already over another one.
	# Prefer the actual laid-out controls: this includes the map's letterbox
	# offset and any canvas scaling without another round of coordinate math.
	if not _landmarks.is_empty():
		# The animal still responds to taps. A held letter goes to its site.
		if has_node("Pet_FountainDog") and $Pet_FountainDog.get_rect().has_point(local_point):
			return $Map_statue
		for button in _landmarks:
			if button.get_rect().has_point(local_point):return button
		return null
	# During setup the split-mail overlay asks before deferred focus runs.
	var art:=map_texture()
	if art==null:return null
	var ratio:=minf(size.x/art.get_width(),size.y/art.get_height())
	var origin:=(size-art.get_size()*ratio)*.5
	for entry:Array in hotspot_entries():
		var area:Rect2=Rect2(origin+entry[1].position*ratio,entry[1].size*ratio)
		if area.has_point(local_point):return get_node_or_null("Map_"+str(entry[0])) as Button
	return null

func _input(event:InputEvent)->void:
	if not is_visible_in_tree():return
	if _sources.size()>1 and (event is InputEventMouseButton or event is InputEventKey):
		var step:=preload("res://scripts/ui/paper_ui.gd").paper_step(event,_source_label.get_parent())
		if step!=0:
			var trail:=get_parent().get_node_or_null("LetterTrail")
			if trail and trail.held:return
			get_viewport().set_input_as_handled()
			if event is InputEventMouseButton and (_source_index+step<0 or _source_index+step>=_sources.size()):return
			turn_source(step)
			_host().sound.play("paper")
			return
	# Focus can also change programmatically or on a mouse press. Only an
	# actual navigation event replaces the pointer's current target.
	if event is InputEventKey and event.pressed and event.keycode in [KEY_TAB,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		_keyboard_navigation=true
		_show_destination(_focused_destination)
	elif event is InputEventMouseMotion:
		# Keep the hover reference while keyboard navigation is active: movement
		# within that same building must restore it without another mouse_entered.
		if event.position!=_last_pointer_position:
			_last_pointer_position=event.position
			_sync_pointer_hover(event.position)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		_keyboard_navigation=false
		if event.canceled or (not event.pressed and is_instance_valid(_pressed_destination) and not is_instance_valid(_hotspot_at(event.position))):
			# Releasing off the landmark explicitly cancels that click.
			_pressed_destination=null
			_hovered_destination=null
			_pointer_in_gap=false
		queue_redraw()
func _process(delta:float)->void:
	_hub_phase=fmod(_hub_phase+delta,TAU)
	var pulse:=.5+.5*sin(_hub_phase)
	_hub_ring.scale=Vector2.ONE*(1.0+.125*pulse)
	_hub_ring.modulate.a=.18+.12*pulse
	if _pointer_in_gap and is_instance_valid(_hovered_destination):
		_pointer_gap_elapsed+=delta
		if _pointer_gap_elapsed>=HOVER_GAP_GRACE:
			_hovered_destination=null
			_pointer_in_gap=false
			queue_redraw()
	var selected:Button=_pressed_destination if is_instance_valid(_pressed_destination) else (_focused_destination if _keyboard_navigation else _hovered_destination)
	var old_press:=_press_amount
	_press_amount=move_toward(_press_amount,1.0 if is_instance_valid(_pressed_destination) else 0.0,delta/.08)
	if is_instance_valid(selected):
		if selected!=_caption_target:
			_show_destination(selected)
			return
		if _press_amount==old_press:return
	elif is_instance_valid(_caption_target):
		_caption_alpha=move_toward(_caption_alpha,0.0,delta/FADE_SECONDS)
		if _caption_alpha<=0.0:_caption_target=null
	else:return
	_update_caption()
	queue_redraw()

func _draw()->void:
	var art:=map_texture()
	if art!=null:
		var ratio:=minf(size.x/art.get_width(),size.y/art.get_height())
		preload("res://scripts/ui/paper_presentation.gd").draw_map_sheet(self, art, Rect2((size-art.get_size()*ratio)*0.5,art.get_size()*ratio))
	_draw_post_office_hub_marker()
	var here:=get_node_or_null("Map_"+current_destination) as Control
	if here!=null:
		var pin:=here.position+Vector2(here.size.x*.5,here.size.y-5)
		draw_circle(pin,8,Color("f6ecd4"));draw_circle(pin,4.5,Color("8c604c"))
	# Hit regions include comfortable navigational margins. A map pin points
	# into the destination without pretending those margins are its roofline.
	var destination:=_focused_destination if _keyboard_navigation else _caption_target
	if is_instance_valid(destination):
		var opacity:=1.0 if _keyboard_navigation else _caption_alpha
		if destination.name==&"Map_post_office":
			if _departing or _keyboard_navigation or _pressed_destination==destination:
				var hub:=_post_center()
				draw_circle(hub,10.0,Color("ad7652"),true,-1,true)
				draw_circle(hub,6.0,POST_OFFICE_HUB_INK,true,-1,true)
		elif opacity>0:
			var tip:Vector2=destination.get_rect().get_center()
			if destination.name in [&"Map_bus_stop",&"Map_lookout"]:tip.y+=destination.size.y*.15
			var cap:=tip-Vector2(0,14.0-2.0*_press_amount)
			if _departing:draw_circle(cap,11,Color("246568"),true,-1,true)
			var ink:=Color(Color.WHITE,opacity)
			draw_colored_polygon(PackedVector2Array([cap-Vector2(6,0),cap+Vector2(6,0),tip]),ink)
			draw_circle(cap,8,ink,true,-1,true)
	if is_instance_valid(_caption) and _caption_alpha>0.0:
		var p:=_caption.position;var w:=_caption.size.x;var h:=_caption.size.y
		var edge:=PackedVector2Array([p+Vector2(2,2),p+Vector2(w*.34,0),p+Vector2(w*.69,2),p+Vector2(w-1,1),p+Vector2(w,h*.51),p+Vector2(w-3,h-1),p+Vector2(w*.64,h+1),p+Vector2(w*.3,h-1),p+Vector2(0,h),p+Vector2(1,h*.47)])
		draw_colored_polygon(edge,Color("246568") if _departing else Color(0.93,0.86,0.74,_caption_alpha))
		edge.append(edge[0]);draw_polyline(edge,Color(0.69,0.56,0.38,.5*_caption_alpha),1.0,true)

func _post_center()->Vector2:
	var post:=get_node("Map_post_office") as Control
	var center:=post.position+post.size*Vector2(.78,.22)
	# The 34 px badge and the ring share a centreline, below the fountain.
	center.y=maxf(center.y,$Map_statue.get_rect().end.y+21.0)
	return center

func _draw_ring()->void:
	_hub_ring.draw_arc(Vector2.ZERO,16,0.0,TAU,32,POST_OFFICE_HUB_COLOR,2.0,true)

func _post_badge()->Rect2:
	var center:=_post_center()
	var host:=_host()
	var label:String=host._tr("邮局","Post office") if host!=null else "邮局"
	var width:=_label_width(label,POST_LABEL_SIZE)
	return Rect2(center.x+18,center.y-17.0,maxf(92.0,width+22.0),34)

func _draw_post_office_hub_marker()->void:
	var post:=get_node_or_null("Map_post_office") as Control
	if not is_instance_valid(post):return
	var center:=_post_center()
	draw_circle(center,12.0,POST_OFFICE_HUB_COLOR)
	draw_circle(center,8.5,POST_OFFICE_HUB_INK)
	# The postal home is a permanent named landmark, distinct from hover labels.
	var envelope:=Rect2(center-Vector2(6.0,4.0),Vector2(12.0,8.0))
	draw_rect(envelope,POST_OFFICE_HUB_COLOR,false,1.5)
	draw_polyline(PackedVector2Array([envelope.position,center+Vector2(0,1),envelope.position+Vector2(12,0)]),POST_OFFICE_HUB_COLOR,1.5,true)
	var host:=_host()
	var label:String=host._tr("邮局","Post office") if host!=null else "邮局"
	var font:=_caption.get_theme_font("font")
	var text_width:=_label_width(label,POST_LABEL_SIZE)
	var badge:=_post_badge()
	if not _post_style:
		_post_style=StyleBoxFlat.new()
		_post_style.bg_color=POST_LABEL_TEAL
		_post_style.border_color=POST_OFFICE_HUB_INK
		_post_style.set_border_width_all(2);_post_style.set_corner_radius_all(10)
	draw_style_box(_post_style,badge)
	var baseline:=badge.position+Vector2((badge.size.x-text_width)*.5,(badge.size.y-font.get_height(POST_LABEL_SIZE))*.5+font.get_ascent(POST_LABEL_SIZE))
	draw_string(font,baseline,label,HORIZONTAL_ALIGNMENT_LEFT,-1,POST_LABEL_SIZE,POST_OFFICE_HUB_INK)

func has_post_office_hub_marker()->bool:
	return bool(get_meta("post_office_hub_marker",false))

func _active_destination()->Button:
	if _departing:return _caption_target
	if is_instance_valid(_pressed_destination):return _pressed_destination
	if _keyboard_navigation:return _focused_destination
	return _hovered_destination if is_instance_valid(_hovered_destination) else _focused_destination

func place_source_points(source_points:Array[Vector2]) -> void:
	var art:Texture2D=map_texture()
	if art==null:return
	var source_origin:Vector2=art.region.position if art is AtlasTexture else Vector2.ZERO
	var ratio:float=minf(size.x/art.get_width(),size.y/art.get_height())
	var origin:Vector2=(size-art.get_size()*ratio)*0.5
	points.clear()
	for point:Vector2 in source_points:points.append(origin+(point-source_origin)*ratio)
	queue_redraw()

static var _town_texture:Texture2D
const MAP_PATH := "res://assets/authoring/map_20261105/scroll_map_v2.png"
const Bitmap = preload("res://scripts/rebuild/authored_bitmap.gd")

static func prepare_map(host: Node) -> void:
	if _town_texture != null or not is_instance_valid(host) or not host.is_inside_tree():return
	Bitmap.prepare_image(MAP_PATH, false)
	while _town_texture == null and not Bitmap.ready_to_upload(MAP_PATH):
		await host.get_tree().process_frame
		# A static coroutine outlives a scene that closes during the decode.
		# Leave the pending image for the next owner instead of uploading here.
		if not is_instance_valid(host) or not host.is_inside_tree():return
	map_texture()

static func map_texture()->Texture2D:
	if _town_texture==null:
		var pixels:=Bitmap.take_image(MAP_PATH, false)
		if pixels != null and not pixels.is_empty():
			var atlas:=AtlasTexture.new()
			atlas.atlas=ImageTexture.create_from_image(pixels)
			atlas.region=SOURCE_REGION;atlas.filter_clip=true
			_town_texture=atlas
	return _town_texture

