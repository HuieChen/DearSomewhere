extends Node2D
## The same binding is seen edge-on in the stack and face-on at inspection.
## Project the boards, spine and page block separately so lettering stays on its face.
const Pile=preload("res://scripts/bookshop/book_pile.gd")
const Jacket=preload("res://scripts/bookshop/press_jacket.gd")
var shelf_group:=CanvasGroup.new()
var cover_group:=CanvasGroup.new()
var displaced:=0.
var shelf:Control
var cover:Control
var original:Pile
var above:Array[Pile]=[]
var spine_plane:=Node2D.new()
var board_plane:=Node2D.new()
var target:Rect2
var start:Vector2
var reach:Vector2
var origin:Vector2
var width_axis:Vector2
var length_axis:Vector2
var thickness:Vector2
var light:float
var animation:Tween
var putting_back:bool

func begin(stack:Control,view:Control,copy:Pile,title:String,author:String,en:bool,reverse:bool,done:Callable)->void:
	shelf=stack
	cover=view
	original=copy
	putting_back=reverse
	var n:=copy.number
	target=Jacket.frame(n)
	start=copy.get_transform().origin
	reach=copy.position-copy.rest
	for child in shelf.get_children():
		if child is Pile and child.rest.y<copy.rest.y:above.append(child)
	# No second interactive copy during flight.
	var edge:=Pile.new()
	edge.face_only=true
	edge.bind_copy(n,title,author,en,0,1,false)
	edge.position=Vector2.ZERO
	edge.rotation=0
	edge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	edge.focus_mode=Control.FOCUS_NONE
	spine_plane.add_child(edge)
	add_child(spine_plane)
	var board:=Jacket.new()
	board.imprint(n,title,author,en)
	board_plane.add_child(board)
	add_child(board_plane)
	if not above.is_empty():displaced=above[0].position.y-above[0].rest.y
	copy.hide()
	# Fade each page as a unit. Plate and paper shaders both write their own alpha.
	# Visit the new page first for the modal keyboard focus search.
	add_child(shelf_group if reverse else cover_group)
	add_child(cover_group if reverse else shelf_group)
	move_child(spine_plane,-1)
	move_child(board_plane,-1)
	shelf.reparent(shelf_group,false)
	cover.reparent(cover_group,false)
	var first:=1. if reverse else 0.
	pose(first)
	animation=create_tween()
	animation.tween_method(pose,first,1.-first,.34 if reverse else .44)
	animation.tween_callback(done)

func finish()->void:
	if animation and animation.is_valid():animation.kill()
	var keep:=shelf if putting_back else cover
	var discard:=cover if putting_back else shelf
	keep.reparent(get_parent(),false)
	if putting_back:
		for item in above:item.position=item.rest
		original.show()
	discard.hide()
	hide()
	queue_free()

func pose(t:float)->void:
	var turn:=smoothstep(.09,.96,t)
	var carry:=smoothstep(.07,1.,t)
	# Slide clear before opening the angle. The upper books settle by one spine.
	var drop:=smoothstep(.035,.40,t)
	for item in above:
		item.position.y=item.rest.y+lerpf(displaced,original.size.y-2.,drop)
	shelf_group.self_modulate.a=1.-smoothstep(.19,.70,t)
	cover_group.self_modulate.a=smoothstep(.76,.97,t)
	spine_plane.modulate.a=1.-smoothstep(.93,1.,t)
	board_plane.modulate.a=spine_plane.modulate.a
	self_modulate.a=spine_plane.modulate.a
	var roll:=turn*PI*.5
	var angle:=lerpf(original.rotation,PI*.5,turn)
	var along:=Vector2.from_angle(angle)
	length_axis=along*lerpf(original.size.x,target.size.y,turn)
	var exposed:=lerpf(original.depth.length(),target.size.x,turn)
	width_axis=Vector2.from_angle(lerpf(original.depth.angle()+original.rotation,0.,turn))*exposed
	thickness=along.orthogonal()*-original.size.y*cos(roll)
	var from:=start+(Vector2(original.size.x,0)+original.depth).rotated(original.rotation)*.5
	var direction:=-1. if reach.x<30. else 1.
	var draw_out:=Vector2(direction*maxf(0.,88.-absf(reach.x)),maxf(0.,68.-reach.y))
	var center:=from.lerp(target.get_center(),carry)
	center+=draw_out*smoothstep(0.,.26,t)*(1.-smoothstep(.26,.69,t))
	center.y-=sin(carry*PI)*68.
	origin=center-(width_axis+length_axis)*.5
	spine_plane.visible=turn<.997
	if spine_plane.visible:
		spine_plane.transform=Transform2D(length_axis/original.size.x,thickness/original.size.y,origin)
	board_plane.transform=Transform2D(width_axis/target.size.x,length_axis/target.size.y,origin)
	light=sin(PI*turn)
	queue_redraw()

func _draw()->void:
	var base:=origin+length_axis
	var edge:=base+width_axis
	var corners:=PackedVector2Array([origin,origin+width_axis,edge,edge+thickness,base+thickness,origin+thickness])
	for i in 4:
		var offset:=Vector2(3,6)*(i+1)*(.45+light)
		for j in corners.size():corners[j]+=offset
		draw_colored_polygon(corners,Color(.11,.06,.025,.068))
		for j in corners.size():corners[j]-=offset
	if absf(width_axis.cross(thickness))>1.:
		var border:=.045 if original.number!=3 else .025
		draw_colored_polygon([base,edge,edge+thickness,base+thickness],original.dye.darkened(.22))
		var a:=base+thickness*border
		var block:=thickness*(1.-2.*border)
		var width:=width_axis*.97
		draw_colored_polygon([a,a+width,a+width+block,a+block],Color("ead7b4"))
		for i in range(1,13):
			var line:=a+block*i/13.
			draw_line(line+width*(.04*(i%4)),line+width*(1.-.03*(i%5)),Color("85623c50"),1.,true)
		if original.number==6:
			var tie:=a+block*.55+width*.58
			var v:=Vector2(20,48).lerp(Vector2.DOWN*35,clampf(length_axis.normalized().y,0.,1.))
			var r:=width_axis.normalized()*17
			draw_colored_polygon([tie,tie+r,tie+r+v,tie+r*.5+v*.83,tie+v],Color("9a4431"))
