extends Control
## Straight-down camera on the same skillet. The illustrated hob is independent
## of the room painting. This view never creates, moves or re-registers a meal.
const BACKGROUND := "res://modules/restaurant/assets/pan_above.png"
const Plate = preload("res://modules/restaurant/ui/plating_canvas.gd")
const Pan = preload("res://modules/restaurant/world/pan_geometry.gd")
const Art = preload("res://modules/restaurant/assets/truck_art.gd")
const Reactions = preload("res://modules/restaurant/world/cooking_reactions.gd")
const Hand = preload("res://modules/restaurant/ui/turner_in_hand.gd")
const PUSH_PITCH := 1.20
const PUSH_ROLL := -.13
const SCOOP_PITCH := .88
const SCOOP_ROLL := -.04
# Keep the near grip past the rim even after sliding a slice away.
const LIFT_PITCH := 1.224
const LIFT_ROLL := -.43
# Screen allowance for the end of the grip at its closest to the eye.
const GRIP_MARGIN := 65.0
const HEAT_LABEL := Rect2(1220,783,212,49)
const CENTER := Vector2(791,436)
const RIM := 349.0
# The pointer follows the leading lip. Only the lip clearance is needed,
# not half the diagonal of the head, which would move the first hit inwards.
const LIP_RANGE := RIM-44.0
# Match the diameter of the opening, not the empty margins of the painting.
const MAGNIFICATION := RIM / Pan.PROJECTED_RADIUS.x
# Width of the solid head on the authored 270 × 63 turner. The narrow
# shaft and handle can cross an ingredient without flipping it.
const HEAD_SIZE := Vector2(80,63)
const TOOL_SCALE := Hand.FLAT_SIZE.y
const HEAD_HALF := HEAD_SIZE * Hand.FLAT_SIZE * .5
var game: Node
var english: bool
var knob: Control
var heat_name: Label
var back: Button
var hint: Label
var backdrop: Texture2D
var pieces: Dictionary = {}
# Physics supplies sideways travel and height. This overhead depth is the
# remaining axis. Keep only numeric offsets, never sprites or body references.
var _pan_depth: Dictionary = {}
var _top: Node2D
var _blade_below_food: Node2D
var _transition: Tween
var _leaving := false
var _last := Vector2.INF
# The rendered lip follows every event. Only advance the physical anchor
# when the net motion clears the jitter threshold.
var _contact_from := Vector2.INF
var _contact_face := PackedVector2Array()
var _time := 0.0
var _splash := 0.0
var _wet := 0.0
var _flood := 0.0
var _float_pan := Vector2.ZERO
var _float_tool := Vector2.ZERO
var _oil_spots:Array[Vector2] = []
var _steam := 0.0
var _brim := 0.0
var _fill := 0.0
var _spill := preload("res://modules/restaurant/ui/pan_spill.gd").new()
# Contact history belongs to a bite, not a mouse packet. A turn can begin
# on the side of a slice and continue around the corner in the same stroke.
var _loads := {}
var _hover_carry := false
var _keep_grip := false
var _tap_start := Vector2.INF
var _tap_id := 0
var _poised := 0
var _under := Vector2.INF
var _tap_time := 0.0
var _picked_at := Vector2.INF
var _last_support := Vector2.INF
var _support_until := 0.0
var _rest_contact := Vector2.INF
var _dwell := 0.0
var _tool: Texture2D
# Keep a single physical length. The blade lies on the wide fold and the
# grip points toward the lower left so it stays on the cloth at full size.
const PARK := Vector2(127,202)
const PARK_ANGLE := 1.645
const BACK_AT := Vector2(43,16)
const PAN_ACTIONS_AT := Vector2(164,591)
const PAN_ACTION_STEP := Vector2(0,67)
const REST_PITCH := 0.0
const REST_ROLL := 0.0
const HOVER_HEIGHT := 15.0
# Lift under a stationary pointer without swinging the long grip sideways.
const DRAG_SLOP := 9.0
var _hovered := false
var _hover_on_landing := false
var _hover_at := 0.0
var _hover_height := 0.0
var _hover_start := 0.0
var _pan_press := Vector2.INF
var _from_grip := Vector2.ZERO
var _grip_cursor := Vector2.ZERO
# Over the controls the hand stays still, but its last bite is no longer a target.
var _aim_cursor := Vector2.INF
var _held_edge := Vector2.INF
var _released_at := Vector2.INF
var _pick_time := 0.0
var _pick_height := 0.0
var _carry_angle := PARK_ANGLE
var _carry_pitch := REST_PITCH
var _carry_roll := REST_ROLL
var _return_pitch := REST_PITCH
var _return_roll := REST_ROLL
var _return_from := PARK
var _return_angle := PARK_ANGLE
var _return_time := 0.0
# The OS can deliver an entire stroke between paints. Keep only the part
# the player has yet to see. Playback never invokes _sweep a second time.
const RETURN_SECONDS := .22
const PUSH_DWELL := .135
const LIFT_DWELL := .335
var _unpainted := PackedVector2Array()
var _finish_time := 0.0
var _finish_duration := 0.0
var _path_length := 0.0
var _painted_head := PARK
var _draw_hand: Hand
var _draw_seam := Hand.NECK
var _lifting := false
var _tip_for := 0.0
# The cook stands at the bottom, with the right hand on the near side.
const WRIST := CENTER+Vector2(480,503)
const BLADE_LIP := Hand.LIP
var _wrist_pitch := PUSH_PITCH
var _wrist_roll := PUSH_ROLL
var _stroke_roll := PUSH_ROLL
var _scoop_time := 0.0
var _lift_time := 0.0
var _last_flip := {}
const LIFT_TRAVEL := 57.0
const LIFT_RISE := 29.0
const LIFT_SPEED := 315.0
const MAX_PUSH_TRAVEL := 68.0
# A solid can slide up to about half a blade length further without extra force.
const EXTRA_SLIDE := (Hand.NECK - Hand.LIP.x)*Hand.FLAT_SIZE.x*.56
const CONTACT_SAMPLE := 12.0
const BLADE_CORNERS := [
	Vector2(-.94,-.9)*HEAD_SIZE*.5, Vector2(.72,-.9)*HEAD_SIZE*.5,
	Vector2(.97,-.6)*HEAD_SIZE*.5, Vector2(.97,.6)*HEAD_SIZE*.5,
	Vector2(.72,.9)*HEAD_SIZE*.5, Vector2(-.94,.9)*HEAD_SIZE*.5,
]

func note(zh:String,en:String) -> void:
	hint.text = en if english else zh
	_tip_for = 1.6

func _ready() -> void:
	name = "PanCloseup"
	hide()
	size = Vector2(1600,900)
	pivot_offset = CENTER
	clip_contents = true
	english = game.context.get("locale","zh") == "en"
	_blade_below_food = Node2D.new()
	add_child(_blade_below_food)
	_blade_below_food.draw.connect(_paint_blade_under_food)
	_top = Node2D.new()
	add_child(_top)
	_top.draw.connect(_paint_surface)
	back = game._dock_button(self, "Back to counter" if english else "回到台面", leave, 194, 29)
	back.position = BACK_AT
	knob = preload("res://modules/restaurant/ui/stove_knob.gd").new()
	knob.english = english
	knob.size = Vector2(114,92)
	# Centre the live control inside the recessed socket of the new painting.
	knob.scale = Vector2.ONE*2.43
	knob.position = Vector2(1326,673)-knob.CENTER*knob.scale
	knob.heat_selected.connect(game._change_heat)
	knob.gui_input.connect(func(event:InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			# The free hand can turn the dial. Do not put a held spatula
			# back on the towel, or finish the knob's drag on the same press.
			_track_aim(Vector2.INF)
			if is_instance_valid(game.service): game.service._close_rack())
	add_child(knob)
	heat_name = game.truck_room.object_caption(self,"",HEAT_LABEL,28)
	hint = game.truck_room.object_caption(self,"",Rect2(150,793,298,50),26)
	mouse_exited.connect(func():
		_set_hover(false)
		_track_aim(Vector2.INF))
	set_process(false)

func enter(resuming := false) -> void:
	var w = game.world
	if visible or (not w.controls_enabled and not is_instance_valid(game.service)) or game.modal.visible or not w.pan.on_stove() or w.plated: return
	if w._knife_held or is_instance_valid(w._held) or w.has_active_utensil() or w.lid.active or w.plate.active or w.pan.faucet_dragging: return
	if not w.lid.parked:
		game._notify("Lift the lid first." if english else "先把锅盖放回架子上。")
		return
	if backdrop == null:
		# A standard Godot export has an imported PNG. Incremental builds carry
		# the same lossless source in the update archive.
		if FileAccess.file_exists(BACKGROUND):
			var pixels := Image.new()
			if pixels.load_png_from_buffer(FileAccess.get_file_as_bytes(BACKGROUND)) == OK:
				backdrop = ImageTexture.create_from_image(pixels)
		else:
			backdrop = load(BACKGROUND)
		if backdrop == null: return
	_tool = Art.texture("spatula")
	# Keep Back consistent with the board. Leave the cloth clear for the
	# whole tool and group the three cooking actions beside the grip.
	for i in 3:
		var action := get_node_or_null(["SeasonFromPan","AddPrep","SwapView"][i]) as Button
		if action and not is_instance_valid(game.service): action.position = PAN_ACTIONS_AT+PAN_ACTION_STEP*i
	_leaving = false
	_tip_for = 0
	w.set_controls_enabled(false,true)
	game.world.set_meta("closeup_live",true)
	w.reactions.clear_underneath = _clear_underneath
	# The pause sheet temporarily hides this same pan. A genuine trip to
	# the board is different: its earlier runoff must not play a second time.
	if not resuming:
		# Returning to the stove keeps any standing water, but never
		# replays the pour that originally crossed the rim.
		var standing := 0.0
		if is_instance_valid(game.service):
			standing = game.service.pours.flood_ml/game.service.pours.FLOOD_ML
		_spill.reset(w.pan,standing)
	show()
	set_process(true)
	_process(0.0)
	_pan_depth.clear()
	# Keep the room completely behind the new shot. A crossfade would put
	# the guest in the pan and briefly expose two competing stove dials.
	# A little overscan keeps the frame covered throughout the settle.
	scale = Vector2.ONE*1.024
	_transition = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_transition.tween_property(self,"scale",Vector2.ONE,.18)

func _follow_head(p:Vector2, entering:=false) -> void:
	# A press on a bite is provisional. Do not stir it away under the
	# pointer. Crossing the drag threshold replays the whole first segment.
	if not entering and _tap_id: return
	if entering:
		_last_support = Vector2.INF
		_support_until = 0.0
		_contact_from = p
		_contact_face.clear()
	elif _contact_from.distance_squared_to(p) >= .25:
		_sweep(_contact_from,p)
		_contact_from = p
	_last = p
	if _unpainted.is_empty() or _unpainted[-1].distance_squared_to(p)>.25:
		_unpainted.append(p)

# A fast stroke can cross the bite and end beyond it in a single event.
# Support the launch on the held frame too. Only the drawing eases out
# of the catch. Hit sampling always uses the original pointer segment.
func _held_contact() -> Vector2:
	if not _last_support.is_finite() or _time>=_support_until: return _last
	var age := _time+LIFT_DWELL-_support_until
	return _last_support.lerp(_last,smoothstep(.04,.11,age))

func _finish_point() -> Vector2:
	if _finish_time<=0 and _dwell>0: return _rest_contact
	if _finish_time<=0 or _finish_duration<=0: return _return_from
	var along := _path_length*clampf(1.0-_finish_time/_finish_duration,0.0,1.0)
	for i in range(1,_unpainted.size()):
		var length := _unpainted[i-1].distance_to(_unpainted[i])
		if along<=length and length>.001:
			return _unpainted[i-1].lerp(_unpainted[i],along/length)
		along -= length
	return _return_from

# A supported bite and a fast toss both move the visible lip away from
# the pointer. Start a cancelled stroke at the very same pose we draw.
func _paint_contact() -> Vector2:
	if _under.is_finite(): return _under
	var at := _held_contact() if _last.is_finite() else _finish_point()
	if _tap_id and pieces.has(_tap_id): return _lip_under_edge(at,pieces[_tap_id])
	return at

func stop_gesture(released := false) -> void:
	var from_pan := not released and _turner_on_pan()
	var start := _paint_contact() if from_pan else _last
	var carried := _lifting and not from_pan
	_tap_id = 0
	_aim_cursor = Vector2.INF
	_held_edge = Vector2.INF
	_poised = 0
	_under = Vector2.INF
	_released_at = Vector2.INF
	_pan_press = Vector2.INF
	_set_hover(false)
	_hover_carry = false
	_keep_grip = false
	_picked_at = Vector2.INF
	_dwell = 0.0
	_finish_time = 0.0
	_path_length = 0.0
	if start.is_finite():
		_return_from = start if carried else _working_pose(start).origin
		_return_angle = _carry_angle if carried else _turner_angle(start)
		_return_pitch = _carry_pitch if carried else _working_pitch(start)
		_return_roll = _carry_roll if carried else _wrist_roll
		_return_time = RETURN_SECONDS
		if released and not _lifting:
			# A one-frame flick can end well past the food. Stay underneath
			# the actual bite during takeoff instead of showing the far end
			# of the stroke and already flying back across the food.
			_rest_contact = _last
			_dwell = PUSH_DWELL
			if _last_support.is_finite() and _time<_support_until:
				var catch_age := _time+LIFT_DWELL-_support_until
				if _last.distance_to(_last_support)<74.0 or catch_age<=.04:
					_rest_contact = _last_support
					_unpainted = PackedVector2Array([_held_contact(),_rest_contact])
					_dwell = maxf(PUSH_DWELL,_support_until-_time)
				elif catch_age<.11:
					# Finish from where the lip is now, never jump back on release.
					_unpainted = PackedVector2Array([_held_contact(),_last])
			for i in range(1,_unpainted.size()):
				_path_length += _unpainted[i-1].distance_to(_unpainted[i])
			_finish_duration = clampf(_path_length/3000.0,.045,.115) if _path_length>5 else 0.0
			_finish_time = _finish_duration
	if _finish_time<=0.0: _unpainted.clear()
	_lifting = false
	_last = Vector2.INF
	_contact_from = Vector2.INF
	_contact_face.clear()
	_loads.clear()
	_last_support = Vector2.INF
	knob.finish_turn()

func leave(immediate := false) -> void:
	if not visible or (_leaving and not immediate): return
	if not immediate and is_instance_valid(game.service):
		game.service.board()
		return
	_leaving = true
	stop_gesture()
	if _transition: _transition.kill()
	if immediate:
		_finish()
		return
	_transition = create_tween()
	_transition.tween_property(self,"scale",Vector2.ONE*1.018,.105).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_transition.tween_callback(_finish)

func _finish() -> void:
	_dwell = 0.0
	_hover_carry = false
	_return_time = 0.0
	_finish_time = 0.0
	_unpainted.clear()
	_painted_head = PARK
	_hover_height = 0.0
	_hover_start = 0.0
	_wrist_pitch = PUSH_PITCH
	_wrist_roll = PUSH_ROLL
	_stroke_roll = PUSH_ROLL
	_scoop_time = 0.0
	_lift_time = 0.0
	_last_flip.clear()
	hide()
	set_process(false)
	_pan_depth.clear()
	for id in pieces:
		var record: Dictionary = pieces[id]
		_pan_depth[id] = Vector3(record.lane,record.depth,record.slide)
		record.art.queue_free()
	pieces.clear()
	_leaving = false
	game.world.set_meta("closeup_live",false)
	game.world.reactions.clear_underneath = Callable()
	game.world.set_controls_enabled(not game.modal.visible and not is_instance_valid(game.service))
	game._update_hud()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and visible and is_instance_valid(knob):
		stop_gesture()

func aim_portion(portion:RigidBody2D, target:Vector2) -> void:
	# The physical simulation owns lateral contact. Depth belongs to the
	# overhead projection. Never teleport an existing merged portion.
	var at := (target-CENTER-_float_pan).limit_length(RIM-14.0)
	if not portion.get_meta("enrolled",false):
		var x := clampf(at.x/(Pan.ART_SCALE.x*MAGNIFICATION),-73,73)
		portion.position = game.world.pan.point(Vector2(Pan.CENTER.x+x,534))
		portion.set_meta("pan_aim",at)
	for key in pieces:
		var r:Dictionary = pieces[key]
		if not is_instance_valid(r.body) or r.body.has_meta("liquid_state") or not r.body.get_meta("enrolled",false): continue
		if Geometry2D.is_point_in_polygon(target,r.surface):
			# A pour directly on food leaves a coating on that actual piece.
			var amount := float(portion.get_meta("volume_ml",0.0))
			game.world.reactions.coat(portion,r.body,amount*.45)
			break

func _process(dt: float) -> void:
	var w = game.world
	if not w.pan.on_stove() or w.truck_burner.charred or w.material_play.power_out:
		leave(true)
		return
	_time += dt
	_flood = game.service.pours.flood_ml/game.service.pours.FLOOD_ML if is_instance_valid(game.service) else 0.0
	_float_pan = Vector2(sin(_time*2.1)*7,cos(_time*2.7)*8-6)*smoothstep(.30,.92,_flood)
	_float_tool = Vector2(sin(_time*1.9)*28,cos(_time*2.6)*24-15)*smoothstep(.45,.92,_flood)
	_update_hover(dt)
	if _lifting:
		_pick_time += dt
		_update_carry()
	# A long frame must still show a pass across the food before the lift.
	if _finish_time>0.0:
		_finish_time = maxf(0,_finish_time-minf(dt,_finish_duration*.34))
		if _finish_time<=0:
			_unpainted.clear()
	elif _dwell>0.0:
		_dwell = maxf(0,_dwell-dt)
		if _keep_grip:
			# A tapped tool stays in hand between strokes. Take the weight
			# off the pan at the current cursor, never across the whole pan.
			_rest_contact = _rest_contact.lerp(_head_point(_grip_cursor),smoothstep(.11,0.0,_dwell))
			if _dwell<=0.0: _resume_grip()
		_return_from = _working_pose(_rest_contact).origin
		_return_angle = _turner_angle(_rest_contact)
		_return_pitch = _working_pitch(_rest_contact)
		_return_roll = _wrist_roll
	else:
		_return_time = maxf(0,_return_time-dt)
		if _return_time<=0.0 and _hover_on_landing:
			_set_hover(true)
	_lift_time = maxf(0.0,_lift_time-dt)
	var lift := _lift_amount()
	_scoop_time = maxf(0.0,_scoop_time-dt)
	var scoop := smoothstep(0.0,.10,_scoop_time)
	_stroke_roll = move_toward(_stroke_roll,PUSH_ROLL,dt*1.35)
	var pitch := lerpf(PUSH_PITCH,SCOOP_PITCH,scoop)
	var roll := lerpf(_stroke_roll,SCOOP_ROLL,scoop)
	_wrist_pitch = move_toward(_wrist_pitch,lerpf(pitch,LIFT_PITCH,lift),dt*6.5)
	_wrist_roll = move_toward(_wrist_roll,lerpf(roll,LIFT_ROLL,lift),dt*10.0)
	_splash = maxf(0.0,_splash-dt*1.7)
	var heat: String = game.session.heat_level if game.session.heating else "off"
	knob.sync_heat(heat,w.reactions.pan_c,not _leaving and _flood<=0.0 and w.truck_burner.wet_seconds<=0.0)
	heat_name.text = (["Heat off","Low heat","Medium heat","High heat"] if english else ["炉火已关","小火","中火","大火"])[knob.level_index]
	if w.truck_burner.wet_seconds>0.0 or _flood>0: heat_name.text = "Wet burner" if english else "炉头还没干"
	_wet = clampf(w.pan.water_ml/300.0,0,1)
	# Wetting the flat base and reaching the rim are different events.
	_fill = w.pan_fill_ratio() if _wet>0.0 else 0.0
	_brim = smoothstep(.58,1.0,_fill)
	if dt>0 and not game.modal.visible:
		_spill.advance(w.pan,dt,_flood>=.999 and game.service.pours.tap>0)
		_spill.spread_to(_flood,dt)
	_steam = smoothstep(61.0,99.0,w.pan.water_heat)*minf(1.0,_wet*6)
	var live := {}
	_oil_spots.clear()
	var has_food := false
	for body: RigidBody2D in w._foods.get_children():
		if body.is_queued_for_deletion() or body.get_meta("plated",false) or body.get_meta("on_board",false): continue
		var id := body.get_instance_id()
		# A counter pickup after leaving mid-drop must never leave a second
		# projection in the skillet. Only follow the initial approach.
		if body.has_meta("from_board") and w._time-float(body.get_meta("from_board"))>1.1:
			body.remove_meta("from_board")
		var falling:bool = body.has_meta("from_board") and not body.get_meta("enrolled",false)
		if not w.pan.contains_food(body) and not falling:
			# The lower slice can lift its neighbour above the side sensor.
			# Follow that same body over the mouth until the world reports a
			# true exit. _sweep still cannot push it while it is in the air.
			if body.freeze or body==w._held: continue
			if not body.get_meta("enrolled",false) or body.get_meta("poured",false): continue
			# A camera cut destroys the sprites, not the airborne slice.
			# Only its own saved lane can bridge the first frame above the rim.
			var local:Vector2 = w.pan.local_point(body.position)
			if absf(local.x-Pan.CENTER.x)>=Pan.RADIUS.x: continue
			if not pieces.has(id) and (not _pan_depth.has(id) or local.y>=Pan.CENTER.y): continue
		var source := body.get_node_or_null("FoodArt") as Node2D
		if source == null: source = body.get_node_or_null("SauceBlob") as Node2D
		if source == null: continue
		live[id] = true
		if not pieces.has(id):
			var art := Plate.copy_paint(source)
			add_child(art)
			# Reuse the plate's paint-space outline. Collision polygons for
			# whole vegetables already include scale and cannot be scaled twice.
			var outline := Geometry2D.convex_hull(Plate._piece_outline(body))
			var placement: Vector3 = _pan_depth.get(id,Vector3(INF,0,0))
			pieces[id] = {"body":body,"art":art,"depth":placement.y,"lane":placement.x,"outline":outline,
				"slide":placement.z,"pending":Vector2.ZERO}
		var record: Dictionary = pieces[id]
		var face: Node2D = record.art
		var liquid := body.has_meta("liquid_state")
		if not liquid: has_food = true
		if liquid:
			# Oil is drawn on the skillet itself, underneath food, as one film
			# wherever pours touch. Keep each measured portion for stir and heat.
			face.visible = body.get_meta("id","") not in ["oil","sesame_oil"]
			face.set("overhead",true)
			face.set("liquid_state",body.get_meta("liquid_state"))
			record.outline = Geometry2D.convex_hull(face.call("footprint"))
			face.queue_redraw()
		if body.has_meta("thermal"):
			face.set("thermal",body.get_meta("thermal"))
			face.set("heat",body.get_meta("cooking_heat",0.0))
			face.set("softness",body.get_meta("softness",0.0))
			face.set("coating",body.get_meta("surface_sauce",{}))
			_steam = maxf(_steam,.25*smoothstep(60.0,104.0,float(body.get_meta("thermal").get("core_c",22.0))))
		# Lateral motion is the actual pan-local position. Depth is a bounded
		# presentation coordinate for the side-view pile, never a second body.
		var pos: Vector2 = w.pan.local_point(body.position)-Pan.CENTER
		# The recovered world simulates a cross-section. Integrate the
		# planar shove as well, even when two bodies block each other in
		# that section. Do not spring everything back into the middle.
		# Solids start moving on contact. Fluids retain their slower falloff.
		var glide:Vector2 = record.pending*(1.0-exp(-dt*(26.0 if liquid else 39.0)))
		record.pending -= glide
		# A solid can move all the way to its own hull's contact with the
		# round rim. A pool still has the original bounded spreading range.
		record.slide += glide.x
		record.depth += glide.y
		if liquid:
			record.slide = clampf(record.slide,-RIM,RIM)
			record.depth = clampf(record.depth,-RIM,RIM)
		face.skew = 0.0
		face.rotation = body.rotation-w.pan.angle
		if not liquid:
			# Carry the twist into the silhouette, hit polygon and shadow together.
			face.rotation += body.pan_yaw
		# A landed drip has a foreshortened side view on the counter.
		var food_zoom:=float(body.get_meta("prep_zoom",MAGNIFICATION))
		face.scale = Vector2.ONE*MAGNIFICATION if liquid else source.scale*food_zoom
		var at := Vector2(pos.x*Pan.ART_SCALE.x*MAGNIFICATION,(pos.y+8.0)*1.6)
		if liquid and body.has_meta("pan_aim"):
			var aim:Vector2 = body.get_meta("pan_aim")
			record.lane = 0.0
			record.depth = aim.y-at.y
			record.slide = aim.x-at.x
			if body.get_meta("enrolled",false) and pos.y>3.0: body.remove_meta("pan_aim")
		if not liquid and body.turning:
			at.y -= body.lane_height()*1.6
		var basis := Transform2D(face.rotation,face.scale,0.0,Vector2.ZERO)
		var hull: PackedVector2Array = basis * record.outline
		if is_inf(record.lane):
			# Consecutive pours share a pool rather than standing in a row like
			# solid slices. Each portion retains its own volume and physical x.
			if liquid:
				var slot := int(body.get_meta("surface_slot",0))
				record.lane = sin(slot*2.4)*19.0
			else:
				# Reserve space on the cooking surface, not at the height
				# where this piece first enters the shot from the board.
				var landing := Vector2(at.x,0) if falling else at
				# Follow the relative positions of the cuts on the board.
				# A narrow fan leaves room for the blade between neighbours.
				var spread := float(body.get_meta("board_depth",0.0)) if falling else 0.0
				record.lane = _free_depth(landing+Vector2.DOWN*spread,hull)+spread
		at += Vector2(record.slide,record.depth+record.lane)
		if falling:
			at.y -= clampf((546-w.pan.local_point(body.position).y)*3.0,0,125)
		elif body.has_meta("from_board"): body.remove_meta("from_board")
		var bounded := _inside_rim(at,hull)
		if not falling and not liquid and not body.turning and bounded != at:
			var outward := at-bounded
			record.slide -= outward.x
			record.depth -= outward.y
			# Remove only the residual travel into the wall. Keep the part
			# that can still slide along it, and accept an immediate reversal.
			var remaining:Vector2 = record.pending
			if remaining.dot(outward)>0.0:
				record.pending = remaining.slide(outward.normalized())
		if not liquid and not falling and w.pan.water_ml>=80:
			var buoyancy := smoothstep(80,860,w.pan.water_ml)
			var drift := Vector2(sin(_time*1.7+id%21)*15,cos(_time*2.65+id%19)*10)
			bounded = _inside_rim(bounded+drift*buoyancy,hull)
		face.position = CENTER + _float_pan + bounded
		if liquid and not face.visible: _oil_spots.append(face.position)
		# A launched bite travels above the tool; the resting pieces stay
		# between the blade under them and the raised shaft.
		face.z_index = 1 if body.get("turning") == true else 0
		record.surface = Transform2D(0,face.position) * hull
		# A following slice needs the projected landing place while the
		# first is still in the air. Keep the visible hit surface separate.
		if falling:
			var resting := _inside_rim(Vector2(at.x,record.lane),hull)
			record.landing = Transform2D(0,CENTER+_float_pan+resting) * hull
		else:
			record.erase("landing")
		record.bounds = _bounds(record.surface)
		if body.get_meta("egg_cracking",false) and is_instance_valid(game.prep.rim_egg):
			game.prep.rim_egg.pour(body,face)
	for id in pieces.keys():
		if not live.has(id):
			pieces[id].art.queue_free()
			pieces.erase(id)
			_loads.erase(id)
			_last_flip.erase(id)
	for record:Dictionary in pieces.values():
		if not record.body.has_meta("liquid_state"): _contact_heat(record,dt)
	_preview_contact(dt)
	if _top.get_index()!=get_child_count()-1: move_child(_top,-1)
	var cold_pan: bool = not game.session.heating and w.reactions.pan_c < 80.0
	var offer_oil: bool = pieces.is_empty() and _wet<=0.0 and cold_pan and game.session.current_customer.get("brief_kind","") not in ["fresh","sweet"]
	_tip_for -= dt
	hint.visible = not is_instance_valid(game.prep.rim_egg) and (_tip_for>0 or (not has_food and (not pieces.is_empty() or _wet>0.0 or offer_oil)))
	if _tip_for>0: pass
	elif offer_oil:
		if is_instance_valid(game.service) and game.service.board_fills_pan:
			hint.text = "Add the food first" if english else "这批菜刚好一锅，直接下锅吧"
		else:
			hint.text = "Drag in some oil" if english else "先拖油瓶，倒点油"
	elif not has_food and not pieces.is_empty():
		if not game.prep.pending.is_empty() or game.prep._settling>0.0:
			hint.visible = false
		elif game.prep.batches().is_empty():
			hint.text = "The board is empty" if english else "案板上还没菜"
		else:
			hint.text = "Ready for the pan" if english else "菜可以下锅了"
	elif pieces.is_empty() and _wet>0.0:
		hint.text = "Salt to taste" if english else "做汤可加少许海盐"
	else:
		hint.text = ""
	if is_instance_valid(game.service): game.service.show_pan_note()
	_draw_hand = null
	# Roll, pitch and lift can change between frames, never reuse an old lip.
	_contact_face.clear()
	queue_redraw()
	_blade_below_food.queue_redraw()
	_top.queue_redraw()

func _inside_rim(at: Vector2, hull: PackedVector2Array) -> Vector2:
	var safe := RIM-4.0
	var direction := at.normalized()
	for v in hull:
		var along := direction.dot(v)
		safe = minf(safe,sqrt(maxf(0,(RIM-4.0)*(RIM-4.0)-v.length_squared()+along*along))-along)
	return at.limit_length(maxf(0.0,safe))

func _free_depth(at: Vector2, hull: PackedVector2Array) -> float:
	# Side projection has no depth axis. Resolve it once on entry, choosing
	# the nearest free spot, then let only the physical motion and spatula
	# move this slice. Prefer a partial overlap to crossing the actual rim.
	var best := 0.0
	var fewest := pieces.size()+1
	# The side solver lets the second slice rest on the first one, i.e.
	# above it in y. Search behind the first piece before the near side.
	for lane in [0.0, -64.0, 64.0, -128.0, 128.0, -192.0, 192.0, -256.0, 256.0]:
		var target := _inside_rim(at+Vector2(0,lane),hull)
		# Leave enough space for one edge to rise independently. This
		# clearance only affects the first drop, never a later stir.
		var shape := Transform2D(0,Vector2.ONE*1.16,0.0,CENTER+_float_pan+target) * hull
		var hits := 0
		for other in pieces.values():
			if not other.has("surface") or not is_instance_valid(other.body) or other.body.has_meta("liquid_state"): continue
			if not Geometry2D.intersect_polygons(shape,other.get("landing",other.surface)).is_empty():
				hits += 1
		if hits<fewest:
			best = lane
			fewest = hits
			if hits==0: break
	return best

func _scoop_direction(at: Vector2) -> Vector2:
	return -Vector2.RIGHT.rotated(_turner_angle(at))

func _turner_angle(at: Vector2) -> float:
	# From the middle the hand reaches diagonally over the near rim.
	# Bring the wrist closer to vertical on the burner-control side.
	var corner := Vector2(HEAT_LABEL.position.x-GRIP_MARGIN-3.0,size.y-GRIP_MARGIN)
	var low := lerpf(.79,1.31,smoothstep(778.,1045.,at.x))
	# Follow the bite with the cook's wrist on the left, too. A fixed
	# diagonal would end the shorter grip inside the pan on a loaded lift.
	# Ease away at the near rim where the hand is already close to us.
	# Spread the rotation over the reach. A short move across the left
	# half should not whip the end cap across the pan. No pointer lag.
	var left := smoothstep(19.0,212.0,CENTER.x-at.x)
	low += .61*left*(1.0-smoothstep(0.0,178.0,at.y-CENTER.y))
	return minf(1.52,maxf((corner-at).angle(),maxf(low,(WRIST-at).angle())))

func _working_pitch(contact:Vector2) -> float:
	# At the near rim draw the wrist upwards towards the eye. Inverting
	# the perspective projection keeps the end cap in frame without
	# shortening the shaft or nudging the lip off its contact point.
	# Compare hand lengths in model space. Using the shorter screen
	# distance here pins the blade upright even in the middle of the pan.
	var reach := (size.y-GRIP_MARGIN-contact.y)/(sin(_turner_angle(contact))*Hand.SCALE)
	reach -= (Hand.NECK-Hand.LIP.x)*Hand.LENGTH*(1.0-Hand.BLADE_PITCH_RATIO)
	var ray := atan(reach/Hand.FOCAL)
	var span := (Hand.TIP-BLADE_LIP.x)*Hand.LENGTH
	var edge_height := absf(sin(_wrist_roll))*cos(_wrist_pitch)*Hand.WIDTH*24.0
	var min_pitch := ray+acos(clampf(reach*cos(ray)*(1.0-edge_height/Hand.FOCAL)/span,0.0,1.0))
	return maxf(_wrist_pitch,min_pitch)

func _lift_amount() -> float:
	# The low edge stays underneath until the first part of the stroke
	# has been drawn. A press and release in one frame still get a lift.
	return smoothstep(0.0,.13,_lift_time)*smoothstep(0.0,.095,LIFT_DWELL-_lift_time)

func _working_pose(contact: Vector2) -> Hand:
	return _aligned_hand(contact, _turner_angle(contact), _working_pitch(contact), _wrist_roll)

func _aligned_hand(contact:Vector2, angle:float, pitch:float, roll:float) -> Hand:
	var model := Hand.new(angle,pitch,roll,Vector2.ZERO)
	model.origin = contact-model.face(BLADE_LIP)-Vector2(0,22.0*_lift_amount())
	return model

func _carry_pose() -> Hand:
	return Hand.new(_carry_angle,_carry_pitch,_carry_roll,_last)

func _head_point(cursor: Vector2) -> Vector2:
	return CENTER+(cursor-CENTER).limit_length(LIP_RANGE)

static func _bounds(points:PackedVector2Array) -> Rect2:
	if points.is_empty(): return Rect2()
	var rect := Rect2(points[0],Vector2.ZERO)
	for pt in points: rect = rect.expand(pt)
	return rect

func _blade_face(at:Vector2) -> PackedVector2Array:
	# Inset the rounded corners and the shoulder at the handle.
	var hand := _working_pose(at)
	var points := PackedVector2Array()
	for corner:Vector2 in BLADE_CORNERS: points.append(hand.face(corner))
	return points

func _blade_sweep(a: Vector2, b: Vector2) -> PackedVector2Array:
	return Geometry2D.convex_hull(_blade_face(a)+_blade_face(b))

func _rest_pose(height:float) -> Transform2D:
	# Flat on the cloth. The hover moves the complete object vertically.
	var pose := Transform2D(PARK_ANGLE,PARK+_float_tool-Vector2(0,height))
	pose.x *= Hand.FLAT_SIZE.x
	pose.y *= Hand.FLAT_SIZE.y
	return pose

func _rest_grip(p:Vector2, height:float) -> Vector2:
	return _rest_pose(height).affine_inverse()*p

func _tool_hit(p:Vector2) -> bool:
	# Never treat the broad gap on either side of the thin handle as metal.
	# The resting silhouette stays active through the small hover bounce.
	for h:float in [0.0,_hover_height]:
		var q := _rest_grip(p,h)
		if Rect2(-44,-35,90,70).has_point(q): return true
		if Geometry2D.get_closest_point_to_segment(q,Vector2(39,0),Vector2(221,0)).distance_to(q)<=15.0: return true
	return false

func _set_hover(value:bool) -> void:
	# A leave, grab or cancellation must invalidate an earlier arrival.
	_hover_on_landing = false
	if _hovered==value: return
	_hovered = value
	_hover_start = _hover_height
	_hover_at = 0.0
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if value else CURSOR_ARROW

func _update_hover(dt:float) -> void:
	# A long frame on entry must still present the raised tool once.
	# Never delay a pickup or a mouse-out while finishing the pulse.
	if _hovered and _hover_at < .105:
		_hover_at = minf(.105,_hover_at + dt)
	else:
		_hover_at += dt
	if not _hovered:
		_hover_height = _hover_start*(1.0-smoothstep(0.0,.12,_hover_at))
	elif _hover_at<.105:
		_hover_height = lerpf(_hover_start,HOVER_HEIGHT,1.0-pow(1.0-_hover_at/.105,3))
	else:
		_hover_height = lerpf(HOVER_HEIGHT,6.0,smoothstep(.105,.265,_hover_at))

func _pick_up(p:Vector2) -> void:
	# Keep the exact hovered silhouette and grip until the hand approaches the pan.
	_picked_at = p
	_from_grip = _rest_grip(p,_hover_height)
	_lifting = true
	_grip_cursor = p
	_pick_time = 0
	_pick_height = _hover_height
	_return_time = 0
	_update_carry()
	game.world.audio.play_effect("knife_lift",.47,.82)

func _update_carry() -> void:
	# Moving up and down over the cloth never turns the wrist. Blend by
	# distance from the actual circular opening, including diagonal arrivals.
	# The lip supporting a thin slice can be past the normal wrist stop.
	# It is already a resolved contact. Never ease it in from the towel.
	var anchored := _held_edge.is_finite()
	var reach := 1.0 if anchored else 1.0-smoothstep(LIP_RANGE,RIM+175.0,_grip_cursor.distance_to(CENTER))
	var contact := _held_edge if anchored else _head_point(_grip_cursor)
	_carry_angle = lerp_angle(PARK_ANGLE,_turner_angle(contact),reach)
	_carry_pitch = lerpf(REST_PITCH,_working_pitch(contact),reach)
	_carry_roll = lerpf(REST_ROLL,_wrist_roll,reach)
	var working := _aligned_hand(contact,_carry_angle,_carry_pitch,_carry_roll)
	if reach>=1.0:
		_last = working.origin
		return
	# Keep pickup 1:1, with only the contact shadow gaining some air.
	# Ease the blade towards the pointer before its first real contact.
	var flat := _rest_pose(_pick_height)
	var raised := flat.origin + (_grip_cursor-flat*_from_grip)
	for y:float in [-31.5,31.5]:
		var lip := flat.basis_xform(Vector2(-40,y))
		raised.y = maxf(raised.y,back.get_rect().end.y+9.0-lip.y)
		raised.x = maxf(raised.x,7.0-lip.x)
	_last = raised.lerp(working.origin,reach)

func _start_direct_drag(p:Vector2) -> void:
	if not _pan_press.is_finite() or p.distance_to(_pan_press)<DRAG_SLOP: return
	_follow_head(_head_point(_pan_press),true)
	_pan_press = Vector2.INF

func _resume_grip() -> void:
	# A new aim supersedes the visible tail of the old stroke. The physical
	# push has already happened, so never replay it while lifting clear.
	_finish_time = 0.0
	_dwell = 0.0
	_unpainted.clear()
	_released_at = Vector2.INF
	_hover_carry = true
	_lifting = true
	_return_time = 0.0
	_pick_time = .125
	_update_carry()

func cancel_turner() -> bool:
	if not _keep_grip and not _last.is_finite() and not _pan_press.is_finite(): return false
	stop_gesture()
	return true

# A pointer aims at a piece. Only the lip slides underneath it. Use the
# near edge of the cut, not its centre, or a big bite hides the whole blade.
func _lip_under_edge(at:Vector2, part:Dictionary) -> Vector2:
	var shaft := -_scoop_direction(at)
	var shape: PackedVector2Array = part.surface
	var reach := 0.0
	for i in shape.size():
		var hit = Geometry2D.segment_intersects_segment(at,at+shaft*RIM,shape[i],shape[(i+1)%shape.size()])
		if hit!=null: reach = maxf(reach,at.distance_to(hit))
	if reach<=0.0: return at
	# Keep the slots and the shoulder visible, even when resting after a tap.
	var depth := clampf(minf(part.bounds.size.x,part.bounds.size.y)*.19,12.0,27.0)
	return _head_point(at+shaft*maxf(0.0,reach-depth))

# A fast move may skip every empty point between a slice and the UI.
# Release the lip before drawing. Only _preview_contact settles the food.
func _track_aim(p:Vector2) -> void:
	if p.is_finite(): _held_edge = Vector2.INF
	_aim_cursor = p if p.distance_squared_to(CENTER)<RIM*RIM else Vector2.INF
	if not _under.is_finite(): return
	if _aim_cursor.is_finite() and _solid_under(_aim_cursor)==_poised: return
	# Over a bite the painted lip is at its edge, not at the pointer.
	# Pick up at that exact point when the hand stops over the controls.
	if not p.is_finite() and _hover_carry and _lifting:
		_held_edge = _under
		_update_carry()
	_under = Vector2.INF
	_poised = 0
	_draw_hand = null
	_blade_below_food.queue_redraw()
	_top.queue_redraw()

# The resting polygon remains the target. The edge rises over the blade
# without moving the body, counting a stir or switching the heated face.
func _preview_contact(dt:float) -> void:
	_poised = 0
	_under = Vector2.INF
	if _hover_carry and _lifting and not knob.turning and _aim_cursor.is_finite():
		var over := get_viewport().gui_get_hovered_control()
		if over==null or over==self or not is_ancestor_of(over):
			_poised = _solid_under(_aim_cursor)
	for key in pieces:
		var part:Dictionary = pieces[key]
		var previous := float(part.get("edge_lift",0.0))
		if not previous and key!=_poised: continue
		var art:Node2D = part.art
		if part.body.turning:
			part.edge_lift = 0.0
			continue
		var rise := move_toward(previous,1.0 if key==_poised else 0.0,dt*8.5)
		part.edge_lift = rise
		var foot:Rect2 = part.bounds
		var lift := minf(6.0,foot.size.y*.105)*smoothstep(0.0,1.0,rise)
		if key==_poised:
			part.edge_sign = clampf((_aim_cursor.x-art.position.x)/maxf(16,foot.size.x*.42),-1,1)
			_under = _lip_under_edge(_head_point(_aim_cursor).lerp(_tap_support(_aim_cursor,part),rise*.55),part)
		var tilt := -lift*float(part.get("edge_sign",0.0))/maxf(28,foot.size.x)
		var pose := art.transform
		pose.origin.y -= lift*.69
		pose.x.y += tilt*pose.x.x
		pose.y.y += tilt*pose.y.x
		art.transform = pose

# In a 960-wide window a cooked slice can be thinner than the pointer.
# Allow a few pixels at its cut edge, only if the real blade can reach it.
const CUT_EDGE_REACH := 16.0

func _edge_gap(p:Vector2, part:Dictionary) -> float:
	var surface:PackedVector2Array = part.surface
	if not part.bounds.grow(CUT_EDGE_REACH).has_point(p): return INF
	if Geometry2D.is_point_in_polygon(p,surface): return 0.0
	if not part.body.get_meta("cut",false): return INF
	var gap := INF
	for i in surface.size():
		var edge := Geometry2D.get_closest_point_to_segment(p,surface[i-1],surface[i])
		gap = minf(gap,p.distance_squared_to(edge))
	return gap if gap<=CUT_EDGE_REACH*CUT_EDGE_REACH else INF

func _solid_under(p:Vector2) -> int:
	if game.world.pan.water_ml>=80 or _lift_time>0: return 0
	var selected := 0
	var front := -1
	var nearest := INF
	for id in pieces:
		var part:Dictionary = pieces[id]
		if not is_instance_valid(part.body): continue
		var body:RigidBody2D = part.body
		if body.is_queued_for_deletion() or body.has_meta("liquid_state"): continue
		if not body.get_meta("enrolled",false) or body.turning or not body.holds_shape_for_turn(): continue
		# An exact hit always outranks the edge of a neighbouring piece.
		var gap := _edge_gap(p,part)
		if not is_finite(gap) or gap>nearest: continue
		if gap==nearest and part.art.get_index()<=front: continue
		# A neighbour above the sensor is still visible, but the lip cannot
		# catch it until turn_over and a real sweep can reach it again.
		if body.freeze or not game.world.pan.contains_food(body): continue
		if not _tap_support(p,part).is_finite(): continue
		nearest = gap
		front = part.art.get_index()
		selected = id
	return selected

# With the turner already picked up, a short tap lowers its lip under
# exactly one visible piece. A drag or a long hold is still a free stroke.
func _tap_support(p:Vector2,part:Dictionary) -> Vector2:
	var start := _head_point(p)
	var end := _head_point(p+_scoop_direction(p)*24.0)
	# A long thin piece can rest beyond the centre stop of the blade.
	# Let the leading edge reach it, without taking the wrist over the rim.
	if p.distance_to(CENTER)>LIP_RANGE:
		end = CENTER+(p-CENTER).limit_length(RIM-2.0)
	if Geometry2D.intersect_polygons(_blade_sweep(start,end),part.surface).is_empty():
		return Vector2.INF
	return end

func _turn_one(p:Vector2) -> void:
	if not _tap_id or _tap_start.distance_to(p)>DRAG_SLOP or _time-_tap_time>.38: return
	# The same bite must still be reachable. A few pixels of hand
	# tremor at the cut edge cannot retarget the neighbouring slice.
	if _time-float(_last_flip.get(_tap_id,-1.0))<.48: return
	if _solid_under(p)!=_tap_id:
		if _solid_under(_tap_start)!=_tap_id: return
		p = _tap_start
	var part:Dictionary = pieces[_tap_id]
	var body:RigidBody2D = part.body
	var edge := _tap_support(p,part)
	if not edge.is_finite(): return
	body.turn_over(game.world,38.0,_separate_lane(part))
	if not body.turning: return
	# FoodBody changes contact_face only at the apex of a real turn.
	game.world.reactions.stir(body,4.0,false,true)
	part.stuck = 0.0
	_last_flip[_tap_id] = _time
	_last_support = _lip_under_edge(edge,part)
	_support_until = _time+LIFT_DWELL-.046
	_lift_time = LIFT_DWELL
	_scoop_time = .12
	_contact_face.clear()
	game.world.audio.play_effect("toss",.40)

func _gui_input(event: InputEvent) -> void:
	if _leaving: return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			if not cancel_turner() and not game.prep.cancel(): leave()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			# A short drag can have just a press and a release between frames.
			# Lost focus, right-click and the return button cancel without a sweep.
			var radius:float = event.position.distance_to(CENTER)
			var rim_band:bool = radius>LIP_RANGE and radius<RIM+HEAD_HALF.x*.5
			if _keep_grip and event.pressed:
				# Starting a return stroke just outside the lip is a reach.
				# The blade may not push until it crosses the inner boundary.
				if rim_band and (radius>=RIM or not _solid_under(event.position)):
					_track_aim(event.position)
					_grip_cursor = event.position
					_resume_grip()
					_hover_carry = false
					accept_event()
					return
				stop_gesture()
				if event.position.distance_to(CENTER)<RIM:
					_keep_grip = true
					_return_time = 0.0
					_follow_head(_head_point(event.position),true)
					_tap_start = event.position
					_tap_time = _time
					_tap_id = _solid_under(event.position)
				accept_event()
				return
			if not event.pressed and not event.canceled and _lifting and (rim_band or _picked_at.distance_to(event.position)<DRAG_SLOP):
				# Releasing a towel pickup at the rim keeps the tool raised.
				# Aim with the actual release even when no motion was delivered.
				_grip_cursor = event.position
				_track_aim(event.position)
				_update_carry()
				_hover_carry = true
				_keep_grip = true
				_picked_at = Vector2.INF
				accept_event()
				return
			if not event.pressed and not event.canceled:
				# A flick can arrive without motion packets between down and up.
				if _tap_id and event.position.distance_to(_tap_start)>DRAG_SLOP: _tap_id = 0
				_start_direct_drag(event.position)
			if not event.pressed and not event.canceled and _last.is_finite():
				if _lifting: _lower_turner(event.position)
				if not _lifting:
					_follow_head(_head_point(event.position))
			# Forgive an overshoot of half a blade at the rim. Deliberately
			# releasing on the cloth or cancelling still puts the tool away.
			if _tap_id and not event.pressed and not event.canceled: _turn_one(event.position)
			var resume:bool = _keep_grip and not event.pressed and not event.canceled and radius<RIM+HEAD_HALF.x*.5
			stop_gesture(not event.pressed and not event.canceled)
			if resume:
				_keep_grip = true
				_grip_cursor = event.position
				_track_aim(event.position)
				_released_at = event.position
			if event.pressed and _tool_hit(event.position):
				_pick_up(event.position)
			elif event.pressed and event.position.distance_to(CENTER)<RIM:
				_pan_press = event.position
			# Only the movable kitchen has a worktop to return to by its handle.
			elif event.pressed and not is_instance_valid(game.service) and Rect2(1170,390,372,93).has_point(event.position):
				leave()
		accept_event()
	elif event is InputEventMouseMotion:
		if _tap_id and event.position.distance_to(_tap_start)>DRAG_SLOP: _tap_id = 0
		if not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if _hover_carry or (_keep_grip and _dwell>0):
				# Above the towel and pan a loose hand follows the mouse.
				# A move over the bottom gutter or burner isn't an aim.
				# Keep the last pose instead of pinning it to the near rim.
				var in_reach:bool = event.position.distance_to(CENTER) <= RIM+DRAG_SLOP
				var by_cloth:bool = event.position.x < CENTER.x-LIP_RANGE and event.position.y < PAN_ACTIONS_AT.y
				if not in_reach and not by_cloth:
					_track_aim(Vector2.INF)
					accept_event()
					return
				_track_aim(event.position)
				_grip_cursor = event.position
				if _hover_carry:
					_update_carry()
				elif _released_at.distance_to(_grip_cursor) >= DRAG_SLOP:
					_resume_grip()
				accept_event()
				return
			if _last.is_finite() or _pan_press.is_finite(): stop_gesture()
			# A single motion over the handle during its return may be the
			# last packet before the mouse stops. Pulse only after it lands.
			var over_tool := _tool_hit(event.position)
			_set_hover(_return_time<=0.0 and over_tool)
			_hover_on_landing = _return_time>0.0 and over_tool
			return
		_start_direct_drag(event.position)
		if not _last.is_finite(): return
		if _lifting:
			_lower_turner(event.position)
			if _lifting:
				accept_event()
				return
		_follow_head(_head_point(event.position))
		accept_event()

func _lower_turner(cursor:Vector2) -> void:
	if cursor.distance_to(CENTER)>LIP_RANGE:
		_grip_cursor = cursor
		_update_carry()
		return
	# A drag straight from the towel may have no intermediate move.
	# Only the segment after crossing the inner rim can reach food.
	# _last is the projected center of the lifted blade. Only the lip
	# follows the pointer, so the previous pointer defines rim entry.
	var entry := Geometry2D.segment_intersects_circle(_grip_cursor,cursor,CENTER,LIP_RANGE)
	_lifting = false
	# Reaching the cooking surface from the towel is a pickup too. A quick
	# stroke started directly in the pan remains a one-shot shortcut.
	_keep_grip = true
	_follow_head(_grip_cursor.lerp(cursor,entry) if entry>=0.0 else _head_point(cursor),true)

# Hold the last short stretch of *real* contact. A curve can start by
# pushing sideways, then lift as the cook turns their wrist. Slow movement
# and stationary jitter cannot accumulate into a delayed launch.
func _load_bite(id:int, edge:Vector2, step:Vector2, center:Vector2) -> bool:
	var load_path:Dictionary = _loads.get(id,{})
	if load_path.is_empty() or _time-load_path.at>.115:
		load_path = {"at":_time,"path":[],"under":-1.0,"cross":0.0,"rise":0.0,"turn_until":-1.0,"straight_y":INF}
		_loads[id] = load_path
	load_path.at = _time
	var path:Array = load_path.path
	if path.is_empty() or path[-1].t!=_time:
		path.append({"t":_time,"delta":step})
	else:
		path[-1].delta += step
	while path.size()>1 and _time-path[0].t>.155:
		path.pop_front()
	# The shoulder and corners may push; to scoop, the middle of the blade
	# must actually pass under this bite. Use the same projected heading.
	var toward := _scoop_direction(edge)
	var offset := center-edge
	if absf(toward.cross(offset))<68.0 and absf(toward.dot(offset)+24.0)<67.0:
		load_path.under = _time
	# Allow a deliberate, slower scoop. Slide underneath, then tip the
	# wrist up. Keep this hooked motion independent of a direct lift.
	if absf(step.x)>absf(step.y)*1.45:
		load_path.cross = clampf(load_path.cross+step.x,-50.0,50.0)
		if absf(load_path.cross)>31.0:
			load_path.turn_until = _time+.55
		load_path.rise = 0.0
	elif step.y>0:
		load_path.cross = 0.0
		load_path.turn_until = -1.0
		load_path.rise = 0.0
	elif _time<load_path.turn_until and -step.y>absf(step.x)*1.2:
		# The turn window limits the pause before an upward move, not the
		# duration of a continuous scoop. Contact loss still clears this bite.
		load_path.rise -= step.y
		load_path.turn_until = maxf(load_path.turn_until,_time+.115)
	# Support a slow straight scoop as well as a flick. The lip has to
	# enter from the near half, then cross the original centre line while
	# carrying that same piece. Brushing a corner or reversing cannot load it.
	if step.y>0.0 or absf(offset.x)>HEAD_HALF.y*.78 or (-step.y<=absf(step.x)*1.7 and absf(step.x)>2.5):
		load_path.straight_y = INF
	elif is_inf(load_path.straight_y) and step.y<0.0 and edge.y>center.y+8.0:
		load_path.straight_y = edge.y
		load_path.centre_y = center.y
	if _time-load_path.under>.095 or step.y>=0.0: return false
	var delta := Vector2.ZERO
	for entry in path: delta += entry.delta
	if delta.y < -7.0: _scoop_time = .14
	var elapsed := maxf(.016,_time-float(path[0].t)+get_process_delta_time())
	if is_finite(load_path.straight_y) and load_path.straight_y-edge.y>=72.0 and edge.y<load_path.centre_y-10.0 and offset.y>=-24.0:
		return true
	return load_path.rise>=42.0 or (-delta.y>=LIFT_RISE and delta.length()>=LIFT_TRAVEL and delta.length()/elapsed>LIFT_SPEED)

func _contact_heat(record:Dictionary, dt:float) -> void:
	# Adhesion is local to the dry face. Oil under this bite or on its
	# surface releases it. Lifting and scraping also break the contact.
	var food:RigidBody2D = record.body
	var state:Dictionary = food.get_meta("thermal",{})
	var sticky := float(record.get("stuck",0.0))
	if state.is_empty() or not food.get_meta("enrolled",false) or food.get("turning")==true:
		record.stuck = 0.0
		return
	var mixture:Dictionary = food.get_meta("surface_sauce",{}).get("composition_ml",{})
	var oiled := float(mixture.get("oil",0.0))+float(mixture.get("sesame_oil",0.0))+float(mixture.get("butter",0.0))>.08
	for pool in _oil_spots:
		if record.bounds.grow(46).has_point(pool):
			oiled = true
			break
	var temperature := float(state.faces_c[int(state.contact_face)])
	if oiled or game.world.pan.water_ml>=12.0 or temperature<64:
		record.stuck = move_toward(sticky,0.0,dt*4.0)
		return
	var food_id:String = food.get_meta("id","")
	var adhesive := food_id in ["egg","fish","salmon","potato","cheese","noodles","tomato","tofu","chicken","pork","beef"]
	var rate := (.43 if adhesive else .21)*smoothstep(64.0,121.0,temperature)
	record.stuck = minf(1.0,sticky+rate*dt)
	if sticky<.68 and record.stuck>=.68 and not record.has("felt"):
		record.felt = true
		note("有点粘锅，添点油","Sticking. Add oil.")

func _pull_neighbours(bite:Dictionary, travel:Dictionary, push:Vector2) -> void:
	# Soft surfaces clump where their actual painted footprints touch.
	# The turner can still separate a pair by pushing between them.
	if float(bite.get("stuck",0.0))<.18: return
	for other:Dictionary in pieces.values():
		if not is_instance_valid(other.body): continue
		var food:RigidBody2D = other.body
		if travel.has(food.get_instance_id()) or food.get("turning")==true: continue
		if float(other.get("stuck",0.0))<.18 or not bite.bounds.intersects(other.bounds): continue
		if Geometry2D.intersect_polygons(bite.surface,other.surface).is_empty(): continue
		other.pending = (Vector2(other.pending)+push*.44).limit_length(28.0)

# A warm slice can shrink clear of the other body for just one tick. Check
# the space the rising slice will cross, not only contacts from the last tick.
func _side_bounds(body:RigidBody2D) -> Rect2:
	var hull:PackedVector2Array = body.get_meta("fragment_polygon", PackedVector2Array())
	return _bounds(body.transform * hull) if not hull.is_empty() else Rect2(body.position,Vector2.ZERO)

# The solver sees just a side section. An upper body resting on another
# in that section can have an entirely clear footprint on the actual pan.
# Only a settled support can stand in for metal, never an airborne slice.
func _clear_underneath(body:RigidBody2D, contacts:Array) -> bool:
	var current:Dictionary = pieces.get(body.get_instance_id(),{})
	if not current.has("bounds") or not current.bounds.has_area(): return false
	var supported := false
	for other in contacts:
		if not is_instance_valid(other) or other.is_queued_for_deletion(): continue
		var base:Dictionary = pieces.get(other.get_instance_id(),{})
		if base.is_empty() or other.position.y<=body.position.y or other.has_meta("liquid_state"): continue
		if not base.has("bounds") or not base.bounds.has_area(): return false
		if current.bounds.intersects(base.bounds) and not Geometry2D.intersect_polygons(current.surface,base.surface).is_empty():
			return false
		if not other.turning and not other.freeze and other.get_meta("enrolled",false) and absf(other.linear_velocity.y)<18.0:
			supported=true
	return supported

# The original stove is a side view. Two pieces can still support one
# another there after a long horizontal push has separated their footprints.
# Only the actual lift can use the free axis. A visible stack still blocks it.
func _separate_lane(record:Dictionary) -> bool:
	var separated := false
	var body:RigidBody2D = record.body
	var touching := body.get_colliding_bodies()
	# FoodBody limits launch to 320 upwards and 32 across for at most
	# .58 s. Under gravity the undamped apex is less than 53 units away.
	var corridor := _side_bounds(body).grow_individual(19.0,53.0,19.0,0.0)
	for part:Dictionary in pieces.values():
		# Physics can consume a seasoning drop just before the next pan redraw.
		if not is_instance_valid(part.body): continue
		var other:RigidBody2D = part.body
		if other==body or other.is_queued_for_deletion() or other.has_meta("liquid_state") or other.position.y>=body.position.y: continue
		if not touching.has(other) and not corridor.intersects(_side_bounds(other),true): continue
		# When the overhead footprints really do overlap, keep the physical
		# stack. Otherwise the extra height axis must also cover take-off.
		if not Geometry2D.intersect_polygons(record.surface,part.surface).is_empty(): return false
		separated = true
	return separated

func _sweep(a: Vector2,b: Vector2) -> void:
	var step := b-a
	var length := step.length()
	if length<.5: return
	# The lip is supporting the piece in the air. It cannot scrape a
	# second piece on the bottom until it comes down or a new press begins.
	if _last_support.is_finite() and _lift_time>.14:
		_contact_face.clear()
		return
	var w = game.world
	var direction := step/length
	var shaft := Vector2.RIGHT.rotated(_turner_angle(a))
	_stroke_roll = PUSH_ROLL + direction.dot(shaft.orthogonal())*.07
	# Keep one bounded physical push per body and tick, but measure the
	# actual path under each slice. A long flick must not claim the whole
	# pan as contact or lose all travel beyond its first 68 pixels.
	var segments := ceili(length/CONTACT_SAMPLE)
	var increment := step/float(segments)
	var sample := length/float(segments)
	var contact := false
	var tick := Engine.get_physics_frames()
	var candidates: Array[Dictionary] = []
	for id in pieces:
		var record: Dictionary = pieces[id]
		if not is_instance_valid(record.body):
			_loads.erase(id)
			continue
		var body: RigidBody2D = record.body
		if body.freeze or body.get("turning")==true or not body.get_meta("enrolled",false) or not w.pan.contains_food(body):
			_loads.erase(id)
			continue
		candidates.append(record)
	var travel := {}
	# The lip can reach and leave a slice within a single device packet.
	# Keep the crossing even if the final sample is past the lifted bite.
	var lifted := {}
	var contact_at_lift := {}
	var caught: Array[int] = []
	# Each pair of neighbours shares the same six projected points. Keep
	# every sample and reject only provably disjoint bounds before clipping.
	var face := _contact_face
	if candidates.is_empty(): face = PackedVector2Array()
	elif face.is_empty(): face = _blade_face(a)
	for i in segments:
		if candidates.is_empty(): break
		var edge := b if i==segments-1 else a+increment*(i+1)
		var next := _blade_face(edge)
		var blade := Geometry2D.convex_hull(face+next)
		face = next
		var bounds := _bounds(blade)
		caught.clear()
		for record in candidates:
			var id: int = record.body.get_instance_id()
			if not bounds.intersects(record.bounds,true) or Geometry2D.intersect_polygons(record.surface,blade).is_empty():
				_loads.erase(id)
				continue
			travel[id] = float(travel.get(id,0.0))+sample
			if _lift_time<.14 and not lifted.has(id) and not record.body.has_meta("liquid_state") and w.pan.water_ml<80.0:
				if _load_bite(id,edge,increment,record.art.position):
					lifted[id] = edge
					caught.append(id)
		# A single mouse packet can extend well beyond the point of
		# takeoff. Keep contacts through that sample, including simultaneous
		# touches, but don't push along the airborne tail of the stroke.
		if not caught.is_empty():
			var grounded := travel.duplicate()
			for id in caught: contact_at_lift[id] = grounded
	_contact_face = face
	# One turn of the wrist carries one bite. The shoulder can nudge
	# neighbouring slices, but only the one closest to the lip rides it.
	var rider := 0
	var nearest := INF
	for id in lifted:
		var bite:Dictionary = pieces[id]
		if _time-float(_last_flip.get(id,-1.0))<=.45 or not bite.body.has_method("turn_over"): continue
		if not bite.body.holds_shape_for_turn(): continue
		var at:Vector2 = bite.art.position
		var gap := at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at,a,b))
		if gap<nearest:
			rider = id
			nearest = gap
	if rider:
		travel = contact_at_lift[rider]
	for id in travel:
		var record: Dictionary = pieces[id]
		var body: RigidBody2D = record.body
		if record.get("push_tick",-1)!=tick:
			record.push_tick = tick
			record.push_travel = 0.0
		# A fast physical stroke may arrive as a single event. Cap the
		# impulse and stir work as before, but preserve some of the remaining
		# *contact* distance in the pan instead of letting the lip slip through.
		var previous:float = record.push_travel
		var distance:float = travel[id]
		var moved := minf(distance,maxf(0.0,MAX_PUSH_TRAVEL-previous))
		record.push_travel += distance
		var solid := not body.has_meta("liquid_state")
		if solid and moved>0:
			var stuck := float(record.get("stuck",0.0))
			record.stuck = maxf(0.0,stuck-moved/86.0)
			moved *= 1.0-.68*stuck
		if body.has_meta("thermal"):
			if moved>0.0: w.reactions.stir(body,moved/2.55,false,true)
			if solid and id==rider:
				var speed := length/maxf(.008,get_process_delta_time())
				body.turn_over(w,minf(MAX_PUSH_TRAVEL,speed/60.0),_separate_lane(record))
				_loads.erase(id)
				if body.get("turning"):
					_loads.clear()
					_last_flip[id] = _time
					_last_support = _head_point(record.art.position+_scoop_direction(lifted[id])*29.0)
					_support_until = _time+LIFT_DWELL
					_lift_time = LIFT_DWELL
					_contact_face.clear()
					w.audio.play_effect("toss",.40)
		# A reversal brakes the old glide even if all of this tick's travel
		# has already been spent. It doesn't grant extra work or impulse.
		var pending:Vector2 = record.pending
		if solid and pending.dot(direction)<0.0:
			pending = pending.slide(direction)
			record.pending = pending
		# Avoid a second kick after the pan has supplied the launch impulse.
		if body.get("turning")!=true and (moved>0.0 or (solid and previous<MAX_PUSH_TRAVEL+EXTRA_SLIDE)):
			var traction := clampf(.86-body.mass*.56,.51,.84)
			var sideways := .62*moved
			if solid:
				var passed := maxf(0.0,previous-MAX_PUSH_TRAVEL)
				var extra := minf(distance-moved,maxf(0.0,EXTRA_SLIDE-passed))
				sideways = .84*moved+.57*extra
			var step_push := direction*Vector2(sideways,moved)*traction
			if solid:
				# The outer part of the pan curves uphill. Ease only the outward
				# component of this contact. An inward stroke can gather a slice
				# immediately, without a spring pulling idle food to the centre.
				var radius:Vector2 = record.art.position-CENTER
				var normal := radius.normalized()
				var uphill := maxf(0.0,step_push.dot(normal))
				step_push -= normal*uphill*.8*smoothstep(RIM*.57,RIM*.91,radius.length())
				_pull_neighbours(record,travel,step_push)
			record.pending = (pending+step_push).limit_length(86.0 if solid else 62.0)
			var pos: Vector2 = w.pan.local_point(body.position)-Pan.CENTER
			var toward := direction.x*moved
			if toward*pos.x>0.0: toward *= 1.0-smoothstep(45.0,86.0,absf(pos.x))
			var lateral: float = body.linear_velocity.x-w.pan.rigid.linear_velocity.x
			var room := maxf(0.0,52.0-maxf(0.0,lateral*signf(toward)))
			# A slice far behind us in the overhead view can still rest on
			# this body in the side solver. The planar push above is enough
			# in that case. Sliding its support out would roll it away too.
			if not solid or (not is_zero_approx(toward) and not _separate_lane(record)):
				body.apply_central_impulse(Vector2(clampf(toward*.8,-room,room),0)*body.mass)
		if not contact and moved>0.0:
			var pressure := smoothstep(0.0,42.0,moved)
			w.audio.play_effect(w.audio.food_stir_profile(body),lerpf(.46,.65,pressure))
			w.audio.play_effect("stir_metal",lerpf(.22,.42,pressure))
			contact = true
	if _wet>0.0:
		var water_step := minf(length,MAX_PUSH_TRAVEL)
		_splash = minf(1.0,_splash+water_step*.013)
		w.pan.medium.stir(water_step*.3)
		if not contact: w.audio.play_effect("stir_water",.53)

func _draw_oil() -> void:
	var pools: Array[Dictionary] = []
	for drop in pieces.values():
		if drop.art.visible or not is_instance_valid(drop.body) or drop.body.is_queued_for_deletion(): continue
		var id: String = drop.body.get_meta("id","")
		var film: PackedVector2Array = drop.surface
		if film.size()<4 or id not in ["oil","sesame_oil"]: continue
		# Remove the repeated closing vertex of the hull. A disjoint pair
		# or an outline with a hole must not fill the dry area between them.
		film = film.slice(0,film.size()-1)
		for i in range(pools.size()-1,-1,-1):
			if pools[i].id != id: continue
			var union := Geometry2D.merge_polygons(pools[i].shape,film)
			if union.size()!=1: continue
			film = union[0]
			pools.remove_at(i)
		var tint := Color.from_string(str(drop.body.get_meta("definition",{}).get("color","e2b452")),Color("e2b452"))
		pools.append({"shape":film,"tint":tint,"id":id})
	for pool in pools:
		var shape: PackedVector2Array = pool.shape
		var tint: Color = pool.tint
		draw_colored_polygon(shape,Color(tint,.37))
		var glint := Color(tint.lightened(.60),.76)
		var bounds := Rect2(shape[0],Vector2.ZERO)
		for p in shape: bounds = bounds.expand(p)
		var center := bounds.get_center()
		for i in shape.size():
			var a := shape[i-1]
			var b := shape[i]
			var edge := ((a+b)*.5-center)/bounds.size
			if edge.y<-.25 and edge.x<-.08:
				draw_line(a.lerp(center,.07),b.lerp(center,.07),glint,2.5,true)
			elif edge.y>.33:
				draw_line(a,b,Color(tint,.50),1.6,true)

func _draw_burner() -> void:
	if knob.level_index<=0 or _flood>0: return
	var power := float(knob.level_index)/3.0
	# The metal hides the jets. Only a low wash and the occasional tip
	# escape the gaps in the supports, with a dimmer halo at low heat.
	for arc:Vector2 in [Vector2(.17,.65),Vector2(.93,2.21),Vector2(2.49,3.79),Vector2(4.07,5.36),Vector2(5.64,6.10)]:
		var inner := PackedVector2Array()
		var outer := PackedVector2Array()
		var light := PackedColorArray()
		var fade := PackedColorArray()
		var steps := ceili((arc.y-arc.x)*58)
		for i in steps+1:
			var f := i/float(steps)
			var phi := lerpf(arc.x,arc.y,f)
			var axis := Vector2.from_angle(phi)
			var base := Vector2(797,436)+axis*Vector2(384,394)
			var flow := sin(phi*11.0+_time*4.6)*.16+.15*sin(phi*23.0-_time*6.8)
			var flame := pow(maxf(0,sin(phi*52+flow*2.0)),2.0)
			var intensity := smoothstep(0,.12,minf(f,1.0-f))*(.5+.42*power+flow)
			var length := (5.0+power*14.0)*(.58+.63*flame+flow)
			inner.append(base)
			outer.append(base+axis*length)
			light.append(Color(.16+.24*flame,.53+.20*flame,.78+.09*flame,.76*intensity))
			fade.append(Color(.35,.69,.88,0))
		outer.reverse()
		draw_polygon(inner+outer,light+fade)

func _draw_flood(frame:Vector2) -> void:
	# Reuse the painted rim and handle. Lift only the skillet, leaving the
	# stove and the fixed emergency controls in their original places.
	_spill.draw_pool(self,CENTER,_time)
	if _spill.pool_radius()<1: return
	var mask := PackedVector2Array()
	for i in 109:
		var phi := lerpf(.111,TAU-.111,i/108.0)
		mask.append(Vector2(797,436)+Vector2.from_angle(phi)*Vector2(383,393))
	mask.append_array(PackedVector2Array([Vector2(1191,394),Vector2(1491,389),Vector2(1520,395),Vector2(1537,414),Vector2(1539,442),Vector2(1529,468),Vector2(1506,480),Vector2(1191,479)]))
	var uv := PackedVector2Array()
	for p in mask: uv.append((p-(size-frame)*.5)/frame)
	draw_colored_polygon(Transform2D(0,_float_pan)*mask,Color.WHITE,uv,backdrop)

func _draw() -> void:
	if not backdrop: return
	var frame := backdrop.get_size()*maxf(size.x/backdrop.get_width(),size.y/backdrop.get_height())
	draw_texture_rect(backdrop,Rect2((size-frame)*.5,frame),false)
	if _flood>0: _draw_flood(frame)
	else: _draw_burner()
	if _wet>0.0:
		draw_set_transform(_float_pan)
		var broth: Color = game.world.pan.medium.appearance(game.world.pan.water_ml)
		broth.a = clampf(broth.a*(.62+.26*sqrt(_wet)),.15,.8)
		# At the brim the clear water reflects the same sky as the crest.
		# Let pigmented soups keep their own colour.
		var reflection := _brim*(1.0-smoothstep(.15,.54,broth.a))
		broth = broth.lerp(Color("91c3bb"),reflection*.34)
		var radius := _pool_radius()
		draw_circle(CENTER,radius,broth,true,-1,true)
		if radius>12:
			draw_arc(CENTER,radius-6,2.44,5.04,76,Color("b9e1d0",.17),10,true)
			draw_arc(CENTER,radius-4,3.43,4.92,48,Color("fff3cf",.55),3.6,true)
			draw_arc(CENTER,radius-6,.32,1.14,32,Color("f9f4d9",.28),4.2,true)
		for i in 4:
			var start := i*1.57+_time*.26
			if radius>33: draw_arc(CENTER,radius-12-i*5-sin(_time*3+i)*5,start,start+.58,18,Color(1,1,.9,.09+.21*_splash),3,true)
		draw_set_transform(Vector2.ZERO)
	_spill.draw_on(self,CENTER+_float_pan)
	_draw_oil()
	if game.world.pan.water_ml < 12.0:
		for record in pieces.values():
			var footprint: PackedVector2Array = record.surface
			if footprint.is_empty() or not is_instance_valid(record.body) or record.body.get("turning") == true: continue
			var bounds:Rect2 = record.bounds
			var at := Vector2(bounds.get_center().x, bounds.end.y - bounds.size.y*.08)
			var room := maxf(0.0, RIM - CENTER.distance_to(at) - 4.0)
			var width := minf(room, clampf(bounds.size.x*.38,12.0,64.0))
			Reactions.draw_food_juices(self,record.body,at,Vector2(width,width*.32))
	for record in pieces.values():
		if not is_instance_valid(record.body) or record.body.has_meta("liquid_state"): continue
		var outline: PackedVector2Array = record.outline
		if outline.size()<4: continue
		# Packed arrays are shared. Stripping a closing vertex from the live
		# outline every frame used to erase even the spatula's contact area.
		outline = outline.slice(0,outline.size()-1)
		# A lifted ingredient casts its shadow back onto the skillet. Its
		# shadow separates only after the rigid body has actually risen.
		var center: Vector2 = record.art.position+Vector2(3,6)
		var alpha := .13
		if record.body.get("turning") == true:
			var height := minf(record.body.height_above_pan(),42.0)
			var ground := center-CENTER+Vector2(.28,1.38)*height
			var projection := Transform2D(record.art.rotation,record.art.scale,0.0,Vector2.ZERO)
			center = CENTER+_inside_rim(ground,projection*outline)
			alpha = lerpf(.13,.062,smoothstep(0,27,height))
		draw_set_transform(center,record.art.rotation,record.art.scale)
		draw_colored_polygon(outline,Color(.07,.04,.02,alpha))
	draw_set_transform(Vector2.ZERO)

func _pool_radius() -> float:
	# A teaspoon of moisture collects at the bottom before covering the pan.
	return lerpf(193,365,sqrt(_fill))*sqrt(clampf(_wet/.24,0.0,1.0))

func _paint_surface() -> void:
	# A shallow wash over the submerged part joins the food to the liquid.
	# Its strength follows the quantity left, including after ladling.
	if _wet>0:
		var tint: Color = game.world.pan.medium.appearance(game.world.pan.water_ml)
		tint.a = .14*sqrt(_wet)
		_top.draw_circle(CENTER+_float_pan,_pool_radius(),tint,true,-1,true)
	if _wet>0 and _steam>0:
		for i in int(44*_steam):
			var phase := fposmod(_time*(.8+i%4*.13)+i*.31,1.0)
			var at := CENTER+Vector2.from_angle(i*2.39996)*minf(_pool_radius()*.83,94+i%9*20)
			_top.draw_arc(at,1+phase*(5+i%5),.1,5.4,14,Color(1,1,.88,(1.0-phase)*.7),1.9,true)
	if _steam>.01:
		for i in 7:
			var phase := fposmod(_time*.39+i*.371,1.0)
			var at := CENTER+Vector2.from_angle(i*2.4)*156-Vector2(0,phase*112)
			_top.draw_set_transform(at,sin(_time+i)*.45,Vector2(.77,1.33))
			for j in 5:
				_top.draw_circle(Vector2.ZERO,phase*45+19+j*8,Color(1,.95,.84,sin(PI*phase)*_steam*.027),true,-1,true)
		_top.draw_set_transform(Vector2.ZERO)
	# The crackle and bubbles share the same heat / moisture threshold.
	if _wet<.04:
		for record in pieces.values():
			if not is_instance_valid(record.body) or record.body.has_meta("liquid_state") or not record.body.get_meta("enrolled",false): continue
			var fry:float = game.world.reactions.activity(record.body).fry
			if fry<.08: continue
			var shape:PackedVector2Array = record.surface
			for i in mini(shape.size(),ceili(fry*9)):
				var phase := fposmod(_time*2.4+i*.37,1.0)
				var at := shape[(i*7+int(_time*2.4+i*.37))%shape.size()]
				_top.draw_arc(at,1.3+phase*4,0.4,5.6,10,Color(1,.88,.53,.68*(1-phase)),1.8,true)
	_paint_turner(_top,false)
	if _last.is_finite() and not _lifting:
		_unpainted = PackedVector2Array([_last])

func _paint_blade_under_food() -> void:
	if _turner_on_pan(): _paint_turner(_blade_below_food,true)

func _turner_on_pan() -> bool:
	return _under.is_finite() or (_last.is_finite() and not _lifting) or _finish_time>0.0 or _dwell>0.0

# A whole ingredient may cover the blade and part of the neck. Keep
# those first centimetres under it until the painted handle emerges.
func _shaft_start(hand:Hand) -> float:
	var seam := Hand.NECK
	while seam<Hand.TIP:
		var center := hand.face(Vector2(seam,0))
		var left := hand.face(Vector2(seam,-8))
		var right := hand.face(Vector2(seam,8))
		var cross_bounds := Rect2(left,Vector2.ZERO).expand(right).expand(center)
		var covered := false
		for id in pieces:
			var part:Dictionary = pieces[id]
			if not is_instance_valid(part.body) or not cross_bounds.intersects(part.bounds,true): continue
			if not part.art.visible or part.body.has_meta("liquid_state"): continue
			var hull:PackedVector2Array = part.surface
			if hull.size()<3: continue
			if (Geometry2D.is_point_in_polygon(center,hull) or Geometry2D.is_point_in_polygon(left,hull)
					or Geometry2D.is_point_in_polygon(right,hull)):
				covered = true
				break
		if not covered: return seam
		seam += 12.0
	return Hand.TIP

func _paint_turner(layer: Node2D, below_food: bool) -> void:
	if _tool == null: return
	# Both layers must agree on the same neck seam even during a fast turn.
	# Resolve it once per redraw, independently of which layer draws first.
	if _turner_on_pan():
		if _draw_hand == null:
			_draw_hand = _working_pose(_paint_contact())
			_painted_head = _draw_hand.origin
			_draw_seam = _shaft_start(_draw_hand)
		if below_food: _draw_hand.paint_shadow(layer,_tool,48.0*_lift_amount())
		_draw_hand.paint(layer,_tool,below_food,not below_food,_draw_seam)
		return
	var f := smoothstep(0,RETURN_SECONDS,_return_time)
	var hover := _hover_height/HOVER_HEIGHT if _return_time<=0 else 0.0
	var angle := lerp_angle(PARK_ANGLE,_return_angle,f)
	var arc := sin(PI*f)*smoothstep(16.0,270.0,_return_from.distance_to(PARK))
	var pitch := lerpf(REST_PITCH,_return_pitch,f)
	var roll := lerpf(REST_ROLL,_return_roll,f)
	_painted_head = (PARK+_float_tool).lerp(_return_from,f)
	if _lifting:
		_painted_head = _last
		angle = _carry_angle
		pitch = _carry_pitch
		roll = _carry_roll
	else:
		_painted_head.y -= arc*45.0+hover*HOVER_HEIGHT
	var hand := Hand.new(angle,pitch,roll,_painted_head)
	var above := maxf(hover*24.0,arc*82.0)
	if _lifting: above = lerpf(_pick_height/HOVER_HEIGHT*24.0,39.0,smoothstep(0.0,.105,_pick_time))
	hand.paint_shadow(layer,_tool,above)
	hand.paint(layer,_tool,true,true)
