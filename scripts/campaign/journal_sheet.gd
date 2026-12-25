extends Control
## A loose leaf on the four pink loops of Grandma's notebook.
## Each strip keeps its length. Its projection shortens as the sheet rises.
const COLS := 28
const ROWS := 12
const HALF := 800.0
const RING := 69.0
const WIDTH := 476.0
const TOP := 111.0
const HEIGHT := 655.0
const STOCK := Vector2(WIDTH, HEIGHT)

var side := 1
var recto: Texture2D
var verso: Texture2D
var angle := 0.0
var rise := 0.0
var flat: Control

func setup(previous: Control, incoming: Control, direction: int, rest: Control) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR
	# The reader grows about its centre at small window sizes, putting
	# the origin outside the viewport. The mesh is submitted directly to
	# the renderer, so give it stable bounds even on the first held frame.
	size = Vector2(1600., 900.)
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(Vector2.ZERO, size))
	side = direction
	flat = rest
	recto = _print_side(previous, side)
	verso = _print_side(incoming, -side)
	queue_redraw()

# Print each half once on the GPU. Leave the punched holes, rings and
# leather cover behind. The letters, clipping, map and pencil marks move together.
func _print_side(spread: Control, edge: int) -> Texture2D:
	var view := SubViewport.new()
	view.size = Vector2i(STOCK)
	view.disable_3d = true
	view.gui_disable_input = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(view)
	var origin := Vector2(HALF + RING if edge > 0 else HALF - RING - WIDTH, TOP)
	var art := spread.get_node("GrandmaNotebookArtwork") as TextureRect
	# The printed edges of the five original spreads are slightly irregular.
	# Take the blank stock just inside them to avoid lifting a strip of binding.
	var crop := AtlasTexture.new()
	crop.atlas = art.texture
	var ratio := crop.atlas.get_size() / art.size
	crop.region = Rect2((origin + Vector2(4, 15) - art.position) * ratio, (STOCK - Vector2(8, 26)) * ratio)
	art.texture = crop
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.position = origin
	art.size = STOCK
	spread.position = -origin
	view.add_child(spread)
	return view.get_texture()

func bend(progress: float) -> void:
	angle = clampf(progress, 0., 1.) * PI
	# The landed side already covers the old print before the margins settle.
	flat.modulate.a = 1.0 - smoothstep(.94, 1., progress)
	queue_redraw()

# The lower corner leads the upper edge. Limit the curvature at either
# end so that no part of the leaf bends down through the tabletop.
func _arc(theta: float, v: float) -> Vector2:
	var lift := sin(theta)
	var mean := theta + lift * (.48 - rise * .0016) * (v - .5)
	var sweep := minf(lift * (1.64 + .44 * v), 1.93 * minf(mean, PI - mean))
	return Vector2(mean - .5 * sweep, sweep)

func _offset(arc: Vector2, u: float) -> Vector2:
	if arc.y < .0001:
		return Vector2(cos(arc.x), sin(arc.x)) * (WIDTH * u)
	var tangent := arc.x + u * arc.y
	return Vector2(sin(tangent) - sin(arc.x), cos(arc.x) - cos(tangent)) * (WIDTH / arc.y)

# Invert the projected position at the actual press point. A narrow drag
# near the corner should not move the paper a second time on release.
func follow(press: Vector2, delta: Vector2) -> float:
	rise = clampf(delta.y, -105., 55.)
	var u := clampf((absf(press.x - HALF) - RING) / WIDTH, .72, 1.)
	var v := clampf((press.y - TOP) / HEIGHT, 0., 1.)
	var distance := -delta.x * side
	var goal := RING + WIDTH * u - distance
	if distance <= 0.:return 0.
	if goal <= -RING - WIDTH * u:return 1.
	var lo := 0.
	var hi := PI
	for j in 11:
		var mid := (lo + hi) * .5
		var p := _offset(_arc(mid, v), u)
		if RING * cos(mid) + p.x > goal:lo = mid
		else:hi = mid
	return (lo + hi) / (2. * PI)

func _draw() -> void:
	if not recto or not verso:return
	var lift := sin(angle)
	var hinge := HALF + side * RING * cos(angle)
	var points := PackedVector2Array()
	var tex := PackedVector2Array()
	var tones := PackedColorArray()
	var rim := PackedVector2Array()
	var limits := PackedVector2Array()
	for j in ROWS + 1:
		var v := float(j) / ROWS
		var arc := _arc(angle, v)
		var low := hinge
		var high := hinge
		for i in COLS + 1:
			var u := float(i) / COLS
			var p := _offset(arc, u)
			var x := hinge + side * p.x
			var y := TOP + v * HEIGHT - p.y * (.145 - .071 * v)
			y += rise * lift * u * u * (.12 + .88 * v)
			points.append(Vector2(x, y))
			tex.append(Vector2(u if side > 0 else 1. - u, v))
			var slope := arc.x + u * arc.y
			var grazing := 1. - absf(cos(slope))
			var light := 1. + lift * (.105 * sin(2. * slope) * side - .16 * grazing - .09 * (1. - u))
			tones.append(Color(light, light, light - .027 * lift))
			var projected := x + p.y * .16
			low = minf(low, projected)
			high = maxf(high, projected)
		rim.append(points[-1])
		limits.append(Vector2(low, high))
	_shadow(limits, lift)
	var front := PackedInt32Array()
	var back := PackedInt32Array()
	for col in COLS:
		for row in ROWS:
			var a := row * (COLS + 1) + col
			var b := a + COLS + 1
			# A bend can expose both sides at once. Split at the silhouette
			# so the handwriting on the reverse becomes readable as it lands.
			# A diagonal pull tilts the rows too. Classify the projected
			# triangles by winding, including that vertical displacement.
			var diagonal := points[b] - points[a+1]
			var first := front if (points[a+1] - points[a]).cross(diagonal) * side >= 0 else back
			var second := front if (points[b+1] - points[b]).cross(diagonal) * side >= 0 else back
			first.append(a)
			first.append(a+1)
			first.append(b)
			second.append(b)
			second.append(a+1)
			second.append(b+1)
	if not front.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), front, points, tones, tex, PackedInt32Array(), PackedFloat32Array(), recto.get_rid())
	if not back.is_empty():
		for i in tex.size():tex[i].x = 1. - tex[i].x
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), back, points, tones, tex, PackedInt32Array(), PackedFloat32Array(), verso.get_rid())
	if lift > .001:
		draw_polyline(rim, Color(.37, .23, .13, .48 * lift), 1.45, true)
		draw_polyline(PackedVector2Array(points.slice(0, COLS + 1)), Color(1., .95, .8, .54 * lift), 1.2, true)

func _shadow(limits: PackedVector2Array, lift: float) -> void:
	if lift < .001:return
	var blur := 5. + 46. * lift
	var verts := PackedVector2Array()
	var colors := PackedColorArray()
	var triangles := PackedInt32Array()
	for j in ROWS + 1:
		var y := TOP + HEIGHT * j / ROWS + 15. * lift
		var left := limits[j].x
		var right := limits[j].y
		for x:float in [left - blur, left, (right + left) * .5, right, right + blur]:
			verts.append(Vector2(x, y))
		for opacity:float in [0., .14, .21, .16, 0.]:
			colors.append(Color(.22, .115, .045, opacity * lift))
		if j == ROWS:break
		for i in 4:
			var a := 5 * j + i
			triangles.append_array(PackedInt32Array([a, a+1, a+5, a+5, a+1, a+6]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), triangles, verts, colors)
