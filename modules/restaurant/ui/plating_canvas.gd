extends Control
signal changed
signal status(message: String)
signal bottle_used(id: String, remaining_ml: float)
const Sprites := preload("res://modules/restaurant/assets/sprite_library.gd")
const Reactions := preload("res://modules/restaurant/world/cooking_reactions.gd")
const MAX_STROKES := 24
const POINTS_PER_STROKE := 24
const PLATE_WORLD_RADII := Vector2(100, 20)
const PLATE_RIM := .96
const CERAMIC_WELL := Vector2(.42,.40)
var game: Node
var render_only: = false
var mode := "move":
	set(value):
		if value == mode: return
		stop_gesture()
		mode = value
		queue_redraw()
var sauce_id: = "ketchup"
var selected: RigidBody2D
var dragging: = false
var drawing: = false
var _pointer: = Vector2.ZERO
var _grab_offset: = Vector2.ZERO
var _press_point := Vector2.ZERO
var _visuals: Dictionary = {}
var _stroke: Dictionary = {}
var squeeze_pressure: = 0.0
var _bottle_preview: Sprite2D
var _ceramic: Texture2D

func _ready() -> void :
	_ceramic = Sprites.gear(1)
	custom_minimum_size = custom_minimum_size.max(Vector2(680, 360))
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	var ink: = preload("res://modules/restaurant/world/plate_sauce.gd").new()
	ink.canvas = self
	ink.z_index = 2 # Finish the food surface, below the nozzle in hand.
	add_child(ink)
	# Container layout assigns the final size after _ready. Reproject existing
	# food then, otherwise opening the workbench places it at the top-left.
	resized.connect(func():
		stop_gesture()
		refresh_foods())
	refresh_foods()

func center() -> Vector2: return size * 0.5
func _ceramic_rect() -> Rect2:
	var space := size.max(Vector2.ONE)*Vector2(.96,.93)
	if _ceramic == null:return Rect2(center()-space*.5,space)
	return Sprites.fit(_ceramic,center(),space)

func radius() -> Vector2: return _ceramic_rect().size*CERAMIC_WELL
func presentation_data() -> Dictionary:
	if render_only and game._modal_kind == "dish_showcase":
		return game._last_dish.get("presentation", {})
	return game.session.presentation
static func _piece_outline(body: RigidBody2D) -> PackedVector2Array:
	var bounds: Rect2
	if body.has_meta("liquid_state"):
		var fill: Dictionary = body.get_meta("liquid_state")
		var spread := clampf(sqrt(float(fill.get("volume_ml",3.0))/3.0),.55,2.25)
		bounds = Rect2(-13*spread,-11*spread,26*spread,22*spread)
	else:
		var cut: PackedVector2Array = body.get_meta("fragment_polygon",PackedVector2Array())
		if body.get_meta("cut",false) and not cut.is_empty():return cut
		var definition: Dictionary = body.get_meta("definition",{})
		var id := Sprites.art_id(definition)
		var outline := Sprites.body_outline(id).duplicate()
		if not outline.is_empty():
			# Body outlines include their nominal kitchen scale.
			var kitchen_scale := Sprites.physical_art_scale(id)
			for i in outline.size():outline[i] /= kitchen_scale
			return outline
		bounds = Sprites.support_rect(id)
	return PackedVector2Array([bounds.position,Vector2(bounds.end.x,bounds.position.y),
		bounds.end,Vector2(bounds.position.x,bounds.end.y)])

func _fit_piece(record: Dictionary, target: Vector2) -> Vector2:
	# Solve how far the piece may travel along this radius before any point of
	# its painted footprint reaches the lip.
	var well := radius().max(Vector2.ONE)
	var desired := (target-center())/well
	var direction := desired.normalized()
	var limit := PLATE_RIM
	var transform: Transform2D = record.art.transform
	for vertex: Vector2 in record.outline:
		var point := transform.basis_xform(vertex)/well
		var parallel := point.dot(direction)
		var room := PLATE_RIM*PLATE_RIM-point.length_squared()+parallel*parallel
		limit = minf(limit,sqrt(maxf(room,0.0))-parallel)
	return center()+direction*well*clampf(desired.length(),0.0,maxf(limit,0.0))

func _commit_piece_position(record: Dictionary, point: Vector2) -> void:
	var body: RigidBody2D = record.body
	var pose: Vector2 = game.world.plate.center + (point-center())/radius().max(Vector2.ONE)*PLATE_WORLD_RADII
	body.position = pose

# A second view owns paint only. Temperature, coating, cuts and mass always
# belong to the same bodies, whether in the skillet, on the plate or on film.
static func copy_paint(source: Node2D) -> Node2D:
	var art := Node2D.new()
	art.set_script(source.get_script())
	for property in source.get_property_list():
		if str(property.name) in ["definition", "cut", "heat", "softness", "thermal", "coating", "shadows", "polygon", "art_offset", "dispense_mode", "liquid_state", "cut_style", "cut_variant", "source_fraction"]:
			art.set(property.name, source.get(property.name))
	return art

func refresh_foods() -> void :
	for body in game.world._foods.get_children():
		if body.is_queued_for_deletion() or not body.get_meta("plated", false) or not body.get_meta("enrolled", false): continue
		var id: int = body.get_instance_id()
		if not _visuals.has(id):
			var source: Node2D = body.get_node_or_null("FoodArt")
			if source == null: source = body.get_node_or_null("SauceBlob")
			if source == null: continue
			var art := copy_paint(source)
			var is_sauce: bool = body.has_meta("liquid_state")
			art.z_index = 0 if is_sauce else 1
			add_child(art)
			_visuals[id] = {"body": body, "art": art, "outline":_piece_outline(body),
				"base_scale":source.scale*(1.25 if is_sauce else 2.35)}
	for id in _visuals.keys():
		var record: Dictionary = _visuals[id]
		if not is_instance_valid(record.body) or not record.body.get_meta("plated", false):
			record.art.queue_free()
			_visuals.erase(id)
		else:
			var p: Vector2 = (record.body.position - game.world.plate.center) / PLATE_WORLD_RADII
			record.art.scale = record.base_scale*maxf(radius().x/320.0,.001)
			record.art.rotation = record.body.rotation
			record.art.position = _fit_piece(record,center()+p*radius())
	_order_pieces()
	queue_redraw()

func _order_pieces() -> void:
	# Pick and paint by the same depth. A piece cannot be grabbed through the one above it.
	var ordered := _visuals.values()
	ordered.sort_custom(func(a, b):
		if a.art.z_index != b.art.z_index: return a.art.z_index < b.art.z_index
		if not is_equal_approx(a.art.position.y, b.art.position.y): return a.art.position.y < b.art.position.y
		return a.art.get_instance_id() < b.art.get_instance_id())
	for record in ordered: move_child(record.art, get_child_count() - 1)

func add_to_plate(body: RigidBody2D) -> void :
	if not is_instance_valid(body) or not body.get_meta("enrolled", false): return
	var added := not bool(body.get_meta("plated",false))
	if added:
		game.world.leave_pan_residue(body)
		var is_sauce: bool = body.has_meta("liquid_state")
		var index := 0
		for record in _visuals.values():
			if is_instance_valid(record.body) and record.body.get_meta("plated", false) and record.body.has_meta("liquid_state") == is_sauce:
				index += 1
		body.set_meta("plated", true)
		body.set_meta("container_location", "plate")
		body.freeze = true
		body.linear_velocity = Vector2.ZERO
		body.angular_velocity = 0.0
		var solid_places := [Vector2(-27, -5), Vector2(13, -6), Vector2(-3, 6), Vector2(36, 4), Vector2(-43, 5), Vector2(24, 7), Vector2(-19, -11), Vector2(6, -11)]
		var sauce_places := [Vector2(-48, 10), Vector2(-27, 10), Vector2(-6, 11), Vector2(16, 10), Vector2(38, 9), Vector2(53, 6), Vector2(-57, 2), Vector2(56, -3)]
		var places: Array = sauce_places if is_sauce else solid_places
		var placement: Vector2 = places[index % places.size()]
		if index >= places.size(): placement += Vector2((index / places.size()) % 3 - 1, (index / places.size()) % 2) * 3.0
		body.position = game.world.plate.center + (placement / PLATE_WORLD_RADII).limit_length(0.72) * PLATE_WORLD_RADII
		game.world._update_plated_flag()
		game.world.audio.play_effect("drop")
	selected = body
	refresh_foods()
	if added and _visuals.has(body.get_instance_id()):
		var record: Dictionary = _visuals[body.get_instance_id()]
		_commit_piece_position(record,record.art.position)
	_commit_layout()

func _gui_input(event: InputEvent) -> void :
	if render_only: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_pointer = event.position
		if ((event.position - center()) / radius()).length() > 1: return
		if mode == "sauce":
			var bottle: RigidBody2D = game._plating_bottle(sauce_id)
			if bottle == null or float(bottle.get_meta("remaining_ml", 0.0)) <= 0.001:
				status.emit("先从调料架取出有余量的酱瓶，再给成品淋酱。")
				return
			if game.session.presentation.get("strokes", []).size() >= MAX_STROKES:
				status.emit("成品最多保留 24 笔酱汁，可清除后重淋。")
				return
			drawing = true
			_stroke = {}
			_show_bottle()
		else:
			selected = null
			var ordered := _visuals.values()
			ordered.sort_custom(func(a, b): return a.art.get_index() > b.art.get_index())
			for record in ordered:
				var source: Node2D = record.body.get_node_or_null("FoodArt")
				if source == null: source = record.body.get_node_or_null("SauceBlob")
				if source == null: continue
				var art_point: Vector2 = record.art.transform.affine_inverse() * event.position
				var world_point: Vector2 = game.world.to_local(source.to_global(art_point))
				if game.world.food_hit(record.body, world_point):
					selected = record.body
					break
			if is_instance_valid(selected):
				dragging = true
				_press_point = event.position
				_grab_offset = _visuals[selected.get_instance_id()].art.position - event.position
			queue_redraw()
		accept_event()
	elif not dragging and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		rotate_selected(0.15 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -0.15)
		accept_event()

func _input(event: InputEvent) -> void :
	if render_only or not is_visible_in_tree(): return
	if event is InputEventMouseMotion and (dragging or drawing):
		_pointer = get_global_transform_with_canvas().affine_inverse() * event.position
		if drawing:
			if is_instance_valid(_bottle_preview): _bottle_preview.position = _pointer
			if not _over_dish():
				_stroke = {}
				game.world.audio.ui_dispense_mode = ""
		if dragging and is_instance_valid(selected) and _pointer.distance_to(_press_point) > 4.0:
			var record: Dictionary = _visuals.get(selected.get_instance_id(),{})
			if not record.is_empty():
				record.art.position = _fit_piece(record,_pointer+_grab_offset)
				_order_pieces()
				queue_redraw()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and (dragging or drawing):
		var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if dragging and is_instance_valid(selected) and not event.canceled and point.distance_to(_press_point) > 4.0:
			var record: Dictionary = _visuals.get(selected.get_instance_id(), {})
			if not record.is_empty():
				_commit_piece_position(record, _fit_piece(record, point + _grab_offset))
				_commit_layout()
		stop_gesture()
		get_viewport().set_input_as_handled()
	elif dragging and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		stop_gesture()
		get_viewport().set_input_as_handled()

func _over_dish() -> bool:
	# Keep the whole drop inside the rim, without moving it away from the nozzle.
	return ((_pointer - center()) / (radius() - Vector2(24, 20))).length_squared() <= 1.0

func _show_bottle() -> void:
	if not game.context.get("food_truck", false) or sauce_id not in ["ketchup", "mustard"]: return
	if not is_instance_valid(_bottle_preview):
		_bottle_preview = Sprite2D.new()
		_bottle_preview.name = "PouringBottle"
		_bottle_preview.centered = false
		_bottle_preview.z_index = 3
		add_child(_bottle_preview)
	_bottle_preview.texture = preload("res://modules/restaurant/assets/truck_art.gd").texture(sauce_id)
	var tex_size := _bottle_preview.texture.get_size()
	# The ketchup nozzle points up on the supplied drawing, the mustard cap down.
	var nozzle := Vector2(.405, .012) if sauce_id == "ketchup" else Vector2(.59, .988)
	_bottle_preview.offset = -nozzle * tex_size
	_bottle_preview.scale = Vector2.ONE * (108.0 / tex_size.y)
	_bottle_preview.rotation = .45 - PI if sauce_id == "ketchup" else .45
	_bottle_preview.position = _pointer
	_bottle_preview.show()

func _process(delta: float) -> void :
	if render_only: return
	if not is_visible_in_tree():
		stop_gesture()
		return
	var flowing := drawing and _over_dish()
	squeeze_pressure = move_toward(squeeze_pressure, 1.0 if flowing else 0.0, delta * (3.2 if flowing else 5.0))
	if flowing:
		var p := (_pointer - center()) / radius()
		var xy := [snappedf(p.x, 0.001), snappedf(p.y, 0.001)]
		var points: Array = _stroke.get("points", [])
		var extend_line := points.is_empty() or Vector2(points[-1][0], points[-1][1]).distance_to(p) > 0.025
		if extend_line and points.size() >= POINTS_PER_STROKE:
			# Keep the last point when a continuous squeeze needs another segment.
			points = [points[-1]]
			_stroke = {}
		if _stroke.is_empty() and game.session.presentation.get("strokes", []).size() >= MAX_STROKES:
			stop_gesture()
			status.emit("成品最多保留 24 笔酱汁，可清除后重淋。")
			return
		var amount: float = game._dispense_plating_sauce(sauce_id, delta * lerpf(2.0, 18.0, squeeze_pressure))
		if amount <= 0:
			stop_gesture()
			var bottle: RigidBody2D = game._plating_bottle(sauce_id)
			if bottle == null or float(bottle.get_meta("remaining_ml", 0.0)) <= .001:
				status.emit("这瓶酱已经挤完了。")
			else:
				status.emit("盘里的酱已经有 120 ml 了。")
			return
		if _stroke.is_empty():
			_stroke = {"id": sauce_id, "color": game._definition(sauce_id).get("color", "d96143"), "width": 4.0, "points": points, "amount_ml": 0.0, "pressure_samples": [], "colour_model": "weighted_srgb_visual_approximation"}
			if not game.session.presentation.has("strokes"): game.session.presentation["strokes"] = []
			game.session.presentation.strokes.append(_stroke)
		_stroke.amount_ml = float(_stroke.amount_ml) + amount
		_stroke.pressure_samples.append(snappedf(squeeze_pressure, 0.01))
		if _stroke.pressure_samples.size() > 48: _stroke.pressure_samples.pop_front()
		if extend_line: points.append(xy)
		_stroke.width = clampf(3.0 + squeeze_pressure * 13.0 + sqrt(float(_stroke.amount_ml)) * 0.8, 3.0, 24.0)
		game.world.audio.ui_dispense_mode = game.world.get_dispense_mode(game._definition(sauce_id))
		game.world.audio.ui_dispense_id = sauce_id
		game.world.audio.ui_pressure = squeeze_pressure
		changed.emit()
	elif drawing: game.world.audio.ui_dispense_mode = ""

func rotate_selected(by: float) -> void :
	if is_instance_valid(selected):
		selected.rotation += by
		refresh_foods()
		var record: Dictionary = _visuals.get(selected.get_instance_id(),{})
		if not record.is_empty():_commit_piece_position(record,record.art.position)
		_commit_layout()

func _commit_layout() -> void :
	for item in game.session.dish:
		var record: Dictionary = _visuals.get(int(item.get("physics_id", 0)), {})
		if not record.is_empty():
			var p: Vector2 = (record.body.position - game.world.plate.center) / PLATE_WORLD_RADII
			item["plate_position"] = [snappedf(p.x, 0.001), snappedf(p.y, 0.001)]
			item["plate_rotation"] = snappedf(record.body.rotation, 0.001)
	changed.emit()

func clear_sauce() -> void :
	stop_gesture()
	for garnish in game.session.garnishes:
		game.session.plating_waste_ml += maxf(0.0, float(garnish.get("amount_ml", 0.0)))
	game.session.garnishes.clear()
	game.session.presentation.erase("strokes")
	changed.emit()
	queue_redraw()

func stop_gesture() -> void :
	var was_dragging := dragging
	drawing = false
	dragging = false
	_stroke = {}
	if is_instance_valid(_bottle_preview): _bottle_preview.hide()
	if is_instance_valid(game): game.world.audio.ui_dispense_mode = ""
	if was_dragging and is_inside_tree() and not is_queued_for_deletion(): refresh_foods()

func _notification(what: int) -> void :
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT: stop_gesture()
func _exit_tree() -> void : stop_gesture()

func _draw() -> void :
	if render_only and game._modal_kind != "dish_showcase":
		draw_texture_rect(preload("res://modules/restaurant/assets/truck_art.gd").texture("worktop"), Rect2(Vector2.ZERO, size), false)
	var presentation := presentation_data()
	if str(presentation.get("vessel", "plate")) == "bowl":
		# Match the glazed rim and brush grain of the authored ceramic.
		# The second, lower rim is the wall of the deep bowl.
		var rim := _ceramic_rect()
		var recess := Vector2(0,rim.size.y*.043)
		var well := radius()
		if _ceramic:
			draw_texture_rect(_ceramic,Rect2(rim.position+recess,rim.size),false,Color("a99783"))
			draw_texture_rect(_ceramic,rim,false)
		_ellipse(center(),well,Color(.43,.29,.15,.23))
		_ellipse(center()+recess*.32,well*.95,Color(.62,.47,.26,.23))
		var broth_ml := float(presentation.get("broth_ml", 0.0))
		if broth_ml > 0.001:
			var fill := clampf(broth_ml / 750.0, 0.0, 1.0)
			var broth := preload("res://modules/restaurant/domain/broth_appearance.gd").colour(presentation.get("broth_appearance", {}), broth_ml)
			var surface := well*lerpf(.82,.975,sqrt(fill))
			var mid := center()+recess*.38
			_ellipse(mid,surface,broth)
			# Edge refraction and a broken window reflection. Use relative
			# coordinates so the dish photograph has the same surface.
			draw_set_transform(mid,0,Vector2(1,surface.y/surface.x))
			draw_arc(Vector2.ZERO,surface.x*.97,3.32,5.64,48,Color(.44,.24,.09,.20),surface.x*.045,true)
			draw_arc(Vector2.ZERO,surface.x*.90,.41,1.33,26,Color(1,.95,.75,.51),surface.x*.019,true)
			draw_arc(Vector2.ZERO,surface.x*.91,1.46,1.59,8,Color(1,.95,.75,.62),surface.x*.022,true)
			draw_set_transform(Vector2.ZERO)
	else:
		var ceramic := _ceramic_rect()
		var outer := ceramic.size*.5
		_ellipse(center()+Vector2(0,9),outer*.96,Color(0.28,0.20,0.11,0.20))
		if _ceramic:draw_texture_rect(_ceramic,ceramic,false)
		else:_ellipse(center(),outer,Color("f4e9d0"))
	# Read from the plated bodies. Shadows move with the player's arrangement
	# and don't invent any pieces for the receipt photo.
	for record in _visuals.values():
		if not is_instance_valid(record.body) or record.body.has_meta("liquid_state"):continue
		var footprint: PackedVector2Array = record.outline
		var trans: Transform2D = record.art.transform
		var bounds := Rect2(trans*footprint[0],Vector2.ZERO)
		for vertex in footprint: bounds = bounds.expand(trans*vertex)
		var emphasis := .08 if selected==record.body and not render_only and mode=="move" else .055
		var shade := Vector2(maxf(2.0,bounds.size.x*.36),maxf(1.5,bounds.size.y*.13))
		var contact := bounds.get_center()+Vector2(1.5,bounds.size.y*.16)
		_ellipse(contact,shade*1.16,Color(.25,.16,.09,emphasis*.55))
		_ellipse(contact,shade,Color(.25,.16,.09,emphasis))
		if float(presentation.get("broth_ml", 0.0)) <= .001:
			var margin := (1.0-((contact-center())/radius()).length())*radius().y
			var spread := minf(margin, bounds.size.x*.36)
			Reactions.draw_food_juices(self,record.body,contact,Vector2(spread,spread*.32))

func _ellipse(at: Vector2, r: Vector2, color: Color) -> void :
	var points: = PackedVector2Array()
	for i in range(64): points.append(at + Vector2.from_angle(i * TAU / 64.0) * r)
	draw_colored_polygon(points, color)
