extends Control
signal picked(index:int)
const ART:=preload("res://assets/chess_corner/carved_pieces.png")
const FONT:=preload("res://assets/fonts/DearRounded.tres")
const EDGE:=Color("#513f38")
const HONEY:=Color("#d6af7b")
const INK:=Color("#58483c")
const MOSS:=Color("#70877d")
const LIGHT:=Color("#f0dab0")
const RED:=Color("#a6503b")
const LIP:=42.0
var model
var chess:=false
var selection:=-1
var cursor:=-1
var keyboard:=false
var press_at:=-1
var allowed:Array[int]=[]
var t:=1.0
var refusal:=-1
var reject_time:=0.0

func _ready() -> void:
	focus_mode=Control.FOCUS_ALL
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	mouse_exited.connect(func():if not keyboard:cursor=-1;queue_redraw())
	focus_entered.connect(func():if cursor<0:cursor=model.n*model.n/2;keyboard=true;queue_redraw())
	focus_exited.connect(func():keyboard=false;queue_redraw())

func pitch() -> float:
	return (size.x-LIP*2.0)/(model.n if chess else model.n-1)

func center(i:int) -> Vector2:
	var shift:=.5 if chess else 0.0
	return Vector2.ONE*LIP + Vector2(i%model.n+shift,i/model.n+shift)*pitch()

func index_at(pos:Vector2) -> int:
	var point:Vector2=(pos-Vector2.ONE*LIP)/pitch()
	if not chess:point+=Vector2(.5,.5)
	var xy:=Vector2i(point.floor())
	return xy.y*model.n+xy.x if Rect2i(0,0,model.n,model.n).has_point(xy) else -1

func _gui_input(event:InputEvent) -> void:
	if event is InputEventMouseMotion:
		keyboard=false
		cursor=index_at(event.position)
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		var i:=index_at(event.position)
		if event.pressed:
			grab_focus()
			keyboard=false
			press_at=i
		elif i>=0:
			if chess and press_at>=0 and press_at!=i and model.cells[press_at]>0:
				if selection!=press_at:picked.emit(press_at)
			picked.emit(i)
		if not event.pressed:press_at=-1
		accept_event()
	elif event is InputEventKey and event.pressed:
		var delta:Vector2i={KEY_LEFT:Vector2i.LEFT,KEY_RIGHT:Vector2i.RIGHT,KEY_UP:Vector2i.UP,KEY_DOWN:Vector2i.DOWN}.get(event.keycode,Vector2i.ZERO)
		if delta!=Vector2i.ZERO:
			if cursor<0:cursor=model.n*model.n/2
			var xy:=Vector2i(cursor%model.n,cursor/model.n)+delta
			cursor=clampi(xy.y,0,model.n-1)*model.n+clampi(xy.x,0,model.n-1)
		elif event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and not event.echo:
			if cursor>=0:picked.emit(cursor)
		else:return
		keyboard=true
		queue_redraw()
		accept_event()

func animate() -> void:
	t=0.0
	set_process(true)
	queue_redraw()

func reject(i:int) -> void:
	refusal=i
	reject_time=.34
	set_process(true)
	queue_redraw()

func _process(delta:float) -> void:
	t=minf(1.0,t+delta/.22)
	reject_time=maxf(0.0,reject_time-delta)
	queue_redraw()
	if t>=1.0 and reject_time==0.0:set_process(false)

func _plank(rect:Rect2,c:Color,notch:float) -> void:
	var a:=rect.position
	var b:=rect.end
	draw_colored_polygon(PackedVector2Array([a+Vector2(notch,0),Vector2(b.x-notch,a.y),Vector2(b.x,a.y+notch),b-Vector2(0,notch),b-Vector2(notch,0),Vector2(a.x+notch,b.y),Vector2(a.x,b.y-notch),a+Vector2(0,notch)]),c)

func _draw() -> void:
	if model==null:return
	var frame:=Rect2(Vector2.ZERO,size)
	_plank(Rect2(Vector2(6,14),size),Color("#332d2b88"),11)
	_plank(Rect2(Vector2(0,8),size),EDGE,10)
	_plank(frame,Color("#866749"),10)
	_plank(frame.grow(-4),HONEY,8)
	var span:=size.x-2*LIP
	var h:=pitch()
	if chess:
		for i in 64:
			var square:=Rect2(center(i)-Vector2.ONE*h*.5,Vector2.ONE*h)
			draw_rect(square,LIGHT if (i%8+i/8)%2==0 else MOSS)
			if i==selection or i==model.origin or i==model.last:draw_rect(square,Color("#f2bc5080") if i==selection else Color("#efce754d"))
		draw_rect(Rect2(LIP,LIP,span,span),INK,false,3)
		for i in 8:
			draw_string(FONT,Vector2(center(i).x-12,size.y-12),String.chr(97+i),HORIZONTAL_ALIGNMENT_CENTER,24,18,INK)
			draw_string(FONT,Vector2(8,center(i*8).y+7),str(8-i),HORIZONTAL_ALIGNMENT_CENTER,25,18,INK)
	else:
		for i in model.n:
			draw_line(center(i),center((model.n-1)*model.n+i),INK,2,true)
			draw_line(center(i*model.n),center(i*model.n+model.n-1),INK,2,true)
		var mid:int=model.n/2
		var star:int=2 if model.go else 3
		for p:Vector2i in [Vector2i(star,star),Vector2i(model.n-1-star,star),Vector2i(mid,mid),Vector2i(star,model.n-1-star),Vector2i(model.n-1-star,model.n-1-star)]:
			draw_circle(center(p.y*model.n+p.x),4,INK,true,-1,true)
	for i:int in allowed:
		draw_circle(center(i),7,Color("#604631af"),true,-1,true)
	if t<1:
		for i:int in model.captured:_piece(int(model.captured[i]),center(i)+Vector2(0,-12*t),1.0-t)
	for i in model.cells.size():
		var v:int=model.cells[i]
		if v==0:continue
		var pos:=center(i)
		if i==model.last and t<1:
			var end:=pos
			if chess and model.origin>=0:pos=center(model.origin).lerp(end,1.0-pow(1.0-t,3))
			pos.y-=sin(t*PI)*10.0 if chess else (1.0-t)*17.0
		_piece(v,pos,.29 if not chess and model.dead.has(i) else 1.0)
	if not chess and model.last>=0:
		var i:int=model.last
		draw_arc(center(i),h*.14,0,TAU,24,LIGHT if model.cells[i]>0 else EDGE,2.5,true)
	if not chess and not model.line.is_empty():
		draw_line(center(model.line[0]),center(model.line[-1]),RED,5,true)
	if cursor>=0 and model.result.is_empty():
		if not chess and model.cells[cursor]==0 and model.side==1 and not model.scoring:_piece(1,center(cursor),.32)
		elif chess or keyboard:draw_arc(center(cursor),h*.40,0,TAU,32,Color("#bf7548"),2.5,true)
	if refusal>=0 and reject_time>0:
		draw_arc(center(refusal),h*(.30+.16*(1.0-reject_time/.34)),0,TAU,28,Color(RED,reject_time/.34),4,true)

func _piece(v:int,p:Vector2,alpha:float) -> void:
	var h:=pitch()
	if chess:
		var dims:=Vector2.ONE*h*.91
		var region:=Rect2((absi(v)-1)*52,0 if v>0 else 52,52,52)
		draw_texture_rect_region(ART,Rect2(p-dims*.5+Vector2(2,3),dims),region,Color(.19,.16,.15,.17*alpha))
		draw_texture_rect_region(ART,Rect2(p-dims*.5,dims),region,Color(1,1,1,alpha))
	else:
		var r:=h*.414
		var dark:=v>0
		draw_circle(p+Vector2(1,3),r,Color(Color("#684c3a"),alpha*.52),true,-1,true)
		draw_circle(p,r,Color(Color("#303c45") if dark else Color("#a59073"),alpha),true,-1,true)
		draw_circle(p-Vector2(0,r*.10),r*.89,Color(Color("#48565e") if dark else Color("#f9e8c9"),alpha),true,-1,true)
		draw_arc(p-Vector2(r*.02,r*.07),r*.61,3.72,4.75,10,Color(Color("#839091") if dark else Color("#fff6df"),alpha),maxf(2,r*.10),true)
