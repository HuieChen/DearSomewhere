extends Node2D
const Marks = preload("res://modules/restaurant/world/seasoning_marks.gd")
var canvas: Control
var world: Node2D
var under_food := false
var _signature := -1

func _data() -> Dictionary:
	return canvas.presentation_data() if is_instance_valid(canvas) else world.plate_presentation

func _process(_delta:float) -> void:
	if not is_visible_in_tree(): return
	var center:Vector2 = canvas.center() if is_instance_valid(canvas) else world.plate.center
	var radius:Vector2 = canvas.radius() if is_instance_valid(canvas) else Vector2(100,20)
	var next := hash([_data().get("strokes",[]),center,radius,under_food])
	if next != _signature:
		_signature = next
		queue_redraw()

func _draw() -> void:
	var center:Vector2 = canvas.center() if is_instance_valid(canvas) else world.plate.center
	var radius:Vector2 = canvas.radius() if is_instance_valid(canvas) else Vector2(100,20)
	if minf(radius.x,radius.y)<=.0: return
	draw_set_transform(center,0.0,radius/320.0)
	for stroke:Dictionary in _data().get("strokes",[]):
		if bool(stroke.get("under_food",false))==under_food: Marks.paint(self,stroke)
	draw_set_transform(Vector2.ZERO)
