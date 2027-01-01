extends Control
## All movement is relative to the mouth, including the reverse reading sequence.
var office
var pages:=1
var incoming:=false
var floating:Coast.FloatGlass
var phase:=0
var kind:=0
var tag:=false
var opening:=false
var tween:Tween
var progress:=0.0
var image:Texture2D
var dragging:=false:
	set(held):
		dragging=held
		set_process_input(held)
var down:=Vector2.ZERO
# A pull that returns to its start is still a pull. Only a stationary tap assists.
const TAP_SLOP:=6.0
const CORK_TRAVEL:=108.0
const CORK_CLEAR:=54.0
const CORK_RELEASE:=3.0-.5*CORK_CLEAR/CORK_TRAVEL
const SCROLL_INSIDE:=693.0-225.0
const SCROLL_OUTSIDE:=478.0+392.0
var tap_candidate:=false
var tray:Control
var hint:Label
const Coast=preload("tide.gd")
var water:TextureRect
const StockUI=preload("res://scripts/ui/paper_ui.gd")
var at_sea:=false
var released:=false
var distance:=0.0
var tide:=0.0
var launch_distance:=0.0
var cork_seated:=false
const Art=preload("bottle_art.gd")
const LIMIT=[3,3,2,1]

func _ready()->void:
	size=Vector2(1440,810)
	phase=3 if opening else 0
	progress=phase
	cork_seated=opening
	set_process_input(false)
	set_process(false)
	office.audio.bank["cork_pop"]=Coast.cork("out")
	if not opening:office.audio.bank["cork_close"]=Coast.cork("in")
	update_tray()

func show_hint(caption:String,area:Rect2,point:int)->void:
	hint=office.label(tray,caption,area,point,Color("573b29"))
	hint.name="ShoreHint" if at_sea else "BottleHint"
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	hint.add_theme_stylebox_override("normal",StockUI.Fittings.stock("paper",StockUI.STOCK_TINT,Vector2(9,3)))

func roll_hint()->String:
	if pages>LIMIT[0]:return office.t("瓶里最多装三页，可以返回改信。","A bottle holds three pages at most. Go back to edit.")
	if pages>LIMIT[kind]:return office.t("纸卷太宽了，换个大些的瓶子吧。","The roll is too wide. Try a bigger bottle.")
	return office.t("从下往上卷起信纸","Roll up from the bottom edge")

func choose_glass(index:int)->void:
	kind=index
	hint.text=roll_hint()
	queue_redraw()

func update_tray()->void:
	mouse_default_cursor_shape=CURSOR_ARROW
	if is_instance_valid(tray):remove_child(tray);tray.queue_free()
	tray=Control.new();tray.mouse_filter=MOUSE_FILTER_IGNORE;tray.size=size;add_child(tray)
	if incoming:
		if phase==0:office.finish_reading()
		else:office.opening_controls(self,tray)
		return
	if at_sea:
		shore_tray()
		return
	if phase==0 and not opening:
		for i in 4:
			var b=office.button(tray,"",Rect2(276+i*105,541,98,99),choose_glass.bind(i),true)
			b.name="Glass"+str(i)
			b.accessibility_name=office.t("瓶型","Bottle")+" "+str(i+1)
			b.draw.connect(func():
				b.draw_set_transform(Vector2(49,49),-PI*.5,Vector2(.15,.21))
				var outline:=Art.silhouette(Art.HEIGHT[i])
				b.draw_colored_polygon(outline,Color(Art.TINT[i]))
				b.draw_rect(Rect2(225,-62,34,124),Color(Art.TINT[i]).lightened(.27))
				b.draw_line(Vector2(-184,-49),Vector2(72,-49),Color("fff9dcba"),12)
				b.draw_set_transform_matrix(Transform2D.IDENTITY)
				if kind==i:b.draw_line(Vector2(22,94),Vector2(76,94),Color("ffebb9"),3,true))
	if not opening and phase in [1,2,3]:
		office.button(tray,office.t("系上 / 取下纸签","Toggle tag"),Rect2(485,526,238,55),func():tag=not tag;queue_redraw())
	var hints:=[roll_hint(),office.t("向左把纸卷送进瓶口","Slide the roll left into the bottle"),office.t("将木塞向上推至瓶口","Lift the cork to the mouth"),office.t("瓶口封好了，去海边放流吧。","Corked and ready for the shore.")]
	if opening:hints=[office.t("展开的信","Your letter"),office.t("向下展开信纸","Unroll the paper downwards"),office.t("向右抽出纸卷","Pull the scroll to the right"),office.t("向右拔出木塞","Pull the cork to the right")]
	show_hint(hints[phase],Rect2(394,39,652,52),22)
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
	floating=Coast.afloat(self,water,kind,1.0,tag,pages)
	set_process(true)
	_process(0)
	queue_redraw()
	update_tray()
	office.audio.play("SEA_WAVE",.5)

func shore_tray()->void:
	if released and distance<1:return
	var msg:String=office.t("向上推瓶子，或点「放入海中」","Push the bottle up or tap Set adrift")
	if released:msg=office.t("已放流。私人信箱里留了一份副本。","Adrift. A copy remains in your mailbox.")
	show_hint(msg,Rect2(383,52,674,55),21)
	var n:=Coast.list_mail(Coast.arrived(office.day),false,office.day).size()
	var incoming_tab:Button=office.button(tray,office.t("海上来信  %d","Sea mail (%d)")%n,Rect2(49,47,264,66),office.open_coast)
	incoming_tab.name="ShoreLetters"
	incoming_tab.add_theme_font_size_override("font_size",24)
	Coast.paper(tray,office.t(Coast.OFFLINE,Coast.OFFLINE_EN),Rect2(510,124,420,44),17)
	if released:
		office.button(tray,office.t("回到工作台","Back to the desk"),Rect2(583,701,274,59),office.close_bottle).name="ShoreDone"
	else:
		office.button(tray,office.t("返回","Back"),Rect2(392,698,210,57),leave_shore).name="ShoreBack"
		office.button(tray,office.t("放入海中","Set adrift"),Rect2(819,698,223,57),release_bottle).name="ShorePush"

func leave_shore()->void:
	if released:return
	at_sea=false;dragging=false;distance=0
	set_process(false)
	remove_child(floating);floating.queue_free();floating=null
	if is_instance_valid(water):remove_child(water);water.queue_free();water=null
	update_tray();queue_redraw()

func release_bottle()->void:
	if not at_sea or released or dragging:return
	if not office.keep("bottle",{"kind":kind,"tag":tag,"adrift":true}):
		distance=0
		hint.text=office.t("没能保存。瓶子还在岸边，请再试一次。","Couldn’t save. The bottle is still here. Try again.")
		return
	launch_distance=distance
	released=true;dragging=false;update_tray()
	office.audio.play("SEA_WAVE",.86)
	tween=create_tween()
	tween.tween_property(self,"distance",1.0,4.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(update_tray)

func _process(delta:float)->void:
	if not at_sea or not visible:return
	tide+=delta
	# Share wave phase with the shader so the front wash follows the floating glass.
	var travel:=distance
	var scale_at_depth:=lerpf(.61,.105,travel)
	floating.pose(sea_center(travel),Vector2.ZERO,scale_at_depth,sea_angle(travel),wave_phase(travel))

func sea_hit(at:Vector2)->bool:
	var local:Vector2=(at-sea_center(0)).rotated(-sea_angle(0))
	return Rect2(-163,-57,369,108).has_point(local)

func sea_input(e:InputEvent)->void:
	if released:return
	if e is InputEventMouseButton and e.canceled:
		cancel_drag();return
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed:
			down=e.position
			dragging=sea_hit(down)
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
	if (tween and tween.is_running()) or dragging:return
	if not opening and pages>LIMIT[kind]:
		set_progress(float(phase))
		hint.text=roll_hint()
		return
	if opening and phase==0:office.close_bottle();return
	if not opening and phase==3:
		if office.keep("bottle",{"kind":kind,"tag":tag}):office.close_bottle()
		return
	animate(phase+(-1 if opening else 1))

func animate(to:int)->void:
	if incoming and to==0:office.audio.play("PAGE_TURN",.79)
	elif to!=phase and maxi(phase,to)<3:office.audio.play("PAPER_SLIDE")
	tween=create_tween()
	if incoming:tray.hide()
	var time:=.85 if mini(phase,to)==0 else .62
	if incoming:time=.76 if mini(phase,to)==0 else .43
	tween.tween_method(set_progress.bind(to!=phase),progress,float(to),maxf(.12,time*absf(to-progress))).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func():
		if incoming and phase==to:
			tray.show()
			tray.get_node("BottleNext").grab_focus()
			return
		phase=to
		update_tray())

func set_progress(value:float,committed:=false)->void:
	# A drag can be reversed. Only a change of step makes the cork pop or seat.
	if committed and value>=2.87 and not cork_seated:
		office.audio.play("CORK_CLOSE",1.0);cork_seated=true
	elif committed and cork_seated and value<=(CORK_RELEASE if incoming else 2.72):
		office.audio.play("CORK_OPEN",1.0);cork_seated=false
	progress=value
	if incoming and phase==1:
		office.reveal_paper(1-progress)
		self_modulate.a=smoothstep(.62,.98,progress)
		tray.modulate.a=smoothstep(.75,1.0,progress)
	queue_redraw()

func _gui_input(e:InputEvent)->void:
	if tween and tween.is_running():return
	# The window can miss the release. Hovering afterwards must not finish a push.
	if dragging and e is InputEventMouseMotion and not (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		cancel_drag()
		return
	if e is InputEventMouse:mouse_default_cursor_shape=cursor_for(e.position)
	if at_sea:sea_input(e);return
	if incoming and (phase==0 or not tray.visible):return
	if (opening and phase==0) or (not opening and phase==3):return
	var step:=phase-1 if opening else phase
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.canceled:
			cancel_drag()
			return
		if e.pressed:
			down=e.position
			dragging=grip(step).has_point(down)
			tap_candidate=incoming and dragging
			if incoming and dragging:mouse_default_cursor_shape=CURSOR_DRAG
		elif dragging:
			track(e.position,step)
			dragging=false
			var complete:=absf(progress-phase)>=.5
			if incoming and step==2:complete=progress<=CORK_RELEASE
			if complete or tap_candidate:
				if incoming:mouse_default_cursor_shape=CURSOR_ARROW
				advance()
			else:
				if incoming:mouse_default_cursor_shape=cursor_for(e.position)
				animate(phase)
	if e is InputEventMouseMotion and dragging:
		track(e.position,step)

func grip(step:int)->Rect2:
	if incoming:
		# A small margin around the visible roll or stopper accommodates small windows.
		if step==2:return Rect2(908,295,105,86).grow(18)
		if step==1:return Rect2(SCROLL_INSIDE,286,341,104).grow(20)
		return Rect2(SCROLL_OUTSIDE,300,341,76).grow(20)
	if opening:return [Rect2(822,242,434,198),Rect2(412,216,530,252),Rect2(902,245,194,170)][step]
	return [Rect2(852,96,391,509),Rect2(832,260,418,179),Rect2(990,456,205,129)][step]

func cursor_for(at:Vector2)->CursorShape:
	if dragging:return CURSOR_DRAG
	if tween and tween.is_running():return CURSOR_ARROW
	if at_sea:
		if not released and sea_hit(at):return CURSOR_DRAG
	elif (opening and phase>0) or (not opening and phase<3):
		if grip(phase-1 if opening else phase).has_point(at):return CURSOR_POINTING_HAND
	return CURSOR_ARROW

func track(at:Vector2,step:int)->void:
	var motion:Vector2=at-down
	var amt:float
	if incoming:
		if motion.length_squared()>=TAP_SLOP*TAP_SLOP:tap_candidate=false
		match step:
			# Reserve the second half of uncorking for the fall after release.
			2:amt=clampf(motion.x/CORK_TRAVEL,0.0,1.0)*.5
			1:amt=motion.x/(SCROLL_OUTSIDE-SCROLL_INSIDE)
			0:amt=motion.y/340.0
	else:
		amt=-motion.y/214 if step==0 else (-motion.x/430 if step==1 else -motion.y/163)
		if opening:amt=-amt if step!=2 else motion.x/107
	set_progress(phase+clampf(amt,0,1)*(-1 if opening else 1))

func cancel_drag()->void:
	if not dragging:return
	dragging=false
	tap_candidate=false
	mouse_default_cursor_shape=CURSOR_ARROW
	if at_sea:distance=0
	else:set_progress(phase)

func _input(event:InputEvent)->void:
	# While holding a part, cancel the grip before the desk handles Back.
	if not dragging or not is_visible_in_tree():return
	if event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT):
		cancel_drag()
		get_viewport().set_input_as_handled()

func _notification(what:int)->void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		cancel_drag()

func bottle_center(slide:float)->Vector2:
	return Vector2(478+215*smoothstep(.55,1.0,slide),338)

func scroll_left(slide:float)->float:
	# The glass moves aside. The roll must still advance one unit per hand unit.
	if incoming:return lerpf(SCROLL_OUTSIDE,SCROLL_INSIDE,slide)-bottle_center(slide).x
	return lerpf(392,-225,slide)

func stopper_at(cork:float,center:Vector2)->Vector2:
	var rest:=Vector2(741+342*smoothstep(.2,.92,progress),522)-center
	if incoming:
		var pull:=clampf((1.0-cork)*2.0,0.0,1.0)
		var fall:=clampf(1.0-2.0*cork,0.0,1.0)
		var free:=Vector2(215.0+CORK_TRAVEL*pull,0)
		return Vector2(lerpf(free.x,rest.x,fall),rest.y*fall*fall)
	return rest.lerp(Vector2(278,0),smoothstep(0,.68,cork)).lerp(Vector2(215,0),smoothstep(.68,1,cork))

func writing(roll:float,slide:float)->void:
	# Keep a 400:562 sheet at constant scale, rolling from the foot up.
	var x:=scroll_left(slide)
	var page_h:=456.6
	var visible_h:=page_h*(1-roll)
	var start:=-visible_h*.5
	var radius:float=sqrt(roll)*(36+pages*2.0)+smoothstep(.91,1.0,slide)*14
	var axis:=start+visible_h
	var face:=Rect2(x,start,325,visible_h)
	if visible_h>1:
		for sheet in range(pages-1,0,-1):
			draw_rect(Rect2(face.position+Vector2(-5,-3)*sheet,face.size),Color("dac39d"))
		draw_rect(face,Color("faeacd"))
		if image:draw_texture_rect_region(image,face,Rect2(Vector2.ZERO,image.get_size()*Vector2(1,1-roll)))
	if radius<1:return
	# The curved edge occludes a decreasing amount of the ink side.
	Art.scroll(self,x,axis,radius)

func wave_phase(travel:float)->float:
	# The player's upwards push must not fast-forward through a wave.
	var offshore:=maxf(0.0,travel-launch_distance) if released else 0.0
	return tide*2.45+offshore*9.0

func sea_center(travel:float)->Vector2:
	var phase:=wave_phase(travel)
	var near:=1.0-travel
	var current:=smoothstep(.04,1.0,travel)
	# A cross-current takes the bottle round a bend. Its bob and lateral
	# drift diminish with distance but continue at the horizon.
	var bend:=sin(TAU*travel)*sin(PI*travel)
	var x:=702.0+237.0*current+52.0*bend
	x+=(5.0+11.0*near)*sin(phase*.53)+(3.0+9.0*near)*sin(phase-.94)
	var y:=514.0-189.0*travel+(7.0+20.0*near)*sin(phase)
	y+=(1.0+3.0*near)*sin(phase*1.85+.12)
	return Vector2(x,y)

func sea_angle(travel:float)->float:
	var phase:=wave_phase(travel)
	return -.18+.065*travel+(.13-.084*travel)*sin(phase-.85)+.02*sin(.78*phase)

func _draw()->void:
	if at_sea:return
	var h:float=Art.HEIGHT[kind]
	var slide:=clampf(progress-1,0,1)
	var cork:=clampf(progress-2,0,1)
	var center:=bottle_center(slide)
	var pose:=Transform2D(0,center)
	draw_set_transform_matrix(pose)
	Art.oval(self,Vector2(-50,h),Vector2(210,12),Color("45271855"))
	Art.back(self,kind)
	if not incoming or progress>=1.0:writing(minf(progress,1),slide)
	var plug:=stopper_at(cork,center)
	if incoming and progress<2.32:
		Art.oval(self,plug+Vector2(47,48),Vector2(49,6),Color("1839444d"))
	Art.front(self,kind,plug,tag,false,pose)
	draw_set_transform_matrix(Transform2D.IDENTITY)
