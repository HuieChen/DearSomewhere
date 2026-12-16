extends Control
## One uniformly scaled physical plane, registered to the original 1600 × 900 room.
## Cooking has its own camera. The service window never moves between stations.
const Art = preload("res://modules/restaurant/assets/truck_art.gd")
const Sink = preload("res://modules/restaurant/world/sink_faucet.gd")
const VIEW := Transform2D(Vector2(.9,0), Vector2(0,.9), Vector2(40,61))
const LID_FOOT := Vector2(530,646)
const SILL := Rect2(350,631,862,28)
var room: Control
var board: Rect2
var painted_board: Rect2
var _apron: Node2D
var _serving_only := false
const COUNTER := Rect2(0,708.75,1570,191.25)
const GRAIN := Rect2(0,678,1570,131)

func _ready() -> void:
	name = "Worktop"
	mouse_filter = MOUSE_FILTER_IGNORE
	size = room.canvas.size
	board = VIEW * room.kitchen.world.cutting_board.rect()
	var size_on_wood := Vector2(board.size.x, board.size.x/Art.texture("board").get_size().aspect())
	painted_board = Rect2(board.get_center() - size_on_wood*.5, size_on_wood)
	_apron = Node2D.new()
	_apron.name = "SinkFront"
	_apron.z_index = 10
	_apron.draw.connect(_draw_sink_front)
	room.kitchen.world.add_child(_apron)
	visibility_changed.connect(_sync_apron)
	_sync_apron()

func _exit_tree() -> void:
	if is_instance_valid(_apron): _apron.queue_free()

func _sync_apron() -> void:
	if is_instance_valid(_apron): _apron.visible = is_visible_in_tree() and not _serving_only

func present_service_surface() -> void:
	if _serving_only: return
	_serving_only = true
	# Leave the cooking world hidden, even while the guest changes.
	var lid := Node2D.new()
	lid.name = "ParkedLid"
	lid.transform = VIEW
	lid.draw.connect(room.kitchen.world.lid.paint_parked.bind(lid))
	add_child(lid)
	var tools := Node2D.new()
	tools.name = "ParkedUtensils"
	tools.draw.connect(_draw_parked_tools.bind(tools))
	add_child(tools)
	# The cup is part of the original painting. Reuse its lip in front of
	# the handles, with exactly the same daylight as the rest of the room.
	var lip := Polygon2D.new()
	lip.name = "CupFront"
	lip.texture = Art.texture("room")
	lip.material = room.canvas.get_node("TruckWindowPainting").material
	lip.polygon = PackedVector2Array([Vector2(48,567), Vector2(73,570), Vector2(94,565),
		Vector2(119,566), Vector2(155,579), Vector2(195,574), Vector2(195,688), Vector2(48,688)])
	var uv := PackedVector2Array()
	for point in lip.polygon:
		uv.append(point * lip.texture.get_size() / size)
	lip.uv = uv
	add_child(lip)
	_sync_apron()
	queue_redraw()

func _draw_parked_tools(target: Node2D) -> void:
	# The painted cat is further left and higher than the movable worktop cup.
	const SEATS := {"wooden": Vector2(80,536), "spoon": Vector2(121,550), "black": Vector2(168,528)}
	for tool in room.kitchen.world.utensils:
		if not SEATS.has(tool.kind): continue
		target.draw_set_transform(SEATS[tool.kind], tool.home_angle, VIEW.get_scale())
		tool.paint(target)
	target.draw_set_transform(Vector2(219,716), 0.0, VIEW.get_scale())
	room.kitchen.world.sponge.paint(target)
	target.draw_set_transform(Vector2.ZERO)

func _draw_sink_front() -> void:
	# Continue the original grain and bevel in front of the submerged
	# skillet wall. The opening, water and handle all stay above this edge.
	var basin := VIEW*Sink.BASIN_RECT
	var apron := Rect2(basin.position.x,basin.end.y,basin.size.x,COUNTER.end.y-basin.end.y)
	_apron.draw_set_transform_matrix(VIEW.affine_inverse())
	for layer in ["counter","worktop"]:
		var art := Art.texture(layer)
		var plane := COUNTER if layer=="counter" else GRAIN
		var area := plane.intersection(apron)
		var ratio := art.get_size()/plane.size
		_apron.draw_texture_rect_region(art,area,Rect2((area.position-plane.position)*ratio,area.size*ratio))
	# Carry the sink's pale rolled edge across the submerged wall. Its outer
	# corners follow the original 589 x 108 basin, whose front slopes right.
	var left := basin.position + basin.size * Vector2(.032,.926)
	var right := basin.position + basin.size * Vector2(.848,.971)
	var lip := PackedVector2Array([left, right, right + Vector2(-3,5), left + Vector2(-6,4)])
	_apron.draw_colored_polygon(lip, Color("cec6be"))
	_apron.draw_line(left, right, Color("e2d9cd"),1.5,true)
	_apron.draw_line(lip[3], lip[2], Color("856f5e70"),1.25,true)
	_apron.draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw() -> void:
	if _serving_only:
		# Keep the original utensil pot, plates, sink, cloth and board. Only
		# the hob and empty pan are separate layers of the window painting.
		const Pan = preload("res://modules/restaurant/world/pan_geometry.gd")
		var pan_rect: Rect2 = Pan.ART_RECT
		pan_rect.position += room.kitchen.world.pan.home_offset()
		draw_texture_rect(Art.texture("burner"),VIEW*room.BURNER_RECT,false)
		draw_texture_rect(Pan.texture(),VIEW*pan_rect,false)
		return
	var paint := Art.texture("room")
	# Replace only the still-life props baked into the lower part of the
	# painting. The window, awning, sill, cabinetry and hanging note are intact.
	draw_texture_rect_region(paint,Rect2(0,534,213,172),Rect2(0,791,341,71))
	var counter := Art.texture("counter")
	draw_texture_rect(counter,COUNTER,false)
	# Extend the clean back strip up to the sill, leaving the bevel and
	# original sloping right edge visible in front of the refrigerator.
	var top := PackedVector2Array([Vector2(0,678),Vector2(1315,678),
		Vector2(1570,809),Vector2(0,809)])
	draw_polygon(top, PackedColorArray([Color.WHITE]), PackedVector2Array([
		Vector2(0,0),Vector2(.84,0),Vector2(1,1),Vector2(0,1)]),Art.texture("worktop"))
	var shade := Color("784c3036")
	# The metal rest now sits directly on the painted sill.
	draw_set_transform(LID_FOOT+Vector2(4,5),0,Vector2(1.0,.115))
	draw_circle(Vector2.ZERO,65,shade)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(Art.texture("basin"),VIEW*Sink.BASIN_RECT,false)
	var plank := Art.texture("board")
	draw_texture_rect(plank,Rect2(painted_board.position+Vector2(0,3),painted_board.size),false,shade)
	draw_texture_rect(plank,painted_board,false)
