extends Node2D
var canvas: Control
var world: Node2D
var under_food := false
func _process(_delta: float) -> void : queue_redraw()
func _draw() -> void :
	var data: Dictionary = canvas.presentation_data() if is_instance_valid(canvas) else world.plate_presentation
	var center: Vector2 = canvas.center() if is_instance_valid(canvas) else world.plate.center
	var radius: Vector2 = canvas.radius() if is_instance_valid(canvas) else Vector2(100, 20)
	var zoom := radius.x / 320.0
	for stroke in data.get("strokes", []):
		if bool(stroke.get("under_food", false)) != under_food: continue
		var points: = PackedVector2Array()
		for p in stroke.get("points", []): points.append(center + Vector2(p[0], p[1]) * radius)
		if points.is_empty(): continue
		var color: = Color.from_string(str(stroke.get("color", "d96143")), Color("d96143"))
		var deposits: Array = stroke.get("deposits", [])
		if deposits.size() == points.size():
			if stroke.get("kind", "") == "powder":
				_draw_grains(points, deposits, color, zoom)
			else:
				_draw_beads(points, deposits, color, zoom, radius.y/radius.x, float(stroke.get("viscosity", .65)))
			continue
		var width: float = float(stroke.get("width", 12)) * (1.0 if is_instance_valid(canvas) else 0.28)
		if points.size() > 1: draw_polyline(points, color, width, true)
		for point in [points[0], points[-1]]: draw_circle(point, width * 0.5, color)

func _draw_grains(points: PackedVector2Array, deposits: Array, color: Color, zoom: float) -> void:
	var shade := color.darkened(.38)
	for i in points.size():
		var amount := float(deposits[i])
		var grain_count := clampi(ceili(amount*37.0), 1, 26)
		var spread := clampf(6.0 + sqrt(amount)*13.0, 6.0, 20.0)*zoom
		for j in grain_count:
			var t := Vector2.from_angle(j*2.39996 + i*.73)*spread*sqrt((j+.5)/grain_count)
			t.y *= .68
			var point := points[i]+t
			var size := (1.0 + .33*(j%3))*zoom
			draw_circle(point+Vector2(.4,.9)*zoom, size, shade, true, -1.0, true)
			draw_circle(point, size*.82, color.lightened((j%4)*.094), true, -1.0, true)

func _draw_beads(points: PackedVector2Array, deposits: Array, color: Color, zoom: float, aspect: float, viscosity: float) -> void:
	var y_scale := clampf(aspect, .30, .80)
	var spread := lerpf(8.8, 5.8, clampf(viscosity, 0, 1))
	var tone := color.lightened(lerpf(.20, .015, viscosity))
	var last := Vector2.ZERO
	var last_width := 0.0
	for i in points.size():
		var point := points[i]
		var width := clampf(2.0 + sqrt(float(deposits[i]))*spread, 2.0, 19.0)*zoom
		if i > 0 and point.distance_squared_to(last) > .05:
			var normal := Vector2(last.y-point.y, point.x-last.x).normalized()
			var thickness := lerpf(y_scale, 1.0, absf(normal.x))
			var a := normal*last_width*thickness
			var b := normal*width*thickness
			draw_colored_polygon(PackedVector2Array([last+a,point+b,point-b,last-a]), tone)
		draw_set_transform(point, 0.0, Vector2(1,y_scale))
		draw_circle(Vector2.ZERO, width, tone, true, -1.0, true)
		if width > 2.3*zoom and i%2 == 0:
			draw_line(Vector2(-.43,-.24)*width, Vector2(.18,-.33)*width,
				Color(color.lightened(.52), .57), 1.1*zoom, true)
		draw_set_transform(Vector2.ZERO)
		last = point
		last_width = width
