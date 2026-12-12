extends Control
## September letter-office folding gesture and finishing controller in the town workshop.
signal finished(stamp:String)
signal checkpoint
const Finish=preload("res://modules/letter_office/finishing.gd")
const Paper=preload("res://extensions/collage_letter/scripts/letter_paper.gd")
const Text=preload("res://extensions/collage_letter/scripts/v3/chinese.gd")
const WAX=preload("res://modules/letter_office/wax_imprint.png")
const LETTER=Rect2(556,92,328,464)
const NAMES=["Lemon","Lighthouse","Train"]
var stage:="FOLDING"
var paper_style:=1
var custom_stock:=-1
var preview:Texture2D
var audio
var envelope_inserted:=false
var fold_visual:=0.0
var pressing_edge:=false
var grip:=0.5
var lifting:=false
var reverse_page:SubViewport
var start:=Vector2.ZERO
var working
var fold_tween:Tween
var stamp:="Lighthouse"
var envelope_stock:="cream"

func _ready()->void:
	size=Vector2(1440,810)
	mouse_filter=Control.MOUSE_FILTER_STOP
	focus_mode=Control.FOCUS_ALL
	accessibility_name="Letter, envelope and sealing tools" if Text.locale=="en" else "信纸、信封与封缄工具"
	working=Finish.new(self)
	reverse_page=SubViewport.new()
	reverse_page.size=Vector2i(LETTER.size)
	reverse_page.transparent_bg=true
	reverse_page.disable_3d=true
	reverse_page.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(reverse_page)
	var face:=Node2D.new()
	reverse_page.add_child(face)
	face.draw.connect(func():
		var r:=Rect2(Vector2.ZERO,LETTER.size)
		if custom_stock>=0:preload("res://modules/letter_office/studio/letter_paper.gd").paint(face,r,custom_stock,false)
		else:Paper.sheet(face,r,paper_style,false))
	grab_focus()
	say("")

func _exit_tree()->void:
	if fold_tween:fold_tween.kill()

func say(_hint:String)->void:
	if not working:return
	var english:=Text.locale=="en"
	var cues:Dictionary={
		"FOLDING":["从下沿向上对折信纸。","Lift the bottom edge to fold the sheet."],
		"ENVELOPE":["把折好的信送进信封。","Slide the folded letter into the envelope."],
		"FLAP":["捏住三角翻盖，往下合。","Pull the triangular flap down."],
		"POURING":["等蜡流到封口。","Let the wax settle."],
		"MATCH":["在火柴盒边划火柴，把火移到烛芯。","Strike a match and touch it to the wick."],
		"PELLETS":["把蜡粒放进勺里。","Place the wax beads in the spoon."],
		"MELT":["把勺底停在火尖上方。","Hold the bowl above the flame."],
		"POUR":["对准封口，倾勺倒蜡。","Pour at the flap seam."],
		"STAMP":["把印章压在蜡上，数一秒再松手。","Hold the stamp on the wax for one second."],
		"COOL":["等封蜡冷却。","Let the seal cool."]}
	var phase:String=working.phase if stage=="WAX_SEAL" else stage
	if phase=="ENVELOPE" and working.inserted:phase="FLAP"
	var row:Array=cues.get(phase,["",""])
	if working.retry_key==phase:
		row={
			"MELT":["把勺底移回火尖，等蜡化开。","Hold the bowl over the flame until the wax melts."],
			"POUR":["勺口对准翻盖尖端，再松手。","Line up the spout with the flap tip, then let go."],
			"STAMP":["章底贴住蜡面，停一秒再提起。","Hold the stamp in the wax for one second."]
		}.get(phase,row)
	accessibility_description=row[int(english)]
	var line:=get_node_or_null("FoldingCue") as Label
	if not line:
		var paper:=preload("res://scripts/ui/paper_ui.gd")
		line=paper.label(self,"",Rect2(386,21,668,52),25,Color("533c30"))
		line.name="FoldingCue"
		line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		line.mouse_filter=Control.MOUSE_FILTER_IGNORE
		line.add_theme_stylebox_override("normal",paper.label_stock(Color("f5e6c9"),Vector2(14,5)))
	line.text=accessibility_description
	line.visible=not line.text.is_empty()

func changed()->void:
	queue_redraw()
	if stage!="SEND":checkpoint.emit()

func build_ui()->void:
	if stage=="SEND":
		_file_when_ready.call_deferred()
	else:say("")

func _file_when_ready()->void:
	if is_inside_tree() and stage=="SEND":finished.emit(stamp)

func _process(delta:float)->void:
	if not working or stage=="SEND":return
	if stage in ["ENVELOPE","WAX_SEAL"]:
		working.tick(delta)
		if is_inside_tree():queue_redraw()

func snapshot()->Dictionary:
	return {"stage":stage,"postage":stamp,"fold":fold_visual,"finish":working.serialize()}

func restore(saved:Dictionary)->void:
	if saved.is_empty():return
	stage=str(saved.get("stage","FOLDING"))
	if stage not in ["FOLDING","ENVELOPE","WAX_SEAL"]:stage="FOLDING"
	stamp=str(saved.get("postage","Lighthouse"))
	working.restore(saved.get("finish",{}))
	fold_visual=1 if stage!="FOLDING" else 0
	say("");queue_redraw()

func _fold_to(target:float)->void:
	if fold_tween:fold_tween.kill()
	pressing_edge=false
	fold_tween=create_tween()
	fold_tween.tween_method(_fold_frame,fold_visual,target,lerpf(.12,.31,absf(target-fold_visual))).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if target>0:
		fold_tween.tween_callback(func():
			audio.play("PAPER_FOLD",0.66)
			stage="ENVELOPE"
			working.letter_pos=LETTER.position+Finish.HALF_PAPER
			say("");changed())

func _fold_frame(value:float)->void:
	fold_visual=value
	queue_redraw()

func postage_rect(i:int)->Rect2:
	return Rect2(1020+i*94,108,76,58)

func _notification(what:int)->void:
	if what!=NOTIFICATION_WM_WINDOW_FOCUS_OUT or not working or not is_inside_tree():return
	if pressing_edge:_fold_to(0.0)
	working.cancel_drag()

func _gui_input(e:InputEvent)->void:
	if not working:return
	if e is InputEventKey and not e.echo:
		if e.keycode in [KEY_ENTER,KEY_SPACE]:
			key_action(e.pressed);accept_event()
		elif e.pressed and stage in ["FOLDING","ENVELOPE"] and e.keycode in [KEY_1,KEY_2,KEY_3]:
			stamp=NAMES[e.keycode-KEY_1];changed();accept_event()
		return
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed:
			grab_focus();start=e.position
			if stage in ["FOLDING","ENVELOPE"]:
				for i in NAMES.size():
					if postage_rect(i).has_point(e.position):stamp=NAMES[i];audio.play("STAMP_RELEASE");changed();return
		if stage=="FOLDING":
			if e.pressed:
				if fold_tween and fold_tween.is_running():return
				pressing_edge=Rect2(LETTER.position+Vector2(0,LETTER.size.y*.65),LETTER.size*Vector2(1,.35)).has_point(e.position)
				grip=clampf((start.x-LETTER.position.x)/LETTER.size.x,0,1)
				lifting=false
			elif pressing_edge:_fold_to(1 if start.y-e.position.y>=65 else 0)
		elif stage!="SEND":
			if not e.pressed and working.drag!="":working.mouse_move(e.position)
			working.input(e.position,e.pressed)
		accept_event()
	elif e is InputEventMouseMotion:
		if not (e.button_mask & MOUSE_BUTTON_MASK_LEFT):return
		if pressing_edge:
			var travel:float=start.y-e.position.y
			if travel>5 and not lifting:
				lifting=true
				audio.play("FOLD_LIFT",0.42)
			_fold_frame(clampf(travel/(2.0*(start.y-LETTER.get_center().y)),0,1))
		elif stage!="FOLDING" and not working.drag.is_empty():working.mouse_move(e.position)

func key_action(down:bool)->void:
	if stage=="FOLDING":
		if down and not (fold_tween and fold_tween.is_running()):
			grip=0.5
			audio.play("FOLD_LIFT",0.42)
			_fold_to(1)
	elif stage=="ENVELOPE" and down:
		if not working.inserted:
			working.input(working.letter_pos,true)
			working.mouse_move(Vector2(720,292));working.mouse_move(Vector2(720,535))
			working.input(Vector2(720,535),false)
		else:
			working.input(working.flap_tip(),true);working.mouse_move(Finish.SEAM);working.input(Finish.SEAM,false)
	elif stage=="WAX_SEAL":
		match working.phase:
			"MATCH":
				if down:
					working.input(working.match_pos,true)
					working.mouse_move(Finish.BOX.position+Vector2(3,4));working.mouse_move(Vector2(Finish.BOX.end.x-3,Finish.BOX.position.y+4))
					working.mouse_move(Finish.WICK);working.input(Finish.WICK,false)
			"PELLETS":
				if down:working.input(Finish.BEAD_PILE,true);working.input(working.spoon,false)
			"MELT":
				if down:working.input(working.spoon,true);working.mouse_move(Finish.WICK-Vector2(0,40));working.input(working.spoon,false)
			"POUR":
				if down:
					working.input(working.spoon,true)
					working.mouse_move(Finish.SEAM-Finish.pour_offset());working.input(working.spoon,false)
			"STAMP":
				if down:working.input(working.stamp,true);working.mouse_move(working.pool)
				else:working.input(working.pool,false)

func paper(rect:Rect2,color:Color)->void:
	draw_rect(rect,color)

func draw_ellipse_custom(center:Vector2,radius:Vector2,color:Color)->void:
	var pts:=PackedVector2Array()
	for i in 48:pts.append(center+Vector2.from_angle(i*TAU/48)*radius)
	draw_colored_polygon(pts,color)

func painted_polygon(points:PackedVector2Array,color:Color,_grain:float)->void:
	draw_colored_polygon(points,color)

func imprint_at(contact:Vector2,wax:PackedVector2Array,depth:float)->void:
	var die:=Rect2(contact-Finish.DIE_HALF,Finish.DIE_HALF*2)
	var bounds:=PackedVector2Array([die.position,Vector2(die.end.x,die.position.y),die.end,Vector2(die.position.x,die.end.y)])
	var pigment:=Color(1,1,1,lerpf(.32,1.0,smoothstep(0,1,depth)))
	for mark:PackedVector2Array in Geometry2D.intersect_polygons(wax,bounds):
		if mark.size()<3:continue
		var uv:=PackedVector2Array()
		for point in mark:uv.append((point-die.position)/die.size)
		draw_polygon(mark,PackedColorArray([pigment]),uv,WAX)

func folded_sheet(at:Vector2,half:Vector2,inside:=false)->void:
	var r:=Rect2(at-half,half*2)
	if inside:r.size.y=minf(r.size.y,675-r.position.y)
	if r.size.y<=0:return
	draw_stock(r)
	draw_line(Vector2(r.position.x,r.end.y-2),r.end-Vector2(0,2),Color("c7b69b"),1.5,true)

func leaf_edge(u:float)->Vector2:
	var distance:=absf(u-grip)/.56
	var lag:=.12*sin(PI*fold_visual)*(1.0-exp(-distance*distance))
	return Vector2(LETTER.position.x+u*LETTER.size.x,LETTER.get_center().y+LETTER.size.y*(0.5-fold_visual+lag))

func draw_turning_page()->void:
	var reverse:=reverse_page.get_texture()
	var front:=preview if preview else reverse
	if fold_visual<=0.0001:
		draw_stock(LETTER)
		if preview:draw_texture_rect(preview,LETTER,false)
		return
	var hinge:=LETTER.get_center().y
	var top:=Rect2(LETTER.position,LETTER.size*Vector2(1,0.5))
	draw_stock(top)
	draw_texture_rect_region(front,top,Rect2(Vector2.ZERO,front.get_size()*Vector2(1,.5)))
	var shade:=sin(PI*fold_visual)
	var tip_a:=leaf_edge(0)
	var tip_b:=leaf_edge(1)
	tip_a.y=maxf(tip_a.y,hinge)
	tip_b.y=maxf(tip_b.y,hinge)
	if shade>.002:
		draw_colored_polygon(PackedVector2Array([Vector2(top.position.x,hinge),Vector2(top.end.x,hinge),tip_b+Vector2(5,13)*shade,tip_a+Vector2(5,13)*shade]),Color(.27,.21,.16,.13*shade))
	# A small lag across the sheet lets its free corner trail the finger.
	for i in 22:
		var a:=float(i)/22.0
		var b:=float(i+1)/22.0
		var left:=leaf_edge(a)
		var right:=leaf_edge(b)
		var pieces:Array[float]=[0.0,1.0]
		if (left.y-hinge)*(right.y-hinge)<0:
			pieces.insert(1,(hinge-left.y)/(right.y-left.y))
		for j in range(1,pieces.size()):
			var t0:=pieces[j-1]
			var t1:=pieces[j]
			# Interpolate the straight mesh edge itself so the split lies exactly on the hinge.
			var p:=left.lerp(right,t0)
			var q:=left.lerp(right,t1)
			var face_up:=(p.y+q.y)*.5>=hinge
			var warm:=Color("947c62")
			var crease_tone:=Color.WHITE.lerp(warm,shade*(.19 if face_up else .37))
			var edge_tone:=Color.WHITE.lerp(warm,shade*(.025 if face_up else .12))
			var edge_v:=1.0 if face_up else 0.0
			var tex:=front if face_up else reverse
			var u:=lerpf(a,b,t0)
			var v:=lerpf(a,b,t1)
			var fixed_left:=Vector2(p.x,hinge)
			var fixed_right:=Vector2(q.x,hinge)
			if absf(q.y-hinge)*(q.x-p.x)>.2:
				draw_polygon(PackedVector2Array([fixed_left,fixed_right,q]),PackedColorArray([crease_tone,crease_tone,edge_tone]),PackedVector2Array([Vector2(u,.5),Vector2(v,.5),Vector2(v,edge_v)]),tex)
			if absf(p.y-hinge)*(q.x-p.x)>.2:
				draw_polygon(PackedVector2Array([fixed_left,q,p]),PackedColorArray([crease_tone,edge_tone,edge_tone]),PackedVector2Array([Vector2(u,.5),Vector2(v,edge_v),Vector2(u,edge_v)]),tex)
	var reach:=smoothstep(0,.82,fold_visual)
	var contact:=Vector2(lerpf(top.position.x,top.end.x,grip),hinge)
	draw_line(contact.lerp(Vector2(top.position.x,hinge),reach),contact.lerp(top.end,reach),Color("a89479"),1.7,true)

func _draw()->void:
	if not working:return
	working.draw()
	if stage=="FOLDING":draw_turning_page()
	if stage in ["FOLDING","ENVELOPE"]:
		for i in NAMES.size():
			var r:=postage_rect(i)
			if stamp==NAMES[i]:r.position.y-=7
			Paper.paint(self,r,i,false)
			draw_stamp(r.get_center(),i,.62)

func draw_stamp(at:Vector2,kind:int,factor:float) -> void:
	draw_set_transform(at,0,Vector2.ONE*factor)
	match kind:
		0:
			draw_colored_polygon(PackedVector2Array([Vector2(-25,0),Vector2(-12,-14),Vector2(8,-14),Vector2(26,0),Vector2(14,17),Vector2(-9,17)]),Color("d8b65a"))
			draw_line(Vector2(0,-14),Vector2(11,-25),Color("72865e"),3,true);draw_circle(Vector2(14,-24),6,Color("85936d"))
		1:
			draw_colored_polygon(PackedVector2Array([Vector2(-13,18),Vector2(-7,-18),Vector2(6,-18),Vector2(13,18)]),Color("f6edcd"))
			draw_rect(Rect2(-8,-19,17,8),Color("b67854"));draw_line(Vector2(-16,19),Vector2(18,19),Color("729395"),3,true);draw_line(Vector2(-23,25),Vector2(25,25),Color("729395"),2,true)
			draw_colored_polygon(PackedVector2Array([Vector2(-12,-19),Vector2(0,-29),Vector2(13,-19)]),Color("82775c"))
		_:
			draw_rect(Rect2(-24,-8,34,23),Color("9c7056"));draw_rect(Rect2(8,-22,18,37),Color("8a9a8b"));draw_rect(Rect2(12,-17,9,12),Color("f4dfb6"))
			draw_rect(Rect2(-18,-19,7,13),Color("746b55"));draw_circle(Vector2(-13,17),6,Color("56685c"));draw_circle(Vector2(17,17),6,Color("56685c"))
	draw_set_transform(Vector2.ZERO)

func draw_stock(rect:Rect2)->void:
	if custom_stock>=0:
		preload("res://modules/letter_office/studio/letter_paper.gd").paint(self,rect,custom_stock,false)
	else:
		Paper.sheet(self,rect,paper_style,false)
