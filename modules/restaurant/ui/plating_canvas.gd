extends Control
signal jar_cancelled
signal changed
signal status(message: String)
signal bottle_used(id: String, remaining_ml: float)
signal mode_changed(value: String)
const Held = preload("res://modules/restaurant/ui/held_seasoning.gd")
const Sprites := preload("res://modules/restaurant/assets/sprite_library.gd")
const Reactions := preload("res://modules/restaurant/world/cooking_reactions.gd")
const Contact := preload("res://modules/restaurant/ui/plate_contact.gd")
const MAX_STROKES := 24
const POINTS_PER_STROKE := 24
const PLATE_WORLD_RADII := Vector2(100, 20)
const PLATE_RIM := .96
const CERAMIC_WELL := Vector2(.45,.425)
var game: Node
var render_only: = false
var mode := "move":
	set(value):
		if value == mode: return
		stop_gesture()
		mode = value
		mode_changed.emit(value)
		queue_redraw()
var sauce_id: = "ketchup"
var selected: RigidBody2D
var dragging: = false
var drawing: = false
var _pointer: = Vector2.ZERO
var _grab_offset: = Vector2.ZERO
var _press_point := Vector2.ZERO
var _lifted := false
var _visuals: Dictionary = {}
var _landings: Dictionary = {}
var _stroke: Dictionary = {}
var _seasoned_this_press := false
var _from_shelf := false
var _travelling := false
var _rest_rect := Rect2()
var _full_scale := Vector2.ONE
var _return_start := Transform2D.IDENTITY
var _return_left := 0.0
const RETURN_SECONDS := .14
# Keep the path before the first flow tick. A complete drag can arrive
# between two frames, including just the down and up positions.
var _nozzle_path := PackedVector2Array()
var _held_at_start := 0.0
var squeeze_pressure: = 0.0
var _bottle_preview: Sprite2D
var _bottle_angle := 0.0
var _pour_side := 1.0
var _ceramic: Texture2D
var _surface_light:Node2D

func _ready() -> void :
	_ceramic = Sprites.gear(1)
	custom_minimum_size = custom_minimum_size.max(Vector2(680, 360))
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_surface_light=Node2D.new()
	_surface_light.z_index=2
	add_child(_surface_light)
	_surface_light.draw.connect(_paint_surface)
	for underneath in [true, false]:
		var ink := preload("res://modules/restaurant/world/plate_sauce.gd").new()
		ink.canvas = self
		ink.under_food = underneath
		ink.z_index = 0 if underneath else 2
		add_child(ink)
	# Container layout assigns the final size after _ready. Reproject existing
	# food then, otherwise opening the workbench places it at the top-left.
	resized.connect(func():
		stop_gesture()
		refresh_foods())
	refresh_foods()

func center() -> Vector2: return size * 0.5
func _ceramic_rect() -> Rect2:
	var space := size.max(Vector2.ONE)*Vector2(.98,.965)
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
		# The opened white has its own wide support. The shell silhouette
		# would cast an upright ghost and give the turner the wrong footprint.
		if not cut.is_empty() and (body.get_meta("cut",false) or body.get_meta("thermal",{}).get("egg_opened",false)):
			return cut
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

# Side faces belong to the painted portion. Only their exact polygons can
# be picked, while a hull suffices for the elliptical rim and layout bounds.
func _paint_outline(record: Dictionary) -> PackedVector2Array:
	var art: Node2D = record.art
	if not art.has_method("volume_surfaces"): return record.outline
	if record.get("view_angle") == art.global_rotation: return record.paint_outline
	var points: PackedVector2Array = record.outline.duplicate()
	var sides: Array[PackedVector2Array] = []
	for section: Dictionary in art.volume_surfaces():
		var edge: PackedVector2Array = section.get("polygon",PackedVector2Array([section.a, section.b, section.b+section.down, section.a+section.down]))
		sides.append(edge)
		points.append_array(edge)
	record.sides = sides
	record.view_angle = art.global_rotation
	record.paint_outline = Geometry2D.convex_hull(points) if not sides.is_empty() else record.outline
	return record.paint_outline

func _side_hit(record: Dictionary, point: Vector2) -> bool:
	_paint_outline(record)
	for edge: PackedVector2Array in record.get("sides", []):
		if Geometry2D.is_point_in_polygon(point, edge): return true
	return false

func _fit_piece(record: Dictionary, target: Vector2) -> Vector2:
	# Solve how far the piece may travel along this radius before any point of
	# its painted footprint reaches the lip.
	var well := radius().max(Vector2.ONE)
	var desired := (target-center())/well
	var direction := desired.normalized()
	var limit := PLATE_RIM
	var transform: Transform2D = record.art.transform
	for vertex: Vector2 in _paint_outline(record):
		var point := transform.basis_xform(vertex)/well
		var parallel := point.dot(direction)
		var room := PLATE_RIM*PLATE_RIM-point.length_squared()+parallel*parallel
		limit = minf(limit,sqrt(maxf(room,0.0))-parallel)
	return center()+direction*well*clampf(desired.length(),0.0,maxf(limit,0.0))

func _paint_bounds(record: Dictionary) -> Rect2:
	var trans: Transform2D = record.art.transform
	var footprint := _paint_outline(record)
	var bounds := Rect2(trans*footprint[0], Vector2.ZERO)
	for vertex in footprint: bounds = bounds.expand(trans*vertex)
	return bounds

func _face_visibility(record: Dictionary, bounds: Rect2) -> float:
	# Compare the actually visible cross-section with the projected piece.
	# The same polygons serve as the hit areas for the cut faces.
	var area := 0.0
	for side: PackedVector2Array in record.get("sides",[]):
		var twice := 0.0
		var previous := side[-1]
		for vertex in side:
			twice += previous.cross(vertex)
			previous = vertex
		area += absf(twice)*.5
	return area * absf(record.art.transform.determinant()) / maxf(1.0,bounds.get_area())

# A cut can have empty space at its pivot. Find a spot for the actual painted
# part, keeping earlier placements (including the player's own edits) in place.
func _serving_spot(record: Dictionary, occupied: Array[Rect2], solids: int) -> Vector2:
	var well := radius().max(Vector2.ONE)
	var start_angle: float = record.art.rotation
	var best_angle := start_angle
	var anchor := Vector2.ZERO
	var space := Vector2(2,2)
	# For a pair, use both tall halves of the oval. For three pieces, leave
	# the tall left side for the shortest one and stagger the others on the right.
	if solids == 2:
		anchor = Vector2(-.46,-.04) if occupied.is_empty() else Vector2(.46,.04)
		space = Vector2(.82,1.52)
	elif solids == 3:
		if occupied.is_empty():
			anchor = Vector2(-.51,-.02)
			space = Vector2(.67,1.37)
		else:
			anchor = Vector2(.29,-.44) if occupied.size()==1 else Vector2(.27,.44)
			space = Vector2(1.20,.79)
	var best: Vector2 = record.art.position
	var best_cost := INF
	# Only turn new arrivals. A crowded plate may still stack naturally.
	var turns := 12 if solids in [2,3] else 1
	for index in turns:
		var turn := (index if index<=6 else index-12)*TAU/12.0
		record.art.rotation = start_angle + turn
		var bounds := _paint_bounds(record)
		var pivot: Vector2 = record.art.position - bounds.get_center()
		var excess := (bounds.size/well-space).max(Vector2.ZERO)
		var fit_cost := 1.8*excess.length_squared()+.012*absf(turn)
		if turns>1 and record.art.has_method("volume_surfaces"):
			# Prefer a readable cut to a flat silhouette, without overruling
			# the rim, overlaps, or a pose the player has already committed.
			fit_cost += .24*(1.0-smoothstep(.0,.13,_face_visibility(record,bounds)))
		if fit_cost>=best_cost:continue
		var samples := 8 if turns>1 else 25
		for i in samples:
			var aim := anchor
			if i>0:
				var step := i-1
				if turns>1:
					aim += Vector2.from_angle(step*TAU/7.0)*.21
				else:
					aim = Vector2.from_angle(step*TAU/12.0)*(.40 if step<12 else .69)
			var spot := _fit_piece(record,center()+aim*well+pivot)
			var trial := Rect2(spot-pivot-bounds.size*.5,bounds.size)
			var cost := fit_cost + ((trial.get_center()-center())/well).distance_squared_to(anchor)
			for other in occupied:
				cost += 10.0*trial.intersection(other).get_area()/maxf(1.0,minf(trial.get_area(),other.get_area()))
			if cost<best_cost:
				best = spot
				best_angle = start_angle+turn
				best_cost = cost
			if is_equal_approx(cost,fit_cost): break
	record.art.rotation = best_angle
	record.body.rotation = best_angle
	return best

# A diagonal slice can have most of its lower half on one side of its
# bounding box. Place its shadow under a cross section of the actual cut.
func _contact_band(record: Dictionary, bounds: Rect2) -> Rect2:
	var y := bounds.position.y + bounds.size.y*.66
	var points: PackedVector2Array = record.art.transform*_paint_outline(record)
	var left := bounds.end.x
	var right := bounds.position.x
	var a := points[-1]
	for b in points:
		if (a.y < y) != (b.y < y):
			var x := lerpf(a.x,b.x,inverse_lerp(a.y,b.y,y))
			left = minf(left,x)
			right = maxf(right,x)
		a = b
	return Rect2(left,y,maxf(0,right-left),0)

func _commit_piece_position(record: Dictionary, point: Vector2) -> void:
	var body: RigidBody2D = record.body
	var pose: Vector2 = game.world.plate.center + (point-center())/radius().max(Vector2.ONE)*PLATE_WORLD_RADII
	body.position = pose
	record.plate_pose = body.transform

# A second view owns paint only. Temperature, coating, cuts and mass always
# belong to the same bodies, whether in the skillet, on the plate or on film.
static func copy_paint(source: Node2D) -> Node2D:
	var art := Node2D.new()
	art.set_script(source.get_script())
	for property in source.get_property_list():
		if str(property.name) in ["definition", "cut", "heat", "softness", "thermal", "coating", "shadows", "polygon", "art_offset", "dispense_mode", "liquid_state", "cut_style", "cut_variant", "source_fraction"]:
			art.set(property.name, source.get(property.name))
	return art

# A long, uncut item needs to fit across the short axis even when it is
# turned upright. Compute one limit for every orientation, not a live zoom
# that makes the vegetable pulse as it is turned or dragged to the lip.
func _paint_zoom(record: Dictionary) -> float:
	if record.liquid: return 1.25*radius().x/320.0
	var farthest := 0.0
	for vertex: Vector2 in record.outline:
		farthest = maxf(farthest,(vertex*record.source_scale).length())
	var well := radius()
	var room := minf(well.x,well.y)*PLATE_RIM
	# Use the width of the real plate or bowl as it appears on the counter.
	var dish_width: float = game.world.plate.hit_rect().size.x
	return minf(_ceramic_rect().size.x/dish_width,room/maxf(1.0,farthest))

func refresh_foods(arrivals: Array[RigidBody2D] = []) -> void:
	for body in game.world._foods.get_children():
		if body.is_queued_for_deletion() or not body.get_meta("plated", false) or not body.get_meta("enrolled", false): continue
		var id: int = body.get_instance_id()
		if not _visuals.has(id):
			if body.has_method("settle_for_plate"): body.settle_for_plate()
			var source: Node2D = body.get_node_or_null("FoodArt")
			if source == null: source = body.get_node_or_null("SauceBlob")
			if source == null: continue
			var art := copy_paint(source)
			var is_sauce: bool = body.has_meta("liquid_state")
			var oil: bool = is_sauce and body.get_meta("id","") in ["oil","sesame_oil"] and art.has_method("footprint")
			if oil: art.set("overhead",true)
			art.z_index = 0 if is_sauce else 1
			add_child(art)
			_visuals[id] = {"body": body, "art": art, "outline":art.call("footprint") if oil else _piece_outline(body),
				"source_scale":Vector2.ONE if oil else source.scale, "liquid":is_sauce, "oil":oil}
	for id in _visuals.keys():
		var record: Dictionary = _visuals[id]
		if not is_instance_valid(record.body) or not record.body.get_meta("plated", false):
			record.art.queue_free()
			_visuals.erase(id)
		else:
			if record.has("plate_pose") and record.body.freeze and not render_only:
				record.body.transform = record.plate_pose
			var p: Vector2 = (record.body.position - game.world.plate.center) / PLATE_WORLD_RADII
			record.art.scale = record.source_scale*maxf(_paint_zoom(record),.001)
			record.art.rotation = record.body.rotation
			record.art.position = _fit_piece(record,center()+p*radius())
	if not arrivals.is_empty():
		_arrange_arrivals(arrivals)
	# The modal's first Container pass can resize the ceramic a frame after
	# the pan tips. Reproject the resting spots instead of jumping back.
	for active_id in _landings:
		if _visuals.has(active_id):
			_landings[active_id].rest = _visuals[active_id].art.position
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

func _arrange_arrivals(arrivals: Array[RigidBody2D]) -> void:
	var occupied: Array[Rect2] = []
	var clearance := radius().y*.05
	var solids := 0
	# A second visit to the plate keeps each surviving portion where it was
	# arranged. The stove has its own pose and can change the food's outline.
	var placed := {}
	for item: Dictionary in game.session.dish:
		var id := int(item.get("physics_id",0))
		var saved: Array = item.get("plate_position",[])
		if saved.size()!=2 or not _visuals.has(id): continue
		var record: Dictionary = _visuals[id]
		if record.liquid or record.body not in arrivals: continue
		record.body.rotation = float(item.get("plate_rotation",record.body.rotation))
		record.art.rotation = record.body.rotation
		record.art.position = _fit_piece(record,center()+radius()*Vector2(saved[0],saved[1]))
		placed[id] = true
	for other in _visuals.values():
		if other.body.has_meta("liquid_state"): continue
		solids += 1
		if other.body not in arrivals or placed.has(other.body.get_instance_id()):
			occupied.append(_paint_bounds(other).grow(clearance))
	if solids==3 and occupied.is_empty() and arrivals.size()==3:
		arrivals.sort_custom(func(a,b):
			var aa := _paint_bounds(_visuals[a.get_instance_id()])
			var bb := _paint_bounds(_visuals[b.get_instance_id()])
			return aa.size.length_squared()<bb.size.length_squared())
	for body in arrivals:
		var record: Dictionary = _visuals.get(body.get_instance_id(),{})
		if record.is_empty(): continue
		if not body.has_meta("liquid_state") and not placed.has(body.get_instance_id()):
			record.art.position = _serving_spot(record,occupied,solids)
			occupied.append(_paint_bounds(record).grow(clearance))
		_commit_piece_position(record,record.art.position)
	# Oil drains off a portion. Settle it once underneath the food, after
	# the solids have found their positions. Moving food need not tow the oil.
	if solids==0: return
	var portions := _visuals.values().filter(func(item): return not item.liquid)
	var index := 0
	for body in arrivals:
		var oil: Dictionary = _visuals.get(body.get_instance_id(),{})
		if not oil.get("oil",false): continue
		var food: Dictionary = portions[index%portions.size()]
		var bounds := _paint_bounds(food)
		var band := _contact_band(food,bounds)
		var at := Vector2(band.get_center().x,bounds.end.y-minf(8.0,bounds.size.y*.14))
		oil.art.rotation = 0.0
		body.rotation = 0.0
		oil.art.position = _fit_piece(oil,at)
		_commit_piece_position(oil,oil.art.position)
		index+=1

func add_to_plate(body: RigidBody2D) -> void:
	add_portions([body])

func add_portions(bodies: Array) -> void:
	var arrivals: Array[RigidBody2D] = []
	var drops := 0
	for other in _visuals.values():
		if is_instance_valid(other.body) and other.body.has_meta("liquid_state"): drops += 1
	for body: RigidBody2D in bodies:
		if not is_instance_valid(body) or body.is_queued_for_deletion() or not body.get_meta("enrolled",false): continue
		if body.get_meta("plated",false): continue
		game.world.leave_pan_residue(body)
		body.set_meta("plated", true)
		body.set_meta("container_location", "plate")
		body.freeze = true
		body.linear_velocity = Vector2.ZERO
		body.angular_velocity = 0.0
		body.position = game.world.plate.center
		if body.has_meta("liquid_state"):
			var places := [Vector2(-48, 10), Vector2(-27, 10), Vector2(-6, 11), Vector2(16, 10), Vector2(38, 9), Vector2(53, 6), Vector2(-57, 2), Vector2(56, -3)]
			var placement: Vector2 = places[drops % places.size()]
			if drops >= places.size(): placement += Vector2((drops / places.size()) % 3 - 1, (drops / places.size()) % 2) * 3.0
			body.position += (placement / PLATE_WORLD_RADII).limit_length(0.72) * PLATE_WORLD_RADII
			drops += 1
		arrivals.append(body)
	if arrivals.is_empty(): return
	# One plate action, one layout revision and one ceramic contact.
	# The rotation controls should start with food, not an oil spot
	# under it. A deliberate press on a visible drop still selects it.
	selected = arrivals.back()
	for i in range(arrivals.size()-1,-1,-1):
		if not arrivals[i].has_meta("liquid_state"):
			selected = arrivals[i]
			break
	game.world._update_plated_flag()
	refresh_foods(arrivals)
	# Native input may precede the physics server's last pan sync. Restore
	# the complete plate pose after that tick, including any manual rotation.
	get_tree().process_frame.connect(_settle_arrivals, CONNECT_ONE_SHOT)
	_commit_layout()
	_land(arrivals)

func _land(portions: Array, by_hand := false) -> void:
	if render_only: return
	var broth := float(presentation_data().get("broth_ml",0.0)) > .001
	var heaviest := -1.0
	var cue := {}
	for body: RigidBody2D in portions:
		var id := body.get_instance_id()
		if not _visuals.has(id): continue
		var touch := Contact.for_food(body,broth)
		touch.rest = _visuals[id].art.position
		# A fingertip puts things down more gently than a tipped pan.
		if by_hand:
			touch.lift *= .62
			touch.drift *= .65
			touch.duration *= .65
			touch.db -= 2.0
		_landings[id] = touch
		if body.mass > heaviest:
			heaviest = body.mass
			cue = touch
	if not cue.is_empty():
		game.world.audio.play_plate_contact(cue.bank, cue.pitch, cue.db)

func _advance_landings(delta: float, finish := false) -> void:
	if _landings.is_empty(): return
	for id in _landings.keys():
		var touch: Dictionary = _landings[id]
		var record: Dictionary = _visuals.get(id,{})
		if record.is_empty() or not is_instance_valid(record.body):
			_landings.erase(id)
			continue
		touch.age += delta
		if finish or touch.age >= touch.duration:
			record.art.position = touch.rest
			_landings.erase(id)
		else:
			record.art.position = _fit_piece(record, touch.rest + Contact.offset(touch))
	queue_redraw()

func _settle_arrivals() -> void:
	if not is_visible_in_tree() or render_only: return
	refresh_foods()

func take_jar(at: Vector2, rest: Rect2) -> void:
	_rest_rect = rest
	_pointer = at
	_begin_sauce(true)

func carrying_jar() -> bool:
	return _travelling or _return_left > 0.0

func clear_jar(choices: OptionButton) -> void:
	mode = "move"
	sauce_id = ""
	choices.select(-1)
	choices.text = "Choose a bottle" if game.context.get("locale","zh")=="en" else "选调料"

func at_stroke_limit() -> bool:
	return game.session.presentation.get("strokes", []).size() >= MAX_STROKES

func at_seasoning_limit() -> bool:
	return at_stroke_limit() or is_zero_approx(game.session.garnish_space_ml())

func _begin_sauce(from_shelf: bool) -> void:
	if _return_left > 0.0: stop_gesture()
	var bottle: RigidBody2D = game._plating_bottle(sauce_id)
	if bottle == null or float(bottle.get_meta("remaining_ml", 0.0)) <= 0.001:
		status.emit("先从调料架取一种调料。")
		return
	# A jar on the shelf can still be selected or put back. Check the
	# limit when it reaches the plate, before spending any seasoning.
	if not from_shelf and at_seasoning_limit():
		status.emit("成品最多保留 24 笔酱汁，可清除后重淋。" if at_stroke_limit() else "盘里的酱已经有 120 ml 了。")
		return
	drawing = true
	_stroke = {}
	_seasoned_this_press = false
	_nozzle_path.clear()
	_held_at_start = 0.0
	squeeze_pressure = 0.0
	_from_shelf = from_shelf
	if from_shelf:
		_press_point = _pointer
		game.world.audio.play_stock_lift(bottle)
	else:
		_trace_nozzle()
		_show_bottle()

func put_away_dressing() -> bool:
	if mode != "sauce" or dragging or drawing: return false
	mode = "move"
	return true

func _gui_input(event: InputEvent) -> void :
	if render_only: return
	# The rectangular canvas includes four corners of bare table.
	if event is InputEventMouseButton and ((event.position - center()) / radius()).length_squared() > 1.0:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_pointer = event.position
		if mode == "sauce":
			_begin_sauce(false)
		else:
			selected = null
			var ordered := _visuals.values()
			ordered.sort_custom(func(a, b): return a.art.get_index() > b.art.get_index())
			for record in ordered:
				var source: Node2D = record.body.get_node_or_null("FoodArt")
				if source == null: source = record.body.get_node_or_null("SauceBlob")
				if source == null: continue
				var art_point: Vector2 = record.art.transform.affine_inverse() * event.position
				if record.get("oil",false):
					if Geometry2D.is_point_in_polygon(art_point,record.outline):
						selected = record.body
						break
					continue
				var world_point: Vector2 = game.world.to_local(source.to_global(art_point))
				if game.world.food_hit(record.body, world_point) or _side_hit(record, art_point):
					selected = record.body
					break
			# Hit-test the visible paint first, then take it from that exact grip.
			if is_instance_valid(selected):
				dragging = true
				_press_point = event.position
				_grab_offset = _visuals[selected.get_instance_id()].art.position - event.position
				_landings.erase(selected.get_instance_id())
			queue_redraw()
		accept_event()
	elif mode == "move" and not dragging and not drawing and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		rotate_selected(0.15 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -0.15)
		accept_event()

func _input(event: InputEvent) -> void :
	if render_only or not is_visible_in_tree(): return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Z and event.is_command_or_control_pressed() and not dragging and not drawing:
		if not game.session.presentation.get("strokes", []).is_empty():
			undo_seasoning()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and (dragging or drawing):
		_pointer = get_global_transform_with_canvas().affine_inverse() * event.position
		if drawing:
			if _from_shelf and not _travelling and _pointer.distance_to(_press_point) >= 10.0:
				_travelling = true
				clip_contents = false
				_show_bottle()
			if is_instance_valid(_bottle_preview):
				if _travelling: _carry_jar(_plating_angle(0.0))
				else: _bottle_preview.position = _pointer
			# Crossing the rim on the way to a target is not a drizzle.
			if not _from_shelf: _trace_nozzle()
			if not _over_dish():
				if _from_shelf: _held_at_start = 0.0
				_stroke = {}
				game.world.audio.ui_dispense_mode = ""
		if dragging and is_instance_valid(selected) and (_lifted or _pointer.distance_to(_press_point) > 4.0):
			var record: Dictionary = _visuals.get(selected.get_instance_id(),{})
			if not record.is_empty():
				# The threshold only applies when picking up. Track the way back, too.
				if not _lifted and not selected.has_meta("liquid_state"):
					game.world.audio.play_stock_lift(selected)
				_lifted = true
				record.art.z_index = 3
				record.art.position = _fit_piece(record,_pointer+_grab_offset)
				queue_redraw()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and (dragging or drawing):
		var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if drawing and not event.canceled:
			_pointer = point
			if _over_dish():
				var spice := _seasoning_mode()
				if not _seasoned_this_press:
					if _apply_seasoning(.20 if spice == "powder" else .35, spice):
						game.world.audio.play_seasoning_contact(sauce_id,spice,false)
				else:
					_finish_drizzle(spice)
		var moved := false
		if dragging and is_instance_valid(selected) and not event.canceled and point.distance_to(_press_point) > 4.0:
			var record: Dictionary = _visuals.get(selected.get_instance_id(), {})
			if not record.is_empty():
				_commit_piece_position(record, _fit_piece(record, point + _grab_offset))
				_commit_layout()
				moved = true
		var put_back: bool = _travelling and is_instance_valid(_bottle_preview) and not event.canceled
		var dropped: bool = _from_shelf and not event.canceled and (_seasoned_this_press or (not _travelling and point.distance_to(_press_point) < 10.0))
		if dropped: _from_shelf = false
		stop_gesture()
		if put_back:
			_return_start = _bottle_preview.transform
			_return_left = RETURN_SECONDS
			clip_contents = false
			_bottle_preview.show()
		if moved: _land([selected], true)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		if dragging or drawing:
			stop_gesture()
		elif not is_instance_valid(game.service) or not put_away_dressing():
			return
		get_viewport().set_input_as_handled()

func _finish_drizzle(spice: String) -> void:
	# Release can be delivered between two simulation frames. Share only
	# the last dose with that endpoint; never debit a second squeeze.
	if _stroke.is_empty() or spice == "powder": return
	var points: Array = _stroke.points
	var deposits: Array = _stroke.deposits
	if points.is_empty(): return
	var p := (_pointer - center()) / radius()
	var end := [snappedf(p.x,.001),snappedf(p.y,.001)]
	if Vector2(points[-1][0],points[-1][1]).distance_to(p) <= .025: return
	if points.size() >= POINTS_PER_STROKE:
		points[-1] = end
	else:
		deposits[-1] *= .5
		deposits.append(deposits[-1])
		points.append(end)
	changed.emit()

func _trace_nozzle() -> void:
	if not _over_dish():
		_nozzle_path.clear()
		return
	if _seasoned_this_press or _nozzle_path.size() >= POINTS_PER_STROKE - 1: return
	var p := (_pointer - center()) / radius()
	if _nozzle_path.is_empty() or _nozzle_path[-1].distance_to(p) >= .06:
		_nozzle_path.append(p)

func _over_dish() -> bool:
	# Keep the whole drop inside the rim, without moving it away from the nozzle.
	return ((_pointer - center()) / (radius() - Vector2(28, 22)).max(Vector2.ONE)).length_squared() <= 1.0

func _show_bottle() -> void:
	var body: RigidBody2D = game._plating_bottle(sauce_id)
	if not is_instance_valid(body): return
	var definition: Dictionary = body.get_meta("definition", {})
	var texture := Sprites.food(Sprites.art_id(definition))
	if texture == null: return
	if not is_instance_valid(_bottle_preview):
		_bottle_preview = Sprite2D.new()
		_bottle_preview.name = "PouringBottle"
		_bottle_preview.centered = false
		_bottle_preview.z_index = 3
		add_child(_bottle_preview)
	_bottle_preview.texture = texture
	var tex_size := texture.get_size()
	var geometry := Sprites.dispenser_geometry(sauce_id)
	var nozzle := Held.mouth(sauce_id)
	var turn := PI if nozzle.y < .5 else 0.0
	if geometry.has("dispense_rotation_degrees"): turn = deg_to_rad(float(geometry.dispense_rotation_degrees))
	_bottle_preview.offset = -nozzle * tex_size
	# Give the hand room on the near edge and keep its side for the
	# entire stroke. The serving photo contains only the deposited food.
	var length := Held.length_for(sauce_id)*clampf(radius().x/440.0,.64,.86)
	_full_scale = Vector2.ONE * (length / maxf(tex_size.x, tex_size.y))
	_bottle_preview.scale = _full_scale
	_pour_side = -1.0 if not _from_shelf and _pointer.x>center().x else 1.0
	_bottle_angle = turn
	_bottle_preview.rotation = _plating_angle(0.0)
	_bottle_preview.position = _pointer
	_bottle_preview.show()

func _plating_angle(tilt:float) -> float:
	var extent := _bottle_preview.texture.get_size()*_full_scale
	# The plate canvas clips its children. Lower the bottle towards the
	# horizontal at the top of the dish without shifting the tip.
	var rise := clampf((_pointer.y-extent.x*.59)/extent.y,-.2,1.0)
	return _bottle_angle + _pour_side*maxf(.64+tilt,acos(rise))

# Interpolate around the bottle body while in transit. At the dish the
# artwork's own nozzle is the pointer, even on the first frame of a flick.
func _jar_rest() -> Transform2D:
	var scale_at_rest := _rest_rect.size / _bottle_preview.texture.get_size()
	return Transform2D(0.0,scale_at_rest,0.0,_rest_rect.position - _bottle_preview.offset*scale_at_rest)

func _carry_jar(angle: float) -> void:
	var turn := smoothstep(0.0,165.0,_pointer.distance_to(_press_point))
	if _over_dish(): turn = 1.0
	var rest := _jar_rest()
	var grip := rest.origin + _pointer - _press_point
	_bottle_preview.transform = Transform2D(lerp_angle(0.0,angle,turn),rest.get_scale().lerp(_full_scale,turn),0.0,grip.lerp(_pointer,turn))

func _process(delta: float) -> void :
	if render_only: return
	if not is_visible_in_tree():
		_advance_landings(0.0,true)
		stop_gesture()
		return
	_advance_landings(delta)
	if _return_left > 0.0:
		_return_left = maxf(0.0,_return_left - delta)
		_bottle_preview.transform = _return_start.interpolate_with(_jar_rest(),1.0 - smoothstep(0.0,RETURN_SECONDS,_return_left))
		if _return_left <= 0.0:
			_bottle_preview.hide()
			clip_contents = true
	var flowing := drawing and _over_dish()
	squeeze_pressure = move_toward(squeeze_pressure, 1.0 if flowing else 0.0, delta * (3.2 if flowing else 5.0))
	if drawing and is_instance_valid(_bottle_preview) and _bottle_preview.visible:
		# Pivot at the authored mouth. The stream stays at the player's finger.
		var tilt := -.055
		match _seasoning_mode():
			"powder": tilt = sin(_held_at_start*TAU*4.0)*.11
			"pour": tilt = -.24
		var angle := _plating_angle(tilt*squeeze_pressure)
		if _travelling: _carry_jar(angle)
		else: _bottle_preview.rotation = angle
	if flowing:
		_held_at_start += delta
		if _held_at_start < (.14 if _from_shelf else .075): return
		var spice := _seasoning_mode()
		var flow := float(game._definition(sauce_id).get("flow_ml_s", 12.0))
		var rate := flow*lerpf(.10, .66 if spice == "powder" else .88, squeeze_pressure)
		if _apply_seasoning(minf(delta, .05) * rate, spice):
			game.world.audio.ui_dispense_mode = spice
			game.world.audio.ui_dispense_id = sauce_id
			game.world.audio.ui_pressure = squeeze_pressure
	elif drawing: game.world.audio.ui_dispense_mode = ""

func _seasoning_mode() -> String:
	return game.world.get_dispense_mode(game._definition(sauce_id))

func _apply_seasoning(requested: float, spice: String) -> bool:
	var p := (_pointer - center()) / radius()
	var points: Array = _stroke.get("points", [])
	var previous := Vector2.ZERO if points.is_empty() else Vector2(points[-1][0], points[-1][1])
	var new_point := points.is_empty() or previous.distance_to(p) > (0.06 if spice == "powder" else 0.025)
	var join: Array = []
	var previous_stroke: Dictionary = {}
	if new_point and points.size() >= POINTS_PER_STROKE:
		if spice != "powder":
			previous_stroke = _stroke
			join = [points[-1], previous_stroke.deposits[-1] * .5]
		_stroke = {}
		points = []
	if is_zero_approx(game.session.garnish_space_ml()):
		stop_gesture()
		status.emit("盘里的酱已经有 120 ml 了。")
		return false
	if _stroke.is_empty() and at_stroke_limit():
		stop_gesture()
		status.emit("成品最多保留 24 笔调味，可擦掉后重来。")
		return false
	var amount: float = game._dispense_plating_sauce(sauce_id, requested)
	if amount <= 0.0:
		stop_gesture()
		status.emit("调料用完了，或盘里的调料已到上限。")
		return false
	var continuation := _seasoned_this_press
	_seasoned_this_press = true
	if _stroke.is_empty():
		var ingredient: Dictionary = game._definition(sauce_id)
		_stroke = {"id": sauce_id, "kind": spice, "color": ingredient.get("color", "d96143"),
			"under_food": not game.world.plated,
			"viscosity": ingredient.get("viscosity", .65),
			"width": 4.0, "points": points, "amount_ml": 0.0, "pressure_samples": [], "deposits": [],
			"colour_model": "weighted_srgb_visual_approximation"}
		if continuation: _stroke["continuation"] = true
		if not join.is_empty():
			# Share the drawing joint only once the next dose actually lands.
			previous_stroke.deposits[-1] = join[1]
			previous_stroke.amount_ml -= join[1]
			_stroke.amount_ml = join[1]
			points.append(join[0])
			_stroke.deposits.append(join[1])
		if not game.session.presentation.has("strokes"): game.session.presentation["strokes"] = []
		game.session.presentation.strokes.append(_stroke)
	if new_point:
		# A tap still leaves one drop. Split the same measured first dose
		# over a swipe instead of charging another dose per mouse event.
		if not _nozzle_path.is_empty() and _nozzle_path[-1].distance_to(p) < (.06 if spice == "powder" else .025):
			_nozzle_path.resize(_nozzle_path.size()-1)
		var share: float = amount / (_nozzle_path.size()+1)
		for sample in _nozzle_path:
			points.append([snappedf(sample.x,.001),snappedf(sample.y,.001)])
			_stroke.deposits.append(share)
		_nozzle_path.clear()
		points.append([snappedf(p.x,.001), snappedf(p.y,.001)])
		_stroke.deposits.append(share)
	else:
		_stroke.deposits[-1] += amount
	_stroke.amount_ml = float(_stroke.amount_ml) + amount
	_stroke.pressure_samples.append(snappedf(squeeze_pressure, .01))
	if _stroke.pressure_samples.size() > 48: _stroke.pressure_samples.pop_front()
	if is_zero_approx(game.session.garnish_space_ml()):
		status.emit("盘里的酱已经有 120 ml 了。")
	changed.emit()
	return true

func rotate_selected(by: float) -> void :
	if is_instance_valid(selected):
		_advance_landings(0.0,true)
		var record: Dictionary = _visuals.get(selected.get_instance_id(), {})
		if record.is_empty(): return
		selected.rotation += by
		record.plate_pose = selected.transform
		refresh_foods()
		_commit_piece_position(record, record.art.position)
		_commit_layout()

func _commit_layout() -> void :
	for item in game.session.dish:
		var record: Dictionary = _visuals.get(int(item.get("physics_id", 0)), {})
		if not record.is_empty():
			var p: Vector2 = (record.body.position - game.world.plate.center) / PLATE_WORLD_RADII
			item["plate_position"] = [snappedf(p.x, 0.001), snappedf(p.y, 0.001)]
			item["plate_rotation"] = snappedf(record.body.rotation, 0.001)
	changed.emit()

# A long squeeze can span multiple path chunks, including a trip off the rim.
# Erase that whole gesture. Already dispensed sauce cannot go back in the jar.
func undo_seasoning() -> void:
	stop_gesture()
	var strokes: Array = game.session.presentation.get("strokes", [])
	if strokes.is_empty(): return
	var was_full := at_seasoning_limit()
	var id := str(strokes.back().id)
	var amount := 0.0
	while not strokes.is_empty() and strokes.back().id == id:
		var part: Dictionary = strokes.pop_back()
		amount += float(part.amount_ml)
		if not part.get("continuation",false): break
	if strokes.is_empty(): game.session.presentation.erase("strokes")
	game.session.wipe_garnish(id,amount)
	game.world.audio.play_effect("wipe",.45)
	if was_full: status.emit("")
	changed.emit()
	queue_redraw()

func clear_sauce() -> void :
	stop_gesture()
	var was_full := at_seasoning_limit()
	if not game.session.presentation.get("strokes",[]).is_empty():
		game.world.audio.play_effect("wipe",.58)
	for garnish in game.session.garnishes:
		game.session.plating_waste_ml += maxf(0.0, float(garnish.get("amount_ml", 0.0)))
	game.session.garnishes.clear()
	game.session.presentation.erase("strokes")
	if was_full: status.emit("")
	changed.emit()
	queue_redraw()

func stop_gesture() -> void :
	var was_dragging := dragging
	if _lifted and is_instance_valid(selected):
		var record: Dictionary = _visuals.get(selected.get_instance_id(),{})
		if not record.is_empty():
			record.art.z_index = 0 if selected.has_meta("liquid_state") else 1
	_lifted = false
	squeeze_pressure = 0.0
	drawing = false
	if carrying_jar(): clip_contents = true
	_return_left = 0.0
	var cancelled := _from_shelf and not _seasoned_this_press
	_from_shelf = false
	_travelling = false
	_nozzle_path.clear()
	dragging = false
	_stroke = {}
	if is_instance_valid(_bottle_preview): _bottle_preview.hide()
	if is_instance_valid(game): game.world.audio.ui_dispense_mode = ""
	if was_dragging and is_inside_tree() and not is_queued_for_deletion(): refresh_foods()
	if cancelled and is_inside_tree() and not is_queued_for_deletion(): jar_cancelled.emit()

func _notification(what: int) -> void :
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_OUT: stop_gesture()
func _exit_tree() -> void : stop_gesture()

func _paint_surface()->void:
	var data:=presentation_data()
	var ml:=float(data.get("broth_ml",0))
	if ml<=.001 or data.get("vessel","plate")!="bowl":return
	var fill:=sqrt(clampf(ml/750.0,0,1))
	var surface:=radius()*lerpf(.82,.975,fill)
	if surface.x<=0 or surface.y<=0:return
	var mid:=center()+Vector2(0,_ceramic_rect().size.y*.088*.38)
	var broth:=preload("res://modules/restaurant/domain/broth_appearance.gd").colour(data.get("broth_appearance",{}),ml)
	var layer:=_surface_light
	layer.draw_set_transform(mid,0,surface/200.0)
	# Coloured light sits above the food but below the spoon and garnish.
	layer.draw_circle(Vector2.ZERO,199.0,Color(broth,.09+.11*fill),true,-1,true)
	for bead:Vector3 in [Vector3(-124,62,7),Vector3(-110,74,3),Vector3(121,-72,5),Vector3(136,-68,2),Vector3(130,64,4),Vector3(-69,-137,4)]:
		var p:=Vector2(bead.x,bead.y)
		layer.draw_circle(p,bead.z,Color("f8c362",.42),true,-1,true)
		layer.draw_arc(p,bead.z,-2.96,-.78,10,Color("fff2cd",.82),1.4,true)
	layer.draw_arc(Vector2.ZERO,174,3.89,4.46,30,Color("fff3cf",.55),3.7,true)
	layer.draw_arc(Vector2.ZERO,175,4.52,4.65,12,Color("fff3cf",.64),2.7,true)
	layer.draw_set_transform(Vector2.ZERO)
	for record in _visuals.values():
		if not is_instance_valid(record.body) or record.body.has_meta("liquid_state") or (_lifted and selected==record.body):continue
		var band:=_contact_band(record,_paint_bounds(record))
		var foot:=band.get_center()
		var r:=minf(band.size.x*.46,(1-((foot-mid)/surface).length())*surface.y)
		if r<6:continue
		layer.draw_set_transform(foot,0,Vector2(1,.36))
		layer.draw_arc(Vector2.ZERO,r,.14,2.94,18,Color(broth,.6),5,true)
		layer.draw_arc(Vector2.ZERO,r,.45,1.95,14,Color("fff1b8",.69),2,true)
		layer.draw_set_transform(Vector2.ZERO)

func _draw() -> void :
	if is_instance_valid(_surface_light):_surface_light.queue_redraw()
	if render_only and game._modal_kind != "dish_showcase":
		draw_texture_rect(preload("res://modules/restaurant/assets/truck_art.gd").texture("worktop"), Rect2(Vector2.ZERO, size), false)
	var presentation := presentation_data()
	if str(presentation.get("vessel", "plate")) == "bowl":
		# Match the glazed rim and brush grain of the authored ceramic.
		# The second, lower rim is the wall of the deep bowl.
		var rim := _ceramic_rect()
		var recess := Vector2(0,rim.size.y*.088)
		var well := radius()
		if _ceramic:
			for i in range(5,0,-1):
				var depth:=i*.2
				var wall:=Rect2(rim.position+recess*depth,rim.size).grow_individual(-rim.size.x*.028*depth,0,-rim.size.x*.028*depth,0)
				draw_texture_rect(_ceramic,wall,false,Color("dac0a1").lerp(Color("997457"),depth))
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
		var bounds := _paint_bounds(record)
		var emphasis := .08 if selected==record.body and not render_only and mode=="move" else .055
		var band := _contact_band(record,bounds)
		var shade := Vector2(maxf(2.0,band.size.x*.42),maxf(1.5,bounds.size.y*.13))
		var contact := band.get_center()+Vector2(1.5,1.5)
		if _lifted and selected == record.body:
			# The ingredient follows the grab point; leave its shadow on the dish.
			_ellipse(contact+Vector2(5,10),shade*1.24,Color(.25,.16,.09,.105))
			continue
		var touch: Dictionary = _landings.get(record.body.get_instance_id(),{})
		if not touch.is_empty():
			contact += touch.rest - record.art.position
			var remaining: float = 1.0-touch.age/touch.duration
			if touch.broth:
				var wave: float = minf((1.0-((contact-center())/radius()).length())*radius().y,shade.x+32.0*(1.0-remaining))
				if wave > 5.0:
					draw_set_transform(contact,0,Vector2(1,.42))
					draw_arc(Vector2.ZERO,wave,.32,2.63,18,Color(1,.91,.68,.56*remaining),2.5,true)
					draw_set_transform(Vector2.ZERO)
			emphasis += remaining*.10
		_ellipse(contact,shade*1.16,Color(.25,.16,.09,emphasis*.55))
		_ellipse(contact,shade,Color(.25,.16,.09,emphasis))
		if float(presentation.get("broth_ml", 0.0)) <= .001:
			var margin := (1.0-((contact-center())/radius()).length())*radius().y
			var spread := minf(margin, shade.x)
			if not touch.is_empty(): spread *= lerpf(.48,1.0,smoothstep(0.0,touch.duration,touch.age))
			Reactions.draw_food_juices(self,record.body,contact,Vector2(spread,spread*.32))

func _ellipse(at: Vector2, r: Vector2, color: Color) -> void :
	var points: = PackedVector2Array()
	for i in range(64): points.append(at + Vector2.from_angle(i * TAU / 64.0) * r)
	draw_colored_polygon(points, color)
