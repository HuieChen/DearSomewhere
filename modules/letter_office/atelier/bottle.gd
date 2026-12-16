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
const Coast=preload("tide.gd")
var water:TextureRect
const StockUI=preload("res://scripts/ui/paper_ui.gd")
var at_sea:=false
var released:=false
var distance:=0.0
var tide:=0.0
var cork_seated:=false
const TINT=["9fd4cc","b5d1df","64b69e","db9a52"]
const LIMIT=[3,3,2,1]

func _ready()->void:
	size=Vector2(1440,810)
	phase=3 if opening else 0
	progress=phase
	cork_seated=opening
	for key:String in ["in","out"]:
		var wav:=AudioStreamWAV.load_from_buffer(FileAccess.get_file_as_bytes("res://modules/letter_office/atelier/art/cork_"+key+".wav.bin"))
		if wav:office.audio.bank["cork_close" if key=="in" else "cork_pop"]=wav
	update_tray()

func update_tray()->void:
	if is_instance_valid(tray):remove_child(tray);tray.queue_free()
	tray=Control.new();tray.mouse_filter=MOUSE_FILTER_IGNORE;tray.size=size;add_child(tray)
	if at_sea:
		shore_tray()
		return
	if phase==0 and not opening:
		for i in 4:
			var b=office.button(tray,"",Rect2(276+i*105,541,98,99),func():kind=i;queue_redraw(),true)
			b.name="Glass"+str(i)
			b.accessibility_name=office.t("瓶型","Bottle")+" "+str(i+1)
			b.draw.connect(func():
				b.draw_set_transform(Vector2(49,49),-PI*.5,Vector2(.15,.21))
				var outline:=silhouette([78,86,73,69][i])
				b.draw_colored_polygon(outline,Color(TINT[i]))
				b.draw_rect(Rect2(225,-62,34,124),Color(TINT[i]).lightened(.27))
				b.draw_line(Vector2(-184,-49),Vector2(72,-49),Color("fff9dcba"),12)
				b.draw_set_transform_matrix(Transform2D.IDENTITY)
				if kind==i:b.draw_line(Vector2(22,94),Vector2(76,94),Color("ffebb9"),3,true))
	if not opening and phase in [1,2,3]:
		office.button(tray,office.t("系上 / 取下纸签","Toggle tag"),Rect2(485,526,238,55),func():tag=not tag;queue_redraw())
	var hints:=[office.t("从下往上卷起信纸","Roll up from the bottom edge"),office.t("向左把纸卷送进瓶口","Slide the roll left into the bottle"),office.t("将木塞向上推至瓶口","Lift the cork to the mouth"),office.t("瓶口封好了，去海边放流吧。","Corked and ready for the shore.")]
	if opening:hints=[office.t("展开的信","Your letter"),office.t("向下展开信纸","Unroll the paper downwards"),office.t("向右抽出纸卷","Pull the scroll to the right"),office.t("向右拔出木塞","Pull the cork to the right")]
	var hint=office.label(tray,hints[phase],Rect2(394,59,652,52),22,Color("573b29"))
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	hint.add_theme_stylebox_override("normal",StockUI.Fittings.stock("paper",StockUI.STOCK_TINT,Vector2(9,3)))
	var captions:=[office.t("卷起","Roll"),office.t("装入","Insert"),office.t("塞上木塞","Cork"),office.t("留给自己","Keep locally")]
	if opening:captions=[office.t("阅读","Read"),office.t("展开","Unroll"),office.t("取出","Draw out"),office.t("拔塞","Uncork")]
	var ready_for_sea:=not opening and phase==3
	if ready_for_sea:
		office.button(tray,office.t("去海边放流","Take to shore"),Rect2(854,651,250,57),go_to_sea).name="BottleSea"
		Coast.paper(tray,office.t(Coast.OFFLINE,Coast.OFFLINE_EN),Rect2(528,731,384,44),17)
	office.button(tray,captions[phase],Rect2(580 if ready_for_sea else 817,651,249,57),advance).name="BottleNext"
	office.button(tray,office.t("返回","Back"),Rect2(331,651,225,57),back).name="BottleBack"
	queue_redraw()

func go_to_sea()->void:
	if phase!=3 or opening or at_sea:return
	at_sea=true;dragging=false;distance=0;tide=0
	water=Coast.water(self,true)
	queue_redraw()
	update_tray()
	office.audio.play("SEA_WAVE",.5)

func shore_tray()->void:
	if released and distance<1:return
	var msg:String=office.t("向上推瓶子，或点「放入海中」","Push the bottle up or tap Set adrift")
	if released:msg=office.t("已放流。私人信箱里留了一份副本。","Adrift. A copy remains in your mailbox.")
	var hint=office.label(tray,msg,Rect2(383,52,674,55),21,Color("573b29"))
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	hint.add_theme_stylebox_override("normal",StockUI.Fittings.stock("paper",StockUI.STOCK_TINT,Vector2(9,3)))
	var n:=Coast.list_mail(Coast.arrived(office.day),false).size()
	office.button(tray,office.t("海上来信  %d","Sea mail (%d)")%n,Rect2(54,51,234,57),office.open_coast).name="ShoreLetters"
	Coast.paper(tray,office.t(Coast.OFFLINE,Coast.OFFLINE_EN),Rect2(510,124,420,44),17)
	if released:
		office.button(tray,office.t("回到工作台","Back to the desk"),Rect2(583,701,274,59),office.close_bottle).name="ShoreDone"
	else:
		office.button(tray,office.t("返回","Back"),Rect2(392,698,210,57),leave_shore).name="ShoreBack"
		office.button(tray,office.t("放入海中","Set adrift"),Rect2(819,698,223,57),release_bottle).name="ShorePush"

func leave_shore()->void:
	if released:return
	at_sea=false;dragging=false;distance=0
	if is_instance_valid(water):remove_child(water);water.queue_free();water=null
	update_tray();queue_redraw()

func release_bottle()->void:
	if not at_sea or released:return
	if not office.keep("bottle",{"kind":kind,"tag":tag,"adrift":true}):
		distance=0
		office.label(tray,office.t("信还没有存好，请重试。","Could not save. Please try again."),Rect2(548,146,436,48),20)
		return
	released=true;dragging=false;update_tray()
	office.audio.play("SEA_WAVE",.86)
	tween=create_tween()
	tween.tween_property(self,"distance",1.0,4.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(update_tray)

func _process(delta:float)->void:
	if not at_sea or not visible:return
	tide+=delta
	queue_redraw()

func sea_input(e:InputEvent)->void:
	if released:return
	if e is InputEventMouseButton and e.canceled:
		dragging=false;distance=0;return
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed:
			down=e.position
			var local:Vector2=(down-Vector2(702+16*sin(tide*1.4),534+7*sin(tide*2.2))).rotated(.31-.037*sin(tide*2.2))
			dragging=Rect2(-180,-70,410,140).has_point(local)
		elif dragging:
			dragging=false
			distance=clampf((down.y-e.position.y)/446.0,0,.45)
			if distance>=.16:release_bottle()
			else:distance=0
	if e is InputEventMouseMotion and dragging:
		distance=clampf((down.y-e.position.y)/446.0,0,.45)

func back()->void:
	if tween and tween.is_running():return
	if opening:
		office.close_bottle();office.back_to_edit();office.archive()
	elif phase==0:office.close_bottle()
	else:animate(phase-1)

func advance()->void:
	if tween and tween.is_running():return
	if not opening and office.work().pages.size()>LIMIT[kind]:
		set_progress(float(phase))
		var line=office.label(tray,office.t("纸卷太宽了，换大瓶或减少页数。","Too many sheets. Try a bigger bottle."),Rect2(453,131,650,44),22,Color("fff1cf"))
		get_tree().create_timer(2).timeout.connect(line.queue_free)
		return
	if opening and phase==0:office.close_bottle();return
	if not opening and phase==3:
		if office.keep("bottle",{"kind":kind,"tag":tag}):office.close_bottle()
		return
	animate(phase+(-1 if opening else 1))

func animate(to:int)->void:
	if maxi(phase,to)<3:office.audio.play("PAPER_SLIDE")
	tween=create_tween()
	var time:=.85 if mini(phase,to)==0 else .62
	tween.tween_method(set_progress,progress,float(to),maxf(.12,time*absf(to-progress))).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func():phase=to;update_tray())

func set_progress(value:float)->void:
	if value>=2.87 and not cork_seated:
		office.audio.play("CORK_CLOSE",1.0);cork_seated=true
	elif value<=2.72 and cork_seated:
		office.audio.play("CORK_OPEN",1.0);cork_seated=false
	progress=value
	queue_redraw()

func _gui_input(e:InputEvent)->void:
	if tween and tween.is_running():return
	if at_sea:sea_input(e);return
	if (opening and phase==0) or (not opening and phase==3):return
	var step:=phase-1 if opening else phase
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.canceled:
			dragging=false;set_progress(phase)
			return
		if e.pressed:
			down=e.position
			var grips:=[Rect2(852,96,391,509),Rect2(832,260,418,179),Rect2(990,456,205,129)]
			if opening:grips=[Rect2(822,242,434,198),Rect2(412,216,530,252),Rect2(902,245,194,170)]
			dragging=grips[step].has_point(down)
		elif dragging:
			track(e.position,step)
			dragging=false
			if absf(progress-phase)>=.5:advance()
			else:animate(phase)
	if e is InputEventMouseMotion and dragging:
		track(e.position,step)

func track(at:Vector2,step:int)->void:
	var motion:Vector2=at-down
	var amt:float=-motion.y/214 if step==0 else (-motion.x/430 if step==1 else -motion.y/163)
	if opening:amt=-amt if step!=2 else motion.x/107
	set_progress(phase+clampf(amt,0,1)*(-1 if opening else 1))

func _notification(what:int)->void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT] and dragging:
		dragging=false;set_progress(phase)
		if at_sea and not released:distance=0

func oval(at:Vector2,extent:Vector2,tint:Color)->void:
	var path:=PackedVector2Array()
	for j in 40:path.append(at+Vector2.from_angle(j*TAU/40)*extent)
	draw_colored_polygon(path,tint)

func silhouette(h:float)->PackedVector2Array:
	# Bottle lies on its side. The rim and the inner scroll share one axis.
	var top:=Curve2D.new()
	top.add_point(Vector2(-250,0),Vector2.ZERO,Vector2(0,-h*.84))
	top.add_point(Vector2(-224,-h),Vector2(-26,0),Vector2(88,-3))
	top.add_point(Vector2(80,-h),Vector2(-87,0),Vector2(72,0))
	top.add_point(Vector2(176,-52),Vector2(-43,0))
	top.add_point(Vector2(256,-52))
	var line:=top.tessellate(5,3)
	var shape:=line.duplicate()
	for j in range(line.size()-1,0,-1):shape.append(line[j]*Vector2(1,-1))
	return shape

func writing(roll:float,slide:float)->void:
	# Keep a 400:562 sheet at constant scale, rolling from the foot up.
	var x:=lerpf(392,-225,slide)
	var page_h:=456.6
	var visible_h:=page_h*(1-roll)
	var start:=-visible_h*.5
	var radius:float=sqrt(roll)*(36+office.work().pages.size()*2.0)+smoothstep(.91,1.0,slide)*14
	var axis:=start+visible_h
	var face:=Rect2(x,start,325,visible_h)
	if visible_h>1:
		for sheet in range(office.work().pages.size()-1,0,-1):
			draw_rect(Rect2(face.position+Vector2(-5,-3)*sheet,face.size),Color("dac39d"))
		draw_rect(face,Color("faeacd"))
		if image:draw_texture_rect_region(image,face,Rect2(Vector2.ZERO,image.get_size()*Vector2(1,1-roll)))
	if radius<1:return
	# The curved edge occludes a decreasing amount of the ink side.
	var cap:=Vector2(x+325,axis)
	var rib:=radius*.31
	var body:=Rect2(x,axis-radius,325,2*radius)
	oval(Vector2(x,axis),Vector2(rib,radius),Color("e6c995"))
	draw_rect(body,Color("f4dbad"))
	draw_rect(Rect2(x,body.position.y+radius*.14,325,radius*.67),Color("faebcc"))
	draw_rect(Rect2(x,body.end.y-radius*.38,325,radius*.38),Color("d6ae78"))
	draw_line(Vector2(x,body.end.y-radius*.38),cap+Vector2(0,radius*.62),Color("aa7b51"),1.7)
	oval(cap,Vector2(rib,radius),Color("a87851"))
	oval(cap,Vector2(rib*.9,radius*.93),Color("f8e8be"))
	var winding:=PackedVector2Array()
	for j in 89:
		var t:=j/88.0
		winding.append(cap+Vector2.from_angle(.7+t*TAU*2.55)*Vector2(rib,radius)*lerpf(.83,.09,t))
	draw_polyline(winding,Color("ba8e5e"),2,true)

func _draw()->void:
	var glass:=Color(TINT[kind])
	var h:float=[78,86,73,69][kind]
	var slide:=clampf(progress-1,0,1)
	var cork:=clampf(progress-2,0,1)
	var center:=Vector2(478+215*smoothstep(.55,1.0,slide),338)
	var angle:=0.0
	var ratio:=1.0
	if at_sea:
		var travel:float=1-pow(1-distance,1.55)
		var drift:=sin(tide*2.2)
		center=Vector2(702+distance*237+16*sin(tide*1.4),534-209*travel+drift*7)
		ratio=.68-.576*travel
		angle=-.31+.13*travel+.037*drift
		var foot:=center+Vector2(-25,61)*ratio
		oval(foot,Vector2(253,23)*ratio,Color("17677666"))
		for i in 3:
			var ring:=fposmod(tide*.58+i*.33,1)
			var curve:=PackedVector2Array()
			for j in 31:
				var point:=Vector2.from_angle(PI*j/30.0)
				curve.append(foot+point*Vector2(235+ring*155,18+ring*36)*ratio)
			draw_polyline(curve,Color(1,.99,.89,(1-ring)*.87),maxf(1,ratio*6),true)
	draw_set_transform(center,angle,Vector2.ONE*ratio)
	if not at_sea:oval(Vector2(-50,h),Vector2(210,12),Color("45271855"))
	var shape:=silhouette(h)
	draw_colored_polygon(shape,Color(glass,.66))
	oval(Vector2(248,0),Vector2(14,52),Color("3f645b"))
	oval(Vector2(248,0),Vector2(11,46),Color("4f584c"))
	writing(minf(progress,1),slide)
	draw_colored_polygon(shape,Color(glass,.22))
	shape.append(shape[0])
	draw_polyline(shape,glass.darkened(.32),4,true)
	draw_line(Vector2(-207,-h+13),Vector2(88,-h+13),Color("fcfff2af"),6,true)
	draw_line(Vector2(-205,h-10),Vector2(77,h-10),Color(glass.darkened(.28),.66),7,true)
	draw_line(Vector2(-230,-h+28),Vector2(-230,h-28),Color("f8fff277"),5,true)
	draw_line(Vector2(174,-40),Vector2(237,-40),Color("f8fff286"),4,true)
	var plug:=Vector2(741+342*smoothstep(.2,.92,progress),522)-center
	plug=plug.lerp(Vector2(278,0),smoothstep(0,.68,cork)).lerp(Vector2(215,0),smoothstep(.68,1,cork))
	draw_rect(Rect2(plug-Vector2(0,43),Vector2(93,86)),Color("c5834e"))
	draw_rect(Rect2(plug+Vector2(0,18),Vector2(93,25)),Color("a56238"))
	draw_rect(Rect2(plug+Vector2(0,-35),Vector2(93,12)),Color("e0a568"))
	oval(plug+Vector2(93,0),Vector2(12,43),Color("855431"))
	oval(plug+Vector2(93,0),Vector2(10,40),Color("da965b"))
	for p in [Vector2(19,8),Vector2(54,-13),Vector2(76,17)]:draw_line(plug+p,plug+p+Vector2(6,-1),Color("96623f"),3)
	draw_rect(Rect2(219,-59,33,118),Color(glass,.61))
	draw_rect(Rect2(219,-59,33,118),glass.lightened(.26),false,4)
	draw_line(Vector2(221,-43),Vector2(251,-43),Color("ffffefcc"),4)
	if tag:
		draw_rect(Rect2(185,-51,9,103),Color("987149"))
		draw_line(Vector2(189,8),Vector2(160,91),Color("e7c18a"),4)
		draw_set_transform(center+Vector2(158,96).rotated(angle)*ratio,.19+angle,Vector2.ONE*ratio)
		draw_rect(Rect2(-42,-12,84,57),Color("fff0ce"))
		draw_circle(Vector2.ZERO,5,Color("976a45"))
		draw_line(Vector2(-24,22),Vector2(24,22),Color("c68e62"),2)
	draw_set_transform(Vector2.ZERO,0)
	if at_sea:
		var wave:=PackedVector2Array()
		for j in 31:
			var f:=j/30.0
			wave.append(center+Vector2(-234+f*360,67+sin(tide*2.4+f*10)*7)*ratio)
		draw_polyline(wave,Color("e7fff1dd"),maxf(1,ratio*8),true)

