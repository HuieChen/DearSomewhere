extends Node2D
## Translucent surface is above immersed ingredients and below the opaque rim.
var controller: Node2D
const Geometry = preload("res://modules/restaurant/world/pan_geometry.gd")
var rings: Array[Dictionary] = []

func touch(local: Vector2, mass: float, speed: float) -> void:
	var now: float = controller.world._time
	var strength := clampf(sqrt(maxf(mass, 0.01)) * speed / 110.0, 0.18, 1.0)
	# A handful of slices displaces the same patch of water.
	for ring in rings:
		if now - float(ring.time) < 0.12 and local.distance_to(ring.point) < 30.0:
			ring.strength = maxf(float(ring.strength), strength)
			return
	if rings.size() >= 5: rings.pop_front()
	rings.append({"point":local, "strength":strength, "time":now})
	controller.world.audio.play_effect("drop_water", strength)

func _draw_rings(center: Vector2, radius: Vector2, slope: float) -> void:
	var now: float = controller.world._time
	for i in range(rings.size()-1, -1, -1):
		var ring := rings[i]
		var t := (now - float(ring.time)) / .56
		if t >= 1.0:
			rings.remove_at(i)
			continue
		var strength := float(ring.strength)
		var extent := lerpf(3.5, 23.0 + strength * 25.0, 1.0 - (1.0-t)*(1.0-t))
		var fade := (1.0 - t * t) * (.50 + strength * .25)
		_draw_water_arc(ring.point, extent, 0, TAU, center, radius, slope, Color("ede7cd", fade))
		# A stronger entry leaves a second, shorter crest on the near side.
		if strength > .4 and t > .19:
			_draw_water_arc(ring.point, extent * .64, .14 * PI, .89 * PI, center, radius, slope, Color("dedfc3", fade * smoothstep(.19, .34, t) * .65))

func _draw_water_arc(origin: Vector2, extent: float, start: float, end: float, center: Vector2, radius: Vector2, slope: float, ink: Color) -> void:
	var strip := PackedVector2Array()
	for j in 33:
		var point := origin + Vector2.from_angle(lerpf(start, end, j / 32.0)) * Vector2(extent, extent * .34)
		var uv := (point - center) / radius
		uv.y -= uv.x * slope / radius.y
		if uv.length_squared() <= 1.0:
			strip.append(point)
		else:
			if strip.size() > 1: draw_polyline(strip, ink, 1.45, true)
			strip.clear()
	if strip.size() > 1: draw_polyline(strip, ink, 1.45, true)

func _draw() -> void:
	var fill: float = controller.world.pan_fill_ratio()
	var center := Geometry.water_center(fill)
	var radius := Geometry.water_radius(fill)
	if controller.water_ml <= 0.0:
		rings.clear()
		_draw_oil(Vector2(810, 587), Vector2(101, 22), false)
		return
	var points := PackedVector2Array()
	for i in 96:
		var p := center + Vector2.from_angle(i * TAU / 96.0) * radius
		p.y += ((p.x-center.x)/radius.x) * clampf(controller.slosh*8.0, -5.0,5.0)
		points.append(p)
	draw_colored_polygon(points, controller.medium.appearance(controller.water_ml))
	# In the side view join the visible pool to the same lip that emits
	# the falling parcels. The foreground wall occludes the lower part.
	if controller.outflow_ml_s>.65 and controller.world.backdrop_context.get("food_truck",false):
		var side := -1.0 if controller.angle<-.02 else 1.0
		var lip := Geometry.CENTER.x + side*106.0
		var start := center+Vector2(side*radius.x*.81,radius.y*.36)
		var end := Vector2(lip,Geometry.front_y(lip))
		var water:Color = controller.medium.appearance(controller.water_ml)
		draw_line(start,end,Color(water,.64),5.0,true)
		draw_line(start,end,Color("fff8da91"),1.25,true)
	_draw_oil(center, radius, true)
	_draw_tap_air(center, radius)
	# A few visible flecks belong to actual pepper, never a full-screen grain.
	for i in mini(14, ceili(controller.medium.pepper * 3.0)):
		var p := center + Vector2(sin(i * 5.17), cos(i * 3.13)) * radius * 0.68
		draw_circle(p, 0.65, Color("80745e"), true, -1.0, true)
	_draw_rings(center, radius, clampf(controller.slosh*8.0,-5.0,5.0))
	var boiling: float = controller.world.reactions.water_activity()
	if boiling <= 0.08: return
	for i in 12:
		var phase: float = fmod(controller.world._time * lerpf(0.5, 1.6, boiling) + i * 0.173, 1.0)
		var p := center + Vector2(sin(i * 5.17) * radius.x * 0.72, cos(i * 3.1) * radius.y * 0.6)
		draw_arc(p, (1.5 + phase * 4) * boiling, 0, TAU, 24, Color("e8e9cf", (1.0 - phase) * 0.65), 1.0, true)

func _draw_tap_air(center: Vector2, radius: Vector2) -> void:
	var amount: float = controller.tap_aeration
	if amount < 0.015: return
	var impact: Vector2 = controller.tap_surface_point
	var relative := (impact - center) / radius
	if relative.length() > 0.65: impact = center + relative.normalized() * radius * 0.65
	for i in 7:
		var phase: float = fposmod(controller.world._time * 1.1 + i * 0.191, 1.0)
		var p := impact + Vector2(sin(i * 4.1) * 17.0, cos(i * 2.4) * 4.0)
		if ((p - center) / radius).length() > 0.8: continue
		draw_arc(p, 0.8 + phase * 2.6, 0.0, TAU, 24, Color("f0edda", amount * (1.0 - phase) * 0.65), 0.85, true)
	for i in 2:
		var phase: float = fposmod(controller.world._time * 0.8 + i * 0.5, 1.0)
		_ellipse(impact, Vector2(5.0 + phase * 24.0, 1.2 + phase * 5.0), Color("dce4d3", (1.0 - phase) * amount * 0.28), false)

func _draw_oil(center: Vector2, radius: Vector2, on_water: bool) -> void:
	var ml: float = controller.medium.oil_ml
	if ml < 0.08: return
	var hot := smoothstep(65.0, 180.0, controller.world.reactions.pan_c)
	var agitation: float = controller.medium.agitation
	var count := clampi(ceili(ml / 6.0) + (5 if on_water else 0), 2, 12)
	var pool := clampf(sqrt(ml) * (1.5 if on_water else 2.6), 2.0, 22.0)
	for i in count:
		var u := Vector2(sin(i * 4.71 + 0.3), cos(i * 2.31)) * (0.62 if on_water else 0.48)
		var p := center + u * radius
		var r := Vector2(pool * (0.7 + fposmod(i * 0.37, 0.6)), pool * 0.3)
		r *= lerpf(1.0, 0.7, agitation) if on_water else 1.0
		_ellipse(p, r, Color("dbb45d", 0.29 if on_water else 0.23), true)
		var shimmer: float = sin(controller.world._time * 2.1 + i * 1.7) * hot
		var glint := PackedVector2Array()
		for step in 25:
			var a := lerpf(PI * 1.12, PI * 1.75, step / 24.0)
			glint.append(p + Vector2(cos(a) * r.x * 0.75, sin(a) * r.y * 0.65 + shimmer * 0.35))
		draw_polyline(glint, Color("f0d99a", 0.17 + hot * 0.1), 0.75, true)

func _ellipse(center: Vector2, radius: Vector2, color: Color, filled: bool) -> void:
	var points := PackedVector2Array()
	for i in 49: points.append(center + Vector2.from_angle(i * TAU / 48.0) * radius)
	if filled: draw_colored_polygon(points, color)
	else: draw_polyline(points, color, 0.9, true)
