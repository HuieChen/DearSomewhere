extends Control
## The board camera projects the live board bodies. Only the knife's actual
## intersection with a body can ask the shared cutting model for a split.
const Art = preload("res://modules/restaurant/assets/truck_art.gd")
const Plate = preload("res://modules/restaurant/ui/plating_canvas.gd")
const Cutting = preload("res://modules/restaurant/domain/cutting_material.gd")
# Measured on the intact 181 x 150 authored knife. The heel, not tip, follows the hand.
const EDGE_HEEL := Vector2(79,101)
const EDGE_TIP := Vector2(178,8)
const KNIFE_SCALE := 1.9
const Board = "res://modules/restaurant/assets/board_above.png"
const CENTER := Vector2(793,445)
const REST := Vector2(1451,461)
const ZOOM := 3.08
var game: Node
var english: bool
var backdrop: Texture2D
var knife: Texture2D
var faces := {}
var hint: Label
var _hand := Node2D.new()
var _blade := REST
var _origin := Vector2.INF
var _armed := false
var _stroke := false
var _guide := PackedVector2Array()
var _bounce := 0.0
var _contact_time := .14
var _cut_resistance := .3
var _lift := 0.0
var _angle := -.76
var _travel_angle := -.49
var _tip_for := 0.0
var _transition: Tween
var _heat_shown := ""

func _ready() -> void:
	name = "BoardCloseup"
	hide()
	size = Vector2(1600,900)
	pivot_offset = CENTER
	clip_contents = true
	english = game.context.get("locale","zh") == "en"
	knife = Art.texture("knife")
	add_child(_hand)
	_hand.draw.connect(_paint_knife)
	var back:Button = game._dock_button(self,"Back to counter" if english else "回到台面",leave,194,29)
	back.name = "BoardBack"
	back.position = Vector2(43,44)
	var stock:Button = game._dock_button(self,"Ingredients" if english else "取食材",_stock,194)
	stock.name = "BoardStock"
	stock.position = Vector2(43,111)
	hint = game.truck_room.object_caption(self,"",Rect2(390,805,806,58),28)
	set_process(false)

func _stock() -> void:
	if is_instance_valid(game.service):
		game.service.shop()
		return
	stop_gesture()
	game._board_stock = true
	game._show_pantry()

func enter() -> void:
	if visible or game.modal.visible: return
	if not backdrop:
		if FileAccess.file_exists(Board):
			var pixels := Image.new()
			if pixels.load_png_from_buffer(FileAccess.get_file_as_bytes(Board)) == OK:
				backdrop = ImageTexture.create_from_image(pixels)
		else:
			backdrop = load(Board)
	if not backdrop: return
	game.world.set_controls_enabled(false,true)
	game.world.set_meta("closeup_live",true)
	show()
	set_process(true)
	_tip_for = 0
	_heat_shown = ""
	_process(0)
	if not visible: return
	scale = Vector2.ONE*1.024
	_transition = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_transition.tween_property(self,"scale",Vector2.ONE,.18)

func stop_gesture() -> void:
	_stroke = false
	_origin = Vector2.INF
	_guide.clear()
	_armed = false
	_hand.queue_redraw()

func leave() -> void:
	if not visible: return
	stop_gesture()
	if _transition: _transition.kill()
	hide()
	set_process(false)
	_blade = REST
	_bounce = 0
	_lift = 0
	_angle = -.76
	for record in faces.values():
		record.art.queue_free()
		record.shadow.queue_free()
	faces.clear()
	game.world.set_meta("closeup_live",false)
	game.world.set_controls_enabled(not game.modal.visible and not is_instance_valid(game.service))
	game._next_step()

func _notification(what:int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and visible: stop_gesture()

func note(zh:String,en:String) -> void:
	hint.text = en if english else zh
	_tip_for = 1.65

func project(p:Vector2) -> Vector2:
	return CENTER + (p-game.world.cutting_board.rect().get_center())*ZOOM

func unproject(p:Vector2) -> Vector2:
	return game.world.to_global(game.world.cutting_board.rect().get_center()+(p-CENTER)/ZOOM)

func _process(dt:float) -> void:
	if game.world.truck_burner.charred or game.world.material_play.power_out:
		leave()
		return
	# The pan still cooks while the player slices. Keep its live setting
	# on the existing view switch instead of covering the board with a HUD.
	var heat:String = game.session.heat_level if game.session.heating else "off"
	if heat != _heat_shown:
		_heat_shown = heat
		var swap:Button = get_node("SwapView")
		var labels := {"low":"Pan · Low","medium":"Pan · Med","high":"Pan · High"} if english else {"low":"看锅 · 小火","medium":"看锅 · 中火","high":"看锅 · 大火"}
		swap.text = labels.get(heat,"Pan view" if english else "看锅里")
		swap.accessibility_name = swap.text
	var live := {}
	for body in game.world._foods.get_children():
		if not game.prep.available(body): continue
		var id:int = body.get_instance_id()
		var source:Node2D = body.get_node_or_null("FoodArt")
		if not source: continue
		live[id] = true
		if not faces.has(id):
			var art := Plate.copy_paint(source)
			# The original alpha preserves gaps between leaves and cut faces.
			var shadow := Plate.copy_paint(source)
			shadow.modulate = Color(.21,.105,.02,.21)
			add_child(shadow)
			move_child(shadow,0)
			add_child(art)
			faces[id] = {"art":art,"body":body,"shadow":shadow}
		var face:Node2D = faces[id].art
		face.transform = Transform2D(body.rotation,project(body.position))*source.transform
		face.scale *= ZOOM
		faces[id].shadow.transform = face.transform
		faces[id].shadow.position += Vector2(3,5+body.board_height)
		var poly: PackedVector2Array = body.get_meta("fragment_polygon")
		faces[id].outline = Transform2D(body.rotation,body.get_meta("thermal_shape",Vector2.ONE)*ZOOM,0.0,project(body.position))*poly
	for id in faces.keys():
		if not live.has(id):
			faces[id].art.queue_free()
			faces[id].shadow.queue_free()
			faces.erase(id)
	if _hand.get_index()!=get_child_count()-1: move_child(_hand,-1)
	_tip_for -= dt
	_bounce = maxf(0,_bounce-dt)
	var lifted := _armed or _bounce>0
	_lift = move_toward(_lift,1.0 if lifted else 0.0,dt*7.2)
	_angle = lerp_angle(_angle,_travel_angle if lifted else -.76,1-exp(-dt*22))
	if not lifted: _blade = _blade.lerp(REST,1-exp(-dt*25.0))
	if _tip_for<=0:
		if faces.is_empty():
			if is_instance_valid(game.service): hint.text = "Take more from the fridge or cupboard." if english else "可以再去冰箱或柜子拿一些。"
			else: hint.text = "Choose an ingredient to put on the board." if english else "点「取食材」，挑一样放上案板。"
		else:
			hint.text = "Swipe across the food to slice. Or send it whole." if english else "按住划过食材切开，也可以整份下锅。"
	_hand.queue_redraw()
	queue_redraw()

func _draw() -> void:
	if not backdrop: return
	var frame := backdrop.get_size()*maxf(size.x/backdrop.get_width(),size.y/backdrop.get_height())
	draw_texture_rect(backdrop,Rect2((size-frame)*.5,frame),false)

func cut_angle(travel:Vector2) -> float:
	var edge := travel.normalized()
	# Point away from the cook. Reversing the mouse must not turn the knife over.
	if edge.y>.001 or (absf(edge.y)<=.001 and edge.x>0):edge=-edge
	return wrapf(edge.angle()-(EDGE_TIP-EDGE_HEEL).angle(),-PI,PI)

func _paint_knife() -> void:
	if not knife:return
	var progress := 1.0-_bounce/maxf(.001,_contact_time)
	var press := sin(PI*clampf(progress,0,1)) if _bounce>0 else 0.0
	var rock := lerpf(.006,.028,_cut_resistance)*press
	# A rigid blade rocks down through the food; it never stretches or pivots on its tip.
	var at := _blade+Vector2(0,-6*_lift+3*press)
	_hand.draw_set_transform(at+Vector2(2,4+3*_lift),_angle+rock,Vector2.ONE*KNIFE_SCALE)
	_hand.draw_texture(knife,-EDGE_HEEL,Color(.25,.10,.02,.17))
	_hand.draw_set_transform(at,_angle+rock,Vector2.ONE*KNIFE_SCALE)
	_hand.draw_texture(knife,-EDGE_HEEL)
	_hand.draw_set_transform(Vector2.ZERO)

func _try_cut(p:Vector2) -> void:
	if not _origin.is_finite() or not _stroke: return
	var delta := p-_origin
	if delta.length() < 12: return
	_travel_angle = cut_angle(delta)
	var a := unproject(_origin)
	var b := unproject(p)
	var w = game.world
	_guide.clear()
	for record in faces.values():
		var body = record.body
		if not game.prep.available(body) or not w._board_cut_candidate(body): continue
		var line:PackedVector2Array = w._knife_chord(body,a-delta.normalized()*140,b+delta.normalized()*140)
		if line.is_empty(): continue
		var first := project(w.to_local(line[0]))
		var last := project(w.to_local(line[1]))
		if Geometry2D.get_closest_point_to_segment(p,first,last).distance_to(p)<150:
			_guide = PackedVector2Array([first,last])
		# A stroke can start on the flesh, but must travel out of it.
		if (p-last).dot(delta)<0 or (_origin-first).dot(delta)>0 and not Geometry2D.is_point_in_polygon(_origin,record.outline): continue
		if delta.length()<maxf(16,first.distance_to(last)*.32): continue
		var response := Cutting.profile(body.get_meta("definition",{}),body.get_meta("thermal",{}))
		var parts:Array = w.split_food(body,delta.normalized().orthogonal(),(line[0]+line[1])*.5,6)
		_stroke = false
		_guide.clear()
		if parts.is_empty():
			note("这里切不开，换个位置或整份下锅。","Try a wider slice, or add it whole.")
		else:
			_contact_time = response.contact
			_cut_resistance = response.resistance
			_bounce = _contact_time
			_angle = _travel_angle
			var edge := (EDGE_TIP-EDGE_HEEL).rotated(_angle).normalized()
			_blade = (first if first.dot(edge)<last.dot(edge) else last)-edge*5.0
			note("切好了。还可以再切，或点「备菜下锅」。","Slice again or tap Add to pan.")
		return

func _gui_input(event:InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
			if _armed: stop_gesture()
			elif is_instance_valid(game.service): game.service.shop()
			else: leave()
			accept_event()
			return
		if event.button_index!=MOUSE_BUTTON_LEFT: return
		if event.pressed:
			if game.prep.cancel(): accept_event(); return
			if Rect2(1330,166,244,583).has_point(event.position) and not _armed:
				_armed = true
				_blade = event.position
				game.world.audio.play_effect("knife_lift",.55)
			elif Rect2(269,89,1040,704).has_point(event.position):
				if not _armed: game.world.audio.play_effect("knife_lift",.4)
				_armed = true
				_stroke = true
				_origin = event.position
				_blade = _origin
		elif _stroke or _origin.is_finite():
			if not event.canceled: _try_cut(event.position)
			stop_gesture()
		accept_event()
	elif event is InputEventMouseMotion and _armed:
		_blade = event.position
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if not _origin.is_finite() and Rect2(265,86,1052,715).has_point(_blade):
				_origin = _blade
				_stroke = true
			_try_cut(_blade)
		elif _origin.is_finite(): stop_gesture()
		accept_event()
