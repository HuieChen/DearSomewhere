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
var greeting:Label
var portrait:TextureRect
var ready_to_talk:=false
var conversation_requested := false
var conversation_kind:="news"
var entering_shop := false
func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	portrait=preload("res://scripts/rebuild/authored_cast.gd").scene_figure(character_id)
	# People stay in front of the interaction cue, including the courier at z=2.
	portrait.z_index=1
	var actor_size:=portrait.texture.get_size()*actor_height/portrait.texture.get_height()
	UI.place(portrait,self,Rect2(foot-Vector2(actor_size.x*0.5,actor_height),actor_size))
	portrait.name="FoodTruckChef" if character_id=="chef" else character_id
	var hit:=Button.new();hit.flat=true;hit.name="TalkToChef";hit.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","focus"]:hit.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	UI.place(hit,self,Rect2(foot-Vector2(actor_size.x*0.5,actor_height),actor_size))
	hit.pressed.connect(_approach)
	var cat:=TextureButton.new();cat.name="ChefCatBubble"
	cat.texture_normal=Art.texture("cat_bubble.png")
	var rim:=ShaderMaterial.new();rim.shader=preload("res://scripts/rebuild/cat_bubble_rim.gdshader")
	cat.material=rim
	cat.z_index=0
	cat.ignore_texture_size=true;cat.stretch_mode=TextureButton.STRETCH_SCALE
	cat.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	cat.accessibility_name=tr("Talk")
	var hit_mask:=BitMap.new();hit_mask.create_from_image_alpha(cat.texture_normal.get_image(),0.1)
	cat.texture_click_mask=hit_mask
	cat.pressed.connect(_talk)
	cat.mouse_entered.connect(func():cat.self_modulate=Color(1.04,1.04,1.04))
	cat.mouse_exited.connect(func():cat.self_modulate=Color.WHITE)
	bubble=cat
	UI.place(bubble,self,Rect2(foot+Vector2(actor_size.x*0.5+12,-actor_height+18),Vector2(104,68.8)))
	var shadow:=TextureRect.new();shadow.texture=cat.texture_normal
	shadow.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;shadow.stretch_mode=TextureRect.STRETCH_SCALE
	shadow.modulate=Color(0.18,0.24,0.26,0.40);shadow.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shadow.show_behind_parent=true
	UI.place(shadow,bubble,Rect2(3,4,104,68.8))
	greeting=UI.label(bubble,"...",Rect2(12,12,80,42),27,Color("4a3a32"));greeting.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;greeting.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	greeting.mouse_filter=Control.MOUSE_FILTER_IGNORE
	greeting.autowrap_mode=TextServer.AUTOWRAP_OFF
	greeting.clip_text=true
	greeting.size=Vector2(80,42)
	bubble.hide()
func set_daily_stop(new_foot:Vector2,kind:String)->void:
	if entering_shop: return
	var offset:=new_foot-foot
	if offset!=Vector2.ZERO:
		for child in get_children():
			if child is Control:child.position+=offset
	foot=new_foot
	conversation_kind=kind
	greeting.text="!" if kind=="delivery" else "…"
func _process(_delta:float)->void:
	if not is_instance_valid(courier):return
	ready_to_talk=not entering_shop and is_visible_in_tree() and (not allowed.is_valid() or allowed.call()) and absf(courier.foot.x-foot.x)<290.0
	# An open shop still needs its invitation after the resident's news is read.
	bubble.visible = ready_to_talk and (conversation_requested or has_meta("shop_keeper") or not conversation_kind.is_empty())
	portrait.modulate=courier.modulate
func enter_door(door: Vector2, arrived: Callable) -> void:
	entering_shop = true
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
	var walk := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	walk.tween_method(move, 0.0, 1.0, clampf(distance / 340.0, .46, 1.15))
	walk.tween_property(portrait, "position", destination + Vector2(0, -6), .22)
	walk.parallel().tween_property(portrait, "self_modulate:a", 0.0, .22)
	walk.tween_callback(func():
		portrait.hide()
		arrived.call())

func _approach()->void:
	if entering_shop:return
	if allowed.is_valid() and not allowed.call():return
	conversation_requested = true
	if not ready_to_talk:
		courier.walk_to(foot - Vector2(160, 0))
func _talk()->void:
	if allowed.is_valid() and not allowed.call():return
	if absf(courier.foot.x-foot.x)>300:return
	conversation_requested = false
	courier.cancel();bubble.hide();talk_requested.emit()
func _unhandled_key_input(event:InputEvent)->void:
	if is_instance_valid(bubble) and bubble.is_visible_in_tree() and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E:
		get_viewport().set_input_as_handled();_talk()
