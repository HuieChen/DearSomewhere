extends Control
## A bound sheet between two spreads. Render the two actual reader canvases
## once, then use the printed recto and verso without a screen readback.
const COLS:=36
const ROWS:=10
const FRAME:=Vector2(1600,900)
const CENTER:=800.
const Binding=preload("res://scripts/bookshop/binding_art.gd")
var side:int
var width:float
var top:float
var height:float
var curl:float
var angle:=0.
var pull_y:=0.
var pending:Dictionary
var old:Control
var incoming:Control
var front:Texture2D
var back:Texture2D
var settle:Tween
var focused_button:=NodePath()

func begin(previous:Control,target:Control,next_route:Dictionary,edge:int)->void:
	name="TurningLeaf"
	size=FRAME
	mouse_filter=MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	old=previous
	incoming=target
	pending=next_route
	side=edge
	var book:=old.get_node("OpenVolume") as Binding
	width=CENTER-book.edge
	top=book.top
	height=852.-1.59*top
	curl=book.curvature()
	var focus:=get_viewport().gui_get_focus_owner()
	if focus and old.is_ancestor_of(focus) and focus.name in [&"Next",&"Prev"]:
		focused_button=old.get_path_to(focus)
	front=print_spread(old)
	back=print_spread(incoming)
	queue_redraw()

func print_spread(sheet:Control)->Texture2D:
	# The controls live on the desk. Only printed page numbers belong on
	# the travelling leaf. Keep the original controls for selection on return.
	for key in ["Prev","Next","ReadProgress"]:
		if sheet.has_node(key):sheet.get_node(key).hide()
	var view:=SubViewport.new()
	view.size=Vector2i(1600,900)
	view.disable_3d=true
	view.gui_disable_input=true
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(view)
	sheet.reparent(view,false)
	return view.get_texture()

func follow(distance:float,rise:float)->void:
	# The grip moves along the table, not at a constant angular speed.
	pull_y=clampf(rise,-125.,90.)
	bend(acos(clampf(1.-distance/width,-1.,1.)))

func bend(value:float)->void:
	angle=value
	queue_redraw()

func release(forward:bool,done:Callable)->void:
	var target:=PI if forward else 0.
	var travel:=absf(target-angle)/PI
	if travel<.001:
		done.call()
		return
	settle=create_tween().set_trans(Tween.TRANS_SINE)
	settle.set_ease(Tween.EASE_IN_OUT if travel>.94 else Tween.EASE_OUT)
	settle.tween_method(bend,angle,target,.09+.21*travel)
	settle.tween_callback(done)

func finish(keep:Control)->void:
	if settle:settle.kill()
	keep.reparent(get_parent(),false)
	for key in ["Prev","Next","ReadProgress"]:
		if keep.has_node(key):keep.get_node(key).show()
	restore_button(keep,focused_button)
	hide()
	queue_free()

static func restore_button(sheet:Control,button:NodePath)->void:
	if button.is_empty():return
	if sheet.has_node(button):
		sheet.get_node(button).grab_focus()
	else:
		# At either end, a second Enter must not activate Close or go back.
		sheet.focus_mode=Control.FOCUS_CLICK
		sheet.grab_focus()

func _draw()->void:
	if not front or not back:return
	# The exposed leaves below the sheet never move.
	var left:=Rect2(0,0,CENTER,FRAME.y)
	var right:=Rect2(CENTER,0,CENTER,FRAME.y)
	draw_texture_rect_region(front,left if side>0 else right,left if side>0 else right)
	draw_texture_rect_region(back,right if side>0 else left,right if side>0 else left)
	var lift:=sin(angle)
	var points:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var light:=PackedColorArray()
	var boundary:=PackedVector2Array()
	var step:=width/COLS
	# Integrate strips of equal material length. The hand at the bottom
	# leads the top of the sheet. Both the twist and the camber vanish at rest.
	for j in ROWS+1:
		var v:=float(j)/ROWS
		var along:=0.
		var z:=0.
		var lead:=(.43-pull_y*.0015)*(v-.72)
		var far:=0.
		var near:=0.
		for i in COLS+1:
			var t:=float(i)/COLS
			var slope:=angle+lift*(1.95*(t-.5)+lead*t*1.6)
			if i>0:
				var tangent:=slope-lift*(1.95+lead*1.6)*.5/COLS
				along+=step*cos(tangent)
				z+=step*sin(tangent)
			var edge:=curl*(1.-sin(t*2.4))*(1.-t)
			var y:=top+v*height+edge
			var depth:=z/width
			var x:=side*along*(1.+depth*.065)
			# Most of the vertical pull belongs to the corner in the hand.
			# Let the far edge bow a little, without clipping it on a shallow binding.
			var far_edge:=-depth*top*.44+lift*t*t*clampf(pull_y*.14,-top*.28,8.)
			var grip:=pull_y*lift*t*t*.86-5.*depth
			var shift:=lerpf(far_edge,grip,v)
			points.append(Vector2(CENTER+x,y+shift))
			uv.append(Vector2(CENTER+side*width*t,y)/FRAME)
			var sheen:=cos(slope)
			var tone:=1.-lift*(.16*(1.-absf(sheen))+.065*(1.-t)-.115*sin(slope*2.)*side)
			light.append(Color(tone,tone,tone-.026*depth))
			far=maxf(far,x+z*.145)
			near=minf(near,x+z*.145)
		boundary.append(Vector2(near,far))
	shadow(boundary,lift)
	# A strip turns its back to the reader as its projected tangent changes sign.
	# Each triangle uses only one printed face, even at the rolling silhouette.
	var right_side:=PackedInt32Array()
	var reverse:=PackedInt32Array()
	for i in COLS:
		for j in ROWS:
			var a:=j*(COLS+1)+i
			var b:=a+COLS+1
			var first:=right_side if (points[a+1].x-points[a].x)*side>=0 else reverse
			var second:=right_side if (points[b+1].x-points[b].x)*side>=0 else reverse
			first.append(a)
			first.append(a+1)
			first.append(b)
			second.append(b)
			second.append(b+1)
			second.append(a+1)
	if not right_side.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),right_side,points,light,uv,PackedInt32Array(),PackedFloat32Array(),front.get_rid())
	if not reverse.is_empty():
		for i in uv.size():uv[i].x=1.-uv[i].x
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),reverse,points,light,uv,PackedInt32Array(),PackedFloat32Array(),back.get_rid())
	var rim:=PackedVector2Array()
	for j in ROWS+1:rim.append(points[j*(COLS+1)+COLS])
	draw_polyline(rim,Color(.38,.25,.13,.42*lift),1.4,true)

func shadow(boundary:PackedVector2Array,lift:float)->void:
	# Penumbra opens with the height of the leaf and contracts at contact.
	var spread:=4.+61.*lift
	var pts:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	for j in ROWS+1:
		var y:=top+height*j/ROWS+lift*(7.+17.*j/ROWS)
		var lo:=boundary[j].x
		var hi:=boundary[j].y
		for x:float in [lo-spread,lo,0.,hi,hi+spread]:
			pts.append(Vector2(CENTER+x,y))
		for strength:float in [0.,.12,.24,.17,0.]:
			colors.append(Color(.18,.09,.035,strength*lift))
		if j==ROWS:break
		for k in 4:
			var n:=j*5+k
			indices.append_array(PackedInt32Array([n,n+1,n+5,n+1,n+6,n+5]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,pts,colors)
