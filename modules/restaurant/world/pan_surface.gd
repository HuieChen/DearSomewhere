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
	if controller.water_ml <= 0.0:
		rings.clear()
		return
	var fill: float = controller.world.pan_fill_ratio()
	var center := Geometry.water_center(fill)
	var radius := Geometry.water_radius(fill)
	var points := PackedVector2Array()
	for i in 48:
		var p := center + Vector2.from_angle(i * TAU / 48.0) * radius
		p.y += ((p.x-center.x)/radius.x) * clampf(controller.slosh*8.0, -5.0,5.0)
		points.append(p)
	draw_colored_polygon(points, Color("b6c9b6", 0.16))
	_draw_rings(center, radius, clampf(controller.slosh*8.0,-5.0,5.0))
	var boiling: float = controller.world.reactions.water_activity()
	if boiling <= 0.08: return
	for i in 8:
		var phase: float = fmod(controller.world._time * 1.8 + i * 0.173, 1.0)
		var p := center + Vector2(sin(i * 5.17) * radius.x * 0.72, cos(i * 3.1) * radius.y * 0.6)
		draw_arc(p, (1.5 + phase * 4) * boiling, 0, TAU, 12, Color("e2e7cf", (1.0 - phase) * 0.65), 1.0, true)
