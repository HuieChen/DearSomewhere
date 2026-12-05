extends Button
## A generous hit area around a real carried object, without an empty cell.
var artwork:Control
var selected:=false:
	set(value):selected=value;set_process(true);queue_redraw()
var _rest:=Vector2.ZERO
var _lift:=0.0

func _ready()->void:
	for event:Signal in [mouse_entered,mouse_exited,focus_entered,focus_exited]:
		event.connect(func():set_process(true);queue_redraw())

func attach_art(node:Control)->void:
	artwork=node
	_rest=artwork.position
	artwork.pivot_offset=artwork.size*.5

func _process(delta:float)->void:
	if not is_instance_valid(artwork):return
	var active:=selected or is_hovered() or has_focus()
	_lift=lerpf(_lift,1.0 if active else 0.0,1.0-exp(-18.0*delta))
	artwork.position=_rest+Vector2(0,-5*_lift)
	artwork.scale=Vector2.ONE*(1.0+.045*_lift)
	if absf(_lift-(1.0 if active else 0.0))<.001:set_process(false)

func _draw()->void:
	if not has_focus():return
	# Keyboard focus belongs to the object, not a permanently painted frame.
	var y:=size.y-3
	draw_line(Vector2(size.x*.37,y),Vector2(size.x*.63,y),Color("426f68"),2.5,true)
