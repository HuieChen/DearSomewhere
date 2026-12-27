extends Control
signal talk_requested
const Art=preload("res://scripts/rebuild/authored_dialogue_art.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
var courier:Control
var allowed:Callable
var locale:Callable
var foot:=Vector2(12260,817)
var character_id:="chef"
var actor_height:=350.0
var bubble:Control
var _story_cue:Button
var greeting:Label
var portrait:TextureRect
var ready_to_talk:=false
var shared_stop_x:=INF
var wants_bubble:=false
var conversation_requested := false
var _request_command := -1
var conversation_kind:="news"
var entering_shop := false
var _has_daily_stop := false
var _daily_stop := Vector2.ZERO
var _walk_distance := 0.0
var _foot_lift := 0.0
var _contact: KeeperContact

# Distance at which they notice Anne, lean in radians, time in and time out.
# Cici is quick to recognise her. Rae lingers; Theo lets the guitar follow.
const PASSING := {
	"community":Vector4(425,.030,.17,.29), "chef":Vector4(380,.023,.15,.32),
	"grocer":Vector4(365,.024,.19,.30), "resident":Vector4(360,.016,.27,.38),
	"lookout":Vector4(435,.023,.33,.48), "bookseller":Vector4(378,.018,.27,.40),
	"guitarist":Vector4(410,.032,.24,.42), "record_clerk":Vector4(365,.021,.15,.26),
	"TarotGuest":Vector4(396,.025,.25,.39)
}
var _familiar:=false
var _greeted:=false
var _lean_side:=0.0
var _lean_time:=0.0

# The completed talk and street-news records already survive a day change.
# A journal entry, a delivery to someone else or an unfinished talk is not a meeting.
static func familiar_faces(journey,actors:Dictionary,road:Node)->Dictionary:
	if not journey.active():return {}
	var known:Dictionary={}
	for story:Dictionary in journey.catalog.events:
		var progress:Dictionary=journey.state.events[story.id]
		for i in mini(int(progress.step),story.steps.size()):
			var step:Dictionary=story.steps[i]
			if step.kind!="talk" or not progress.choices.get(str(i),{}).get("heard",false):continue
			var id:Variant=actors.find_key(step.speaker)
			if id!=null:known[id]=true
	var news:Dictionary=journey.state.get("heard_town_news",{})
	for key:String in news:
		if not news[key]:continue
		var who:=key.get_slice("/",0)
		if actors.has(who):known[who]=true
	if known.is_empty():return {}
	# The bookshop owns the existing accessibility switch. Its desk cannot
	# change settings until this street has been left, so read once per road.
	if not road.has_meta("reduce_passing_motion"):
		var library:=preload("res://scripts/bookshop/profile.gd").new()
		road.set_meta("reduce_passing_motion",bool(library.data.settings.get("reduce",false)))
	return {} if road.get_meta("reduce_passing_motion") else known

# A low, two-tone patch of shade under the original soles. Keeping it on the
# picture makes it disappear with the shopkeeper, even during a close-up.
class KeeperContact extends Node2D:
	var radius:float
	func _draw()->void:
		draw_set_transform(Vector2.ZERO,0,Vector2(1,.165))
		draw_circle(Vector2.ZERO,radius,Color(.36,.23,.14,.12),true,-1,true)
		draw_circle(Vector2(0,-3),radius*.73,Color(.31,.20,.14,.10),true,-1,true)

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	portrait=preload("res://scripts/rebuild/authored_cast.gd").scene_figure(character_id)
	# People stay in front of the interaction cue, including the courier at z=2.
	portrait.z_index=1
	var actor_size:=portrait.texture.get_size()*actor_height/portrait.texture.get_height()
	UI.place(portrait,self,Rect2(foot-Vector2(actor_size.x*0.5,actor_height),actor_size))
	portrait.name="FoodTruckChef" if character_id=="chef" else character_id
	if has_meta("shop_keeper"):
		_contact=KeeperContact.new()
		_contact.name="KeeperContact"
		_contact.show_behind_parent=true
		_contact.radius=minf(actor_size.x*.39,actor_height*.21)
		_contact.position=Vector2(actor_size.x*.5,actor_height)
		portrait.add_child(_contact)
	var hit:=Button.new();hit.flat=true;hit.name="TalkToChef";hit.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","focus"]:hit.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	UI.place(hit,self,Rect2(foot-Vector2(actor_size.x*0.5,actor_height),actor_size))
	hit.pressed.connect(_approach)
	var cat:=TextureButton.new();cat.name="ChefCatBubble"
	cat.texture_normal=Art.texture("cat_bubble.png")
	cat.z_index=0
	cat.ignore_texture_size=true;cat.stretch_mode=TextureButton.STRETCH_SCALE
	cat.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	cat.accessibility_name=tr("Talk")
	cat.texture_click_mask=Art.bubble_mask
	cat.pressed.connect(_talk)
	cat.mouse_entered.connect(func():cat.self_modulate=Color(1.04,1.04,1.04))
	cat.mouse_exited.connect(func():cat.self_modulate=Color.WHITE)
	bubble=cat
	# Leave a lane above both silhouettes even when Anne walks past the keeper.
	var clearance:=maxf(actor_height,preload("res://scripts/rebuild/authored_cast.gd").COURIER_WORLD_HEIGHT)
	# Keep the tail above the chef's hat. The paper door tab is to the right.
	var cue_x := -28.0 if character_id=="chef" else actor_size.x*.18
	UI.place(bubble,self,Rect2(foot+Vector2(cue_x,-clearance-84.0),Vector2(104,68.8)))
	style_bubble(cat)
	greeting=UI.label(bubble,"...",Rect2(12,12,80,42),27,Color("4a3a32"));greeting.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;greeting.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	greeting.mouse_filter=Control.MOUSE_FILTER_IGNORE
	greeting.autowrap_mode=TextServer.AUTOWRAP_OFF
	greeting.clip_text=true
	greeting.size=Vector2(80,42)
	bubble.hide()

# The errand and the resident take turns owning the same street prompt.
static func style_bubble(cat:TextureButton)->void:
	var rim:=ShaderMaterial.new();rim.shader=preload("res://scripts/rebuild/cat_bubble_rim.gdshader")
	cat.material=rim
	var shadow:=TextureRect.new();shadow.texture=cat.texture_normal
	shadow.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;shadow.stretch_mode=TextureRect.STRETCH_SCALE
	shadow.modulate=Color(0.18,0.24,0.26,0.40);shadow.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shadow.show_behind_parent=true
	UI.place(shadow,cat,Rect2(3,4,104,68.8))

func set_daily_stop(new_foot:Vector2,kind:String,known:=false)->void:
	if entering_shop: return
	_familiar=known and PASSING.has(character_id) and kind!="delivery"
	if not _familiar or foot!=new_foot:_end_lean()
	_daily_stop = new_foot
	conversation_kind = kind
	greeting.text = "!" if kind == "delivery" else "…"
	# A close-up may hide this actor while the clock changes. Only spawn once.
	if not _has_daily_stop:
		_place_feet(_daily_stop, 0.0)
		_has_daily_stop = true

# The world owns the campaign button and frees it when the errand changes.
func share_story_cue(hit:Button)->void:
	_end_lean()
	_story_cue=hit
	hit.position=bubble.position
	bubble.hide()

func _place_feet(at: Vector2, lift: float) -> void:
	var offset := at - foot
	for child in get_children():
		if child is Control:
			child.position += offset
	if is_instance_valid(_story_cue):_story_cue.position=bubble.position
	portrait.position.y += _foot_lift - lift
	if _contact:_contact.position.y=actor_height+lift
	foot = at
	_foot_lift = lift

# Mingming has a single standing pose. A change of errand is not a walk
# through the market. Wait for both stops to clear the frame, even if the
# camera is between them. Keep the hit area and the speech cue with her.
func _try_change_grocer_stop() -> void:
	var canvas := get_global_transform_with_canvas()
	var frame := get_viewport_rect().grow(32.0)
	var bounds := portrait.get_rect().merge(bubble.get_rect().grow(6.0))
	if frame.intersects(canvas * bounds): return
	bounds.position += _daily_stop - foot
	if frame.intersects(canvas * bounds): return
	conversation_requested = false
	_place_feet(_daily_stop, 0.0)

func _walk_to_daily_stop(delta: float) -> void:
	var screen := get_viewport_rect()
	var inverse := get_global_transform_with_canvas().affine_inverse()
	var margin := portrait.size.x * .5 + 80.0
	var left := (inverse * screen.position).x - margin
	var right := (inverse * screen.end).x + margin
	# Only skip street that cannot be seen. Crossing the camera always takes steps.
	if maxf(foot.x, _daily_stop.x) < left or minf(foot.x, _daily_stop.x) > right:
		_place_feet(_daily_stop, 0.0)
		_walk_distance = 0.0
		return
	var start := foot
	if foot.x < left or foot.x > right:
		var edge := clampf(foot.x, left, right)
		start = foot.lerp(_daily_stop, (edge - foot.x) / (_daily_stop.x - foot.x))
	var next := start.move_toward(_daily_stop, 390.0 * delta)
	_walk_distance += start.distance_to(next)
	var stride := absf(sin(_walk_distance * PI / 48.0))
	var lift := 3.0 * stride * minf(1.0, next.distance_to(_daily_stop) / 24.0)
	_place_feet(next, lift)
	if next == _daily_stop: _walk_distance = 0.0

func available()->bool:
	return is_instance_valid(courier) and not entering_shop and Art.painted(portrait) and (not allowed.is_valid() or allowed.call())

func _in_talking_range()->bool:
	return absf(courier.foot.x-foot.x)<290.0 or absf(courier.foot.x-shared_stop_x)<420.0

func _end_lean()->void:
	if _lean_side==0.0:return
	_lean_side=0.0
	RenderingServer.canvas_item_set_transform(portrait.get_canvas_item(),portrait.get_transform())
	if _contact:_contact.rotation=0.0

func _pass_by(delta:float,free:bool)->void:
	if not _familiar or (_greeted and _lean_side==0.0):return
	if not free or foot!=_daily_stop or conversation_requested or is_instance_valid(_story_cue) or not courier.is_visible_in_tree() or not courier.manual_enabled:
		_end_lean()
		return
	var road:=get_parent().get_parent()
	if road.photo_composition_active or road._entering:
		_end_lean()
		return
	var motion:Vector4=PASSING[character_id]
	if _lean_side==0.0:
		var dx:float=courier.foot.x-foot.x
		# A map arrival, a pause beside someone or walking away never starts a greeting.
		if absf(dx)>motion.x or absf(dx)<198 or signf(dx)*courier.velocity.x>=-8:return
		if not get_viewport_rect().has_point(get_global_transform_with_canvas()*(foot-Vector2(0,actor_height*.8))):return
		_greeted=true
		_lean_side=signf(dx)
		_lean_time=0.0
	_lean_time+=delta
	var release:=motion.z+.08
	if _lean_time>=release+motion.w:
		_end_lean()
		return
	var amount:=smoothstep(0.0,motion.z,_lean_time)-smoothstep(release,release+motion.w,_lean_time)
	var angle:=_lean_side*motion.y*amount
	# Move the paint only. StreetSpeech reads the Control transform for its
	# bubble and hit layout, both of which must remain perfectly stationary.
	var pivot:=portrait.size*Vector2(.5,1)
	var pose:=Transform2D(angle,pivot-pivot.rotated(angle))
	RenderingServer.canvas_item_set_transform(portrait.get_canvas_item(),portrait.get_transform()*pose)
	if _contact:_contact.rotation=-angle

func _process(delta:float)->void:
	var present := not entering_shop and Art.painted(portrait)
	var can_interact: bool = is_instance_valid(courier) and (not allowed.is_valid() or allowed.call())
	if conversation_requested and (not present or not can_interact or courier._command!=_request_command):
		conversation_requested=false
	if present and can_interact and _has_daily_stop and foot != _daily_stop:
		if character_id == "grocer":
			_try_change_grocer_stop()
		else:
			_walk_to_daily_stop(delta)
	_pass_by(delta,present and can_interact)
	ready_to_talk=present and can_interact and _in_talking_range()
	if conversation_requested and not courier.walking and not ready_to_talk:conversation_requested=false
	var hit:=get_node("TalkToChef") as Button
	hit.visible=present and can_interact
	wants_bubble=false
	if not is_instance_valid(portrait) or not is_instance_valid(courier):
		bubble.hide()
		return
	hit.position=portrait.position
	# An open shop still needs its invitation after the resident's news is read.
	wants_bubble = ready_to_talk and not is_instance_valid(_story_cue) and (conversation_requested or has_meta("shop_keeper") or not conversation_kind.is_empty())
	if not wants_bubble:bubble.hide()
	portrait.modulate=courier.modulate
	if _contact:_contact.self_modulate.a=portrait.self_modulate.a
# The escort moved only the painted portrait, never the street anchor.
# Reset it behind the doorway fade so Anne can speak to the cook next time.
func return_to_hatch()->void:
	if not entering_shop:return
	entering_shop=false
	portrait.position=foot-Vector2(portrait.size.x*.5,portrait.size.y+_foot_lift)
	portrait.self_modulate.a=1.0
	portrait.show()
	get_node("TalkToChef").show()
	if _contact:_contact.position.y=actor_height

func enter_door(door: Vector2, arrived: Callable) -> void:
	_end_lean()
	entering_shop = true
	conversation_requested=false
	if is_instance_valid(_story_cue):_story_cue.hide()
	ready_to_talk = false
	bubble.hide()
	get_node("TalkToChef").hide()
	var origin := portrait.position
	var destination := door - Vector2(portrait.size.x * .5, portrait.size.y)
	var distance := origin.distance_to(destination)
	var steps := maxf(1.0, distance / 45.0)
	var move := func(progress: float):
		var lift := absf(sin(progress * steps * TAU)) * sin(progress * PI) * 3.0
		portrait.position = origin.lerp(destination, progress) - Vector2(0, lift)
		if _contact:_contact.position.y=actor_height+lift+_foot_lift*(1.0-progress)
	var walk := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	walk.tween_method(move, 0.0, 1.0, clampf(distance / 340.0, .46, 1.15))
	walk.tween_property(portrait, "position", destination + Vector2(0, -6), .22)
	walk.parallel().tween_property(portrait, "self_modulate:a", 0.0, .22)
	walk.tween_callback(func():
		portrait.hide()
		arrived.call())

func _approach()->void:
	if not available():return
	_end_lean()
	if is_instance_valid(_story_cue) and _story_cue.is_visible_in_tree():
		courier.cancel()
		_story_cue.pressed.emit()
		return
	conversation_requested = true
	if not ready_to_talk:
		courier.walk_to(foot - Vector2(160, 0))
	_request_command=courier._command
func _talk()->void:
	if not available() or not bubble.is_visible_in_tree():return
	if not _in_talking_range():return
	_end_lean()
	conversation_requested = false
	courier.cancel();bubble.hide();talk_requested.emit()
func _unhandled_key_input(event:InputEvent)->void:
	if is_instance_valid(bubble) and bubble.is_visible_in_tree() and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E:
		get_viewport().set_input_as_handled();_talk()
