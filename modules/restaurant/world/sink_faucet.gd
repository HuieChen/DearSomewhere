extends Node2D
var controller: Node2D
var basin: Node2D
func _ready() -> void:
	basin = Node2D.new()
	basin.z_index = 2
	controller.world.add_child(basin)
	basin.draw.connect(_draw_basin)
func _process(_dt: float) -> void:
	basin.queue_redraw()
func _exit_tree() -> void:
	if is_instance_valid(basin): basin.queue_free()
# Native projected outline of the bowl, measured on the artist's 589 by 108 cutout.
const BASIN_RECT := Rect2(207,717,405,75)
# The contact plane lies inside the bowl. Leave room between the tap
# and the water, and project only the lower wall behind the counter lip.
const SINK_FLOOR_Y := 755.0
const INTERIOR := [Vector2(190, 14), Vector2(567, 16), Vector2(486, 92), Vector2(35, 87)]
const FLOOR := [Vector2(213, 70), Vector2(405, 72), Vector2(392, 83), Vector2(192, 81)]

static func basin_point(pixel: Vector2) -> Vector2:
	return BASIN_RECT.position + pixel * (BASIN_RECT.size / Vector2(589,108))

func water_shape(fill: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	if controller.world.backdrop_script != null:
		for i in 4: points.append(basin_point(FLOOR[i].lerp(INTERIOR[i],fill)))
	else:
		var lower := [Vector2(38,723),Vector2(334,723),Vector2(316,739),Vector2(21,739)]
		var upper := [Vector2(45,650),Vector2(422,650),Vector2(337,739),Vector2(17,739)]
		for i in 4: points.append(lower[i].lerp(upper[i],fill))
	return points

func sink_surface_y() -> float:
	var fill := clampf(controller.world.sink_water_ml / controller.world.SINK_HOLD_ML, 0, 1)
	var shape := water_shape(fill)
	return (shape[0].y + shape[2].y) * .5

func contains_sink_x(x: float) -> bool:
	if controller.world.backdrop_script != null: return x>BASIN_RECT.position.x and x<BASIN_RECT.end.x
	return x>35.0 and x<370.0

func front_spill_origin() -> Vector2:
	return basin_point(INTERIOR[2])+Vector2(2,3) if controller.world.backdrop_script != null else Vector2(343,744)

func rinse_contact(p: Vector2) -> bool:
	if controller.world.backdrop_script == null: return Rect2(100,615,245,165).has_point(p)
	var spout := outlet()
	return Rect2(spout-Vector2(35,6),Vector2(70,maxf(65.0,sink_surface_y()-spout.y+26.0))).has_point(p)

func _draw_basin() -> void:
	var fill := clampf(controller.world.sink_water_ml / controller.world.SINK_HOLD_ML, 0, 1)
	if fill < .0001: return
	var shape := water_shape(fill)
	var tint: Color = controller.runoff.sink_colour()
	tint.a = minf(.55,fill*2)
	basin.draw_colored_polygon(shape,tint)
	basin.draw_polyline(PackedVector2Array([shape[0],shape[1],shape[2]]),Color(.79,.9,.85,.4*fill),1.8,true)
	for i in 3:
		var depth := .26 + i*.23
		var left := shape[0].lerp(shape[3],depth)
		var right := shape[1].lerp(shape[2],depth)
		var t := .17+i*.19+sin(controller.world._time*1.7+i)*.02
		basin.draw_line(left.lerp(right,t),left.lerp(right,t+.09),Color(.82,.9,.85,.15*fill),1.2,true)
const HANDLE_RECT := Rect2(158, 593, 66, 52)
const TRUCK_TAP := Rect2(385,644,104,35)
const TRUCK_OUTLET := Vector2(450,720)

func outlet() -> Vector2:
	return TRUCK_OUTLET if controller.world.backdrop_script != null else Vector2(200, 562)

func can_rinse(center: Vector2, half_size: Vector2) -> bool:
	if controller.world.backdrop_script == null:
		return Rect2(100, 615, 245, 165).has_point(center)
	var spout := outlet()
	return absf(center.x - spout.x) <= half_size.x and center.y + half_size.y >= spout.y and center.y - half_size.y <= sink_surface_y()

# The controls sit on the back strip, behind the rim of a docked pan.
# Keep the old side targets as well, so a player reaching behind the pan can
# still shut the water off. A click on the central stream is not a handle.
const TAP_LEFT := Vector2(407, 663)
const TAP_RIGHT := Vector2(470, 663)

func hits_handle(p: Vector2) -> bool:
	if controller.world.backdrop_script == null: return HANDLE_RECT.has_point(p)
	if TRUCK_TAP.has_point(p): return p.x < 431.0 or p.x >= 440.0
	# Retain the wider reach over an empty sink. Once the pot is seated,
	# its contents and the visible stream must not act as faucet switches.
	if not (Rect2(385, 679, 46, 74).has_point(p) or Rect2(440, 679, 46, 74).has_point(p)): return false
	if controller.contains(p): return false
	return controller.world._food_at(p) == null

func _draw_truck_tap() -> void:
	var tex := preload("res://modules/restaurant/assets/truck_art.gd").texture("tap")
	const Contours = preload("res://modules/restaurant/assets/vector_tap.gd")
	# Reuse the original outlines. In the overhead view the riser is foreshortened
	# but the bent outlet still extends over the pan to the actual water source.
	var base := Vector2(TAP_LEFT.x, TAP_LEFT.y + 4.0)
	var end := Vector2(TAP_RIGHT.x, base.y)
	draw_line(base + Vector2(0, 1.5), end + Vector2(0, 1.5), Color("70533774"), 13, true)
	draw_line(base, end, Color("988a7a"), 12, true)
	draw_line(base, end, Color("c4b7a7"), 9, true)
	for side in 2:
		var anchor := TAP_LEFT if side == 0 else TAP_RIGHT
		var region := Rect2i(0,50,15,16) if side == 0 else Rect2i(50,50,14,16)
		var pivot := Vector2(float(region.get_center().x), 62.0)
		draw_circle(anchor+Vector2(0,3), 8.5, Color("847967"), true, -1, true)
		draw_set_transform_matrix(Transform2D(controller.faucet_amount * 0.44, Vector2(1.32,0.94), 0.0, anchor) * Transform2D(0.0,-pivot))
		Contours.paint(self, tex, region)
		draw_set_transform(Vector2.ZERO)
	var origin := Vector2(TRUCK_OUTLET.x - 51, TAP_LEFT.y - 17)
	draw_set_transform(origin,0,Vector2(1,.6))
	Contours.paint(self, tex, Rect2i(0,0,64,21))
	draw_set_transform(origin + Vector2(0,9),0,Vector2(1,.22))
	Contours.paint(self, tex, Rect2i(20,19,21,47))
	# Extend only the straight pipe between the fixed outlet and the arch.
	# Preserve the painted thickness and the size of the two handles.
	var neck := origin.y + 12.0
	var length_scale := (TRUCK_OUTLET.y + 8.0 - neck) / 28.0
	draw_set_transform(Vector2(origin.x,neck - 19.0 * length_scale),0,Vector2(1,length_scale))
	Contours.paint(self, tex, Rect2i(42,19,20,28))
	draw_set_transform(Vector2.ZERO)

func _draw() -> void :
	var in_truck:bool=controller.world.backdrop_script!=null
	if in_truck:
		_draw_truck_tap()
	else:
		var texture:Texture2D=preload("res://modules/restaurant/assets/supplementary/faucet.png")
		draw_texture_rect_region(texture,Rect2(117,533,94,113),Rect2(97,217,916,1102))
		var pivot := Vector2(158, 618)
		var tip := pivot + Vector2(40, 0).rotated(controller.faucet_amount * PI * 0.42)
		draw_line(pivot, tip, Color("ad9f90") if in_truck else Color("344b58"), 11, true)
		draw_line(pivot + Vector2(0,-2), tip + Vector2(0,-2), Color("d1c4b5") if in_truck else Color("8293a0"), 3, true)
	if controller.faucet_on and controller.world.controls_enabled and not stream_over_held_pan():
		draw_stream(self)

func stream_over_held_pan() -> bool:
	return controller.world.controls_enabled and controller.faucet_on and (controller.active or controller.falling) and controller.tap_impact().is_finite()

func draw_stream(target: Node2D) -> void:
	var contact: Vector2 = controller.tap_impact()
	var source := outlet()
	var end_y := contact.y if contact.is_finite() else sink_surface_y()
	var stream := PackedVector2Array()
	var shine := PackedVector2Array()
	for i in 33:
		var t := float(i)/32.0
		var y := lerpf(source.y, end_y, t)
		var x: float = source.x + sin(controller.world._time*8.0-t*7.0)*0.45*t
		stream.append(Vector2(x,y))
		shine.append(Vector2(x-0.7,y))
	var width: float = 1.0+sqrt(controller.faucet_amount)*4.0
	target.draw_polyline(stream,Color(0.67,0.83,0.80,0.46),width,true)
	target.draw_polyline(shine,Color(0.93,0.96,0.87,0.5),width*0.25,true)
	for i in 3:
		var phase: float = fmod(controller.world._time*1.2+i/3.0,1.0)
		var ring := PackedVector2Array()
		for k in 33: ring.append(Vector2(source.x,end_y)+Vector2(cos(k*TAU/32.0),sin(k*TAU/32.0)*0.24)*(3+phase*14))
		target.draw_polyline(ring,Color(0.86,0.93,0.85,(1-phase)*0.25*controller.faucet_amount),1.0,true)

func overflow_path(side: float) -> PackedVector2Array:
	var geometry = preload("res://modules/restaurant/world/pan_geometry.gd")
	var lip_x: float = geometry.CENTER.x + side * 106.0
	var path := PackedVector2Array()
	for point in [geometry.CENTER + Vector2(side * 91.0, 18.0), Vector2(lip_x, geometry.front_y(lip_x)), geometry.CENTER + Vector2(side * 127.0, 33.0), geometry.CENTER + Vector2(side * 132.0, 69.0)]:
		path.append(controller.point(point))
	path.append(Vector2(path[-1].x + side * 5.0, maxf(741.0, path[-1].y + 20.0)))
	return path
