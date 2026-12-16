extends Control
## All movement is relative to the mouth, including the reverse reading sequence.
var office
var phase:=0
var kind:=0
var tag:=false
var opening:=false
var tween:Tween
var progress:=0.0
var image:Texture2D
var dragging:=false
var down:=Vector2.ZERO
var tray:Control
const TINT=["9fd4cc","b5d1df","64b69e","db9a52"]
const LIMIT=[3,3,2,1]

func _ready()->void:
	size=Vector2(1440,810)
	phase=3 if opening else 0
	progress=phase
	update_tray()

func update_tray()->void:
	if is_instance_valid(tray):remove_child(tray);tray.queue_free()
	tray=Control.new();tray.mouse_filter=MOUSE_FILTER_IGNORE;tray.size=size;add_child(tray)
	if phase==0 and not opening:
		for i in 4:
			var b=office.button(tray,"",Rect2(276+i*105,541,98,99),func():kind=i;queue_redraw(),true)
			b.name="Glass"+str(i)
			b.accessibility_name=office.t("瓶型","Bottle")+" "+str(i+1)
			b.draw.connect(func():
				b.draw_circle(Vector2(49,49),41,Color(TINT[i],.45))
				b.draw_rect(Rect2(39,10,20,24),Color(TINT[i]))
				if kind==i:b.draw_arc(Vector2(49,49),44,0,TAU,40,Color("ffebb9"),3,true))
	if not opening and phase in [1,2,3]:
		office.button(tray,office.t("系上 / 取下纸签","Toggle tag"),Rect2(874,542,238,55),func():tag=not tag;queue_redraw())
	var captions:=[office.t("卷起","Roll"),office.t("装入","Insert"),office.t("塞上木塞","Cork"),office.t("留给自己","Keep locally")]
	if opening:captions=[office.t("阅读","Read"),office.t("展开","Unroll"),office.t("取出","Draw out"),office.t("拔塞","Uncork")]
	office.button(tray,captions[phase],Rect2(817,651,264,57),advance).name="BottleNext"
	office.button(tray,office.t("返回","Back"),Rect2(331,651,225,57),back).name="BottleBack"
	queue_redraw()

func back()->void:
	if tween and tween.is_running():return
	if opening or phase==0:office.close_bottle()
	else:animate(phase-1)

func advance()->void:
	if tween and tween.is_running():return
	if not opening and office.work().pages.size()>LIMIT[kind]:
		var line=office.label(tray,office.t("纸卷太宽了，换大瓶或减少页数。","Too many sheets. Try a bigger bottle."),Rect2(453,131,650,44),22,Color("fff1cf"))
		get_tree().create_timer(2).timeout.connect(line.queue_free)
		return
	if opening and phase==0:office.close_bottle();return
	if not opening and phase==3:
		if office.keep("bottle",{"kind":kind,"tag":tag}):office.close_bottle()
		return
	animate(phase+(-1 if opening else 1))

func animate(to:int)->void:
	office.audio.play("PAPER_SLIDE")
	tween=create_tween()
	tween.tween_method(set_progress,progress,float(to),.38).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func():phase=to;update_tray())

func set_progress(value:float)->void:
	progress=value
	queue_redraw()

func _gui_input(e:InputEvent)->void:
	if tween and tween.is_running():return
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed:
			down=e.position
			dragging=Rect2(745,190,567,316).has_point(down) or (opening and phase==2 and Rect2(236,180,524,320).has_point(down))
		elif dragging:
			dragging=false
			if absf(progress-phase)>=.6:advance()
			else:animate(phase)
	if e is InputEventMouseMotion and dragging:
		var motion:Vector2=e.position-down
		var amt:float=absf(motion.y)/240 if (phase==0 or (opening and phase==1)) else (-motion.x if not opening else motion.x)/210
		set_progress(phase+clampf(amt,0,1)*(-1 if opening else 1))

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and dragging:
		dragging=false;set_progress(phase)

func _draw()->void:
	var glass:=Color(TINT[kind])
	var h:float=[98,138,108,80][kind]
	var shape:=PackedVector2Array()
	for side in [-1,1]:
		var half:=[Vector2(-247,0),Vector2(-244,h*.79),Vector2(-221,h),Vector2(32,h),Vector2(74,h*.88),Vector2(118,53),Vector2(135,39),Vector2(248,39),Vector2(248,0)]
		if kind==1:
			half=[]
			for i in 21:half.append(Vector2(-64-178*cos(i*.142),h*sin(i*.142)))
			half.append_array([Vector2(135,39),Vector2(248,39),Vector2(248,0)])
		if side>0:half.reverse()
		for p in half:shape.append(Vector2(p.x,p.y*side))
	var filled:=clampf(progress-1,0,1)
	var cork:=clampf(progress-2,0,1)
	var tilt:float=sin(filled*PI)*.19 if opening else 0.0
	draw_set_transform(Vector2(508,352),tilt)
	draw_rect(Rect2(-233,h-8,311,22),Color("57301e"))
	draw_colored_polygon(shape,Color(glass,.59))
	var roll:=minf(progress,1)
	var r:=Rect2(Vector2(364,0).lerp(Vector2(-196,0),filled),Vector2(249,lerpf(350,48,roll)))
	r.position.y-=r.size.y*.5
	draw_rect(r,Color("f7e4bd"))
	if image:draw_texture_rect_region(image,r,Rect2(Vector2.ZERO,image.get_size()*Vector2(1,r.size.y/350)))
	draw_rect(Rect2(r.position.x,r.end.y-14*roll,r.size.x,14*roll),Color("dbb887"))
	draw_line(Vector2(r.end.x,r.position.y),r.end,Color("af804c"),3,true)
	draw_colored_polygon(shape,Color(glass,.28))
	draw_polyline(shape,Color(glass.lightened(.24),.95),5,true)
	draw_line(Vector2(-190,-h+22),Vector2(22,-h+22),Color("fffce6a8"),9,true)
	draw_rect(Rect2(219,-48,37,96),Color(glass,.56))
	draw_rect(Rect2(219,-48,37,96),glass.lightened(.29),4)
	if tag:
		draw_line(Vector2(182,-38),Vector2(177,81),Color("dab77a"),5)
		draw_rect(Rect2(140,70,82,54),Color("f3dfb5"))
		draw_circle(Vector2(180,81),5,Color("ac7555"))
	draw_set_transform(Vector2.ZERO,0)
	var plug:=Vector2(1069,505).lerp(Vector2(737,319),cork)
	draw_rect(Rect2(plug,Vector2(91,66)),Color("c58951"))
	draw_rect(Rect2(plug+Vector2(2,48),Vector2(87,16)),Color("996435"))
	draw_line(plug+Vector2(68,3),plug+Vector2(68,63),Color("85562d"),4)

