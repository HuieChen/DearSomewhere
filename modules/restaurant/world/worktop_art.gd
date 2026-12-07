extends Node2D
## The burner stays on the worktop when the pan is lifted.
var world: Node2D
var flame_level := 0.0

func _process(_delta: float) -> void:
	if world.backdrop_script == null:
		return
	var strength := 0.0
	if world.cooking:
		strength = {"low": .38, "medium": .67, "high": 1.0}.get(world.heat_level, .67)
	if strength > 0.0 or not is_equal_approx(strength, flame_level):
		flame_level = strength
		queue_redraw()

func _draw() -> void:
	if world.backdrop_script == null:
		return
	var outline := PackedVector2Array([Vector2(645, 691),Vector2(929, 691),Vector2(1003, 804),Vector2(606, 804)])
	draw_colored_polygon(PackedVector2Array([Vector2(606, 782),Vector2(1003, 782),Vector2(990, 819),Vector2(613, 819)]),Color("52443a"))
	draw_colored_polygon(outline,Color("797064"))
	draw_line(Vector2(614, 806),Vector2(994, 806),Color("998672"),3.0,true)
	_ring(Vector2(779, 780),Vector2(111, 25),Color("322d2b"))
	_ring(Vector2(779, 767),Vector2(99, 24),Color("4c4540"))
	if flame_level > 0.0:
		for i in 8:
			var x := 695.0 + i * 24.0
			var base := 795.0 + sin(i * PI / 7.0) * 10
			var height := 8.0 + flame_level * (21.0 + 2.5 * sin(world._time * 14.0 + i))
			_flame(Vector2(x, base), height)
	for x in [690.0, 861.0]:
		draw_line(Vector2(x-12, 773),Vector2(x+16, 749),Color("35302d"),8.0,true)

func _ring(center: Vector2, extent: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 30:
		points.append(center + Vector2.from_angle(i * TAU / 30.0) * extent)
	draw_colored_polygon(points,color)

func _flame(base: Vector2, height: float) -> void:
	draw_colored_polygon(PackedVector2Array([base+Vector2(-9,0),base+Vector2(-7,-height*.47),base+Vector2(3,-height),base+Vector2(9,-height*.4),base+Vector2(7,1)]),Color("4d9dad"))
	draw_colored_polygon(PackedVector2Array([base+Vector2(-4,0),base+Vector2(2,-height*.57),base+Vector2(5,0)]),Color("bee6db"))
