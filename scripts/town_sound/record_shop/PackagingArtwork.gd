extends RefCounted
## Separate back/content/front passes, all in the same table coordinate system.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")
const PAPER=Color("eee8d8")
const INK=Color("343a39")
const SHELF_SPINE:=Rect2(446,380,14,121)

static func fitted(c: CanvasItem, text: String, point: int, width: float) -> String:
	var font: Font=c.get_theme_default_font()
	if font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x<=width: return text
	while not text.is_empty():
		text=text.left(text.length()-1)
		if font.get_string_size(text+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,point).x<=width: return text+"…"
	return ""

static func shelf_hit_rect() -> Rect2:
	return Rect2(SHELF_SPINE.position+Vector2(0,125),SHELF_SPINE.size).grow(12)

static func shelf_pose(progress: float, origin: Vector2) -> Dictionary:
	var t:=clampf(progress,0,1)
	var turn:=smoothstep(.08,.78,t)*PI*.5
	var height:=lerpf(282,121,smoothstep(0,.8,t))
	var center:=origin.lerp(SHELF_SPINE.get_center(),smoothstep(0,1,t))-Vector2(0,48*sin(t*PI))
	var face_width:=278*height/282*maxf(0,cos(turn))
	var spine_width:=14*sin(turn)*height/121
	var spine_rect:=Rect2(center-Vector2((face_width+spine_width)*.5,height*.5),Vector2(spine_width,height))
	return {"face_scale":Vector2(face_width/278,height/282),"face_center":center+Vector2(spine_width*.5,0),"spine":spine_rect}

static func spine(c: CanvasItem, rect: Rect2, title: String, number: int, tint: Color) -> void:
	c.draw_rect(rect,tint)
	c.draw_line(rect.position,Vector2(rect.position.x,rect.end.y),Color(0,0,0,.23),1)
	c.draw_line(Vector2(rect.end.x-1,rect.position.y),rect.end-Vector2(1,0),Color(1,1,1,.52),1)
	if rect.size.x<7: return
	var point:=mini(9,int(rect.size.x-5))
	c.draw_set_transform(rect.position+Vector2((rect.size.x-point)*.5,133),PI*.5)
	words(c,Vector2.ZERO,fitted(c,title,point,rect.size.y-33),point)
	c.draw_set_transform(Vector2(0,125))
	words(c,Vector2(rect.position.x+2,rect.end.y-6),"%02d"%number,7)

static func shelve(c: Control, progress: float, origin: Vector2) -> void:
	var pose:=shelf_pose(progress,origin)
	var face_scale: Vector2=pose.face_scale
	if face_scale.x>.001:
		c.draw_set_transform(pose.face_center+Vector2(0,125),0,face_scale)
		packed(c,Vector2.ZERO,c.texture,c.serial,true)
	c.draw_set_transform(Vector2(0,125))
	var record: Dictionary=c.get_meta("album_record",{})
	spine(c,pose.spine,str(record.get("title","今天听见的东西")),c.serial,Color("f6f0df"))

static func words(c: CanvasItem, at: Vector2, value: String, font_size:=16, color:=INK) -> void:
	c.draw_string(c.get_theme_default_font(),at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

static func shadow(c: CanvasItem, rect: Rect2, depth:=6.0) -> void:
	for i in range(5,0,-1):
		c.draw_rect(Rect2(rect.position+Vector2(depth*.6,depth)+Vector2(-i,-i),rect.size+Vector2(i*2,i*2)),Color(0.09,0.10,0.10,.016))

static func label(c: CanvasItem, center: Vector2, radius:=36.0) -> void:
	c.draw_circle(center,radius,Color("ba7356"))
	c.draw_arc(center,radius-3,0,TAU,96,Color("ebc7ac"),.8,true)
	var record: Dictionary=c.get_meta("album_record",{})
	var title:=fitted(c,str(record.get("title","SOLMERE")),9,58)
	var by:=fitted(c,str(record.get("artist","FIELD RECORDINGS")),7,52)
	var font: Font=c.get_theme_default_font()
	words(c,center+Vector2(-font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x*.5,-13),title,9,Color("fff3dd"))
	words(c,center+Vector2(-18,21),"SIDE A",9,Color("fff3dd"))
	words(c,center+Vector2(-font.get_string_size(by,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x*.5,10),by,7,Color("f1d8c3"))
	c.draw_circle(center,2.6,Color("c2ad91"))

static func disc(c: CanvasItem, center: Vector2, shade:=true) -> void:
	if shade:
		for i in 5: c.draw_circle(center+Vector2(2,5),114+i,Color(0,0,0,.018))
	c.draw_circle(center,113,Color("222a29"))
	c.draw_arc(center,111,0,TAU,96,Color("4d5851"),1.3,true)
	for radius in [48.0, 58.0, 70.0, 83.0, 97.0]:
		c.draw_arc(center,radius,0,TAU,80,Color("37413c"),.9,true)
		c.draw_arc(center,radius+.6,-1.25,-.75,18,Color("879381",.22),1.2,true)
	c.draw_arc(center,39,0,TAU,64,Color("525d55"),.9,true)
	label(c,center)

static func paper_back(c: CanvasItem, center: Vector2) -> void:
	var r:=Rect2(center-Vector2(123,125),Vector2(246,250))
	shadow(c,r)
	c.draw_rect(r,Color("c6c1b4"))
	c.draw_rect(Rect2(r.position+Vector2(4,0),Vector2(238,12)),Color("716c61"))

static func paper_front(c: CanvasItem, center: Vector2) -> void:
	# A real transparent die-cut hole: the record remains visible ONLY through it.
	# Each quad joins the circular hole to the rectangular paper boundary.
	for i in 128:
		var a:=TAU*float(i)/128
		var b:=TAU*float(i+1)/128
		var u:=Vector2(cos(a),sin(a)); var v:=Vector2(cos(b),sin(b))
		var ru:=minf(123/maxf(absf(u.x),.0001),121/maxf(absf(u.y),.0001))
		var rv:=minf(123/maxf(absf(v.x),.0001),121/maxf(absf(v.y),.0001))
		c.draw_colored_polygon(PackedVector2Array([center+u*43,center+u*ru,center+v*rv,center+v*43]),PAPER)
	c.draw_arc(center,43,0,TAU,96,Color("b6b0a1"),1,true)
	for side in [-1,1]:
		c.draw_line(center+Vector2(side*116,-111),center+Vector2(side*116,115),Color("d0c9b9"),1)
	c.draw_line(center+Vector2(-119,116),center+Vector2(119,116),Color("d0c9b9"),1)
	c.draw_line(center+Vector2(-123,-121),center+Vector2(123,-121),Color("faf5e9"),2)
	words(c,center+Vector2(-95,101),"PAPER · INNER SLEEVE",10,Color("8a887c"))

static func paper(c: CanvasItem, center: Vector2) -> void:
	paper_back(c,center); disc(c,center,false); paper_front(c,center)

static func jacket_back(c: CanvasItem, center: Vector2) -> void:
	var r:=Rect2(center-Vector2(131,131),Vector2(262,262))
	shadow(c,r)
	c.draw_rect(r,Color("9c927e"))
	c.draw_rect(Rect2(center+Vector2(123,-127),Vector2(9,254)),Color("4c4a40"))

static func jacket_front(c: CanvasItem, center: Vector2, texture: Texture2D) -> void:
	var r:=Rect2(center-Vector2(131,131),Vector2(256,262))
	c.draw_rect(r,Color("eee4d0"))
	if texture!=null: c.draw_texture_rect(texture,r.grow(-7),false)
	c.draw_line(r.position,r.position+Vector2(0,r.size.y),Color("a79a81"),3)
	c.draw_line(r.position+Vector2(3,0),r.position+Vector2(r.size.x,0),Color("fff2d6"),1)
	c.draw_line(center+Vector2(124,-126),center+Vector2(124,126),Color("f7efde"),1.5)
	# Small spine remains a separate, opaque board edge.
	c.draw_line(center+Vector2(-127,-126),center+Vector2(-127,126),Color(0,0,0,.14),1)

static func jacket(c: CanvasItem, center: Vector2, texture: Texture2D) -> void:
	jacket_back(c,center); jacket_front(c,center,texture)

static func plastic_back(c: CanvasItem, center: Vector2, folded:=0.0) -> void:
	var r:=Rect2(center-Vector2(139,141),Vector2(278,282))
	shadow(c,r,2)
	c.draw_rect(r,Color(.78,.88,.87,.06))
	var y:=center.y-141
	var flap_y:=lerpf(y-37,y+32,folded)
	c.draw_colored_polygon(PackedVector2Array([Vector2(center.x-137,y),Vector2(center.x-133,flap_y),Vector2(center.x+133,flap_y),Vector2(center.x+137,y)]),Color(.85,.93,.92,.14))
	c.draw_line(Vector2(center.x-130,flap_y+3),Vector2(center.x+130,flap_y+3),Color(.94,.97,.92,.64),3)

static func plastic_front(c: CanvasItem, center: Vector2, folded:=0.0) -> void:
	var r:=Rect2(center-Vector2(139,141),Vector2(278,282))
	# Transparent polypropylene: retain the cover underneath, with double seams,
	# broad low-opacity reflection, narrow highlights and corner tension wrinkles.
	c.draw_rect(r,Color(.80,.91,.94,.045))
	for inset in [0,3]:
		c.draw_line(r.position+Vector2(inset,0),r.position+Vector2(inset,r.size.y-inset),Color(.96,.99,1,.42),.8,true)
		c.draw_line(r.end-Vector2(inset,inset),Vector2(r.end.x-inset,r.position.y),Color(.98,.99,1,.5),.8,true)
		c.draw_line(r.position+Vector2(inset,r.size.y-inset),r.end-Vector2(inset,inset),Color(.93,.98,1,.55),1,true)
	c.draw_line(r.position,r.position+Vector2(r.size.x,0),Color(.94,.99,1,.65),1.2,true)
	c.draw_colored_polygon(PackedVector2Array([r.position+Vector2(9,14),r.position+Vector2(28,14),r.position+Vector2(136,268),r.position+Vector2(108,268)]),Color(1,1,1,.065))
	c.draw_line(r.position+Vector2(14,24),r.position+Vector2(17,190),Color(1,1,1,.38),1.3,true)
	c.draw_line(r.position+Vector2(254,32),r.position+Vector2(257,166),Color(1,1,1,.26),1.2,true)
	for corner in [r.position+Vector2(4,7),r.end-Vector2(4,7)]:
		var direction:=1 if corner.x<center.x else -1
		for i in 3:
			c.draw_line(corner,corner+Vector2(direction*(12+i*7),direction*(8+i*9)),Color(1,1,1,.19),.8,true)
	if folded>0:
		var y:=center.y-141
		var bottom:=y+32*folded
		c.draw_rect(Rect2(center.x-133,y,266,32*folded),Color(.9,.97,1,.09))
		c.draw_line(Vector2(center.x-130,bottom),Vector2(center.x+130,bottom),Color(1,1,1,.57),1,true)

static func packed(c: CanvasItem, center: Vector2, texture: Texture2D, serial: int, numbered:=false, folded:=1.0) -> void:
	plastic_back(c,center,folded); jacket(c,center,texture); plastic_front(c,center,folded)
	if numbered: serial_label(c,center+Vector2(60,107),serial)

static func serial_label(c: CanvasItem, center: Vector2, serial: int) -> void:
	var r:=Rect2(center-Vector2(59,15),Vector2(118,30))
	shadow(c,r,1); c.draw_rect(r,Color("f6efdb"))
	words(c,center+Vector2(-51,4),"LOCAL-%04d"%serial,13)

static func paint(c: Control) -> void:
	c.draw_texture_rect(Bitmap.texture("res://assets/record_craft_20261215/worktop.png"),Rect2(Vector2.ZERO,c.size),false)
	if c.step==0:
		var note:=Rect2(126,370,758,395)
		shadow(c,note)
		var grain := UI.NOTEBOOK_GRAIN
		grain.size.x = grain.size.y * note.size.aspect()
		grain.position.x = UI.NOTEBOOK_GRAIN.get_center().x - grain.size.x * .5
		c.draw_texture_rect_region(UI.NOTEBOOK_PAPER,note,grain,Color("fff6e5"))
		c.draw_texture_rect(preload("res://scripts/ui/paper_fibre.gd").MASK,note,false,Color(1,1,1,.10))
		c.draw_colored_polygon(PackedVector2Array([Vector2(390,358),Vector2(593,356),Vector2(596,384),Vector2(388,382)]),Color("c6b77f",.75))
		words(c,Vector2(170,420),c.room.studio.t("留给这段声音的话","A note for this recording"),26)
		return
	if c.step==1:
		return
	var left:=Vector2(320,505); var right:=Vector2(760,505)
	var moving: Vector2=(c.drag_position if c.dragging or c.returning else c.source_rect().get_center())-Vector2(0,125)
	var origin: Vector2=c.action_origin-Vector2(0,125)
	if c.locked:
		if c.step in [5,7]:
			var entry:=right-Vector2(0,170)
			moving=origin.lerp(entry,smoothstep(0,.4,c.progress)) if c.progress<.4 else entry.lerp(right,smoothstep(.4,1,c.progress))
		elif c.step==6: moving=origin.lerp(left,c.progress)
		else: moving=origin.lerp(c.target_rect().get_center()-Vector2(0,125),c.progress)
	c.draw_set_transform(Vector2(0,125))
	match c.step:
		2:
			printer(c)
			if c.locked:
				var h: float=228*c.progress
				c.draw_rect(Rect2(260,479,250,h),PAPER)
				if c.texture!=null and h>1:
					c.draw_texture_rect_region(c.texture,Rect2(263,479,244,h),Rect2(0,0,512,512*c.progress))
			jacket(c,Vector2(803,581),c.texture)
		3:
			c.draw_circle(left+Vector2(0,8),67,Color("332f29"))
			c.draw_circle(left,64,Color("161e1b"))
			c.draw_arc(left,64,0,TAU,90,Color("56625a"),2,true)
			c.draw_circle(left,4,Color("bfb8a5"))
			label(c,moving)
			words(c,Vector2(204,665),c.room.studio.t("B 面已经放好","Side B is in place"),16)
		4:
			press_body(c,Rect2(185,280,650,345))
			var center:=Vector2(510,522)
			c.draw_set_transform(center+Vector2(0,125),0,Vector2(1,.32))
			c.draw_circle(Vector2.ZERO,124,Color("939e95"))
			if c.progress>.70:disc(c,Vector2.ZERO,false)
			else:
				c.draw_circle(Vector2.ZERO,64,Color("151c19"))
				label(c,Vector2.ZERO)
			c.draw_set_transform(Vector2(0,125))
			var lid: float=384.0+sin(c.progress*PI)*118
			c.draw_rect(Rect2(370,lid,282,32),Color("adb9b3"))
			c.draw_line(Vector2(511,354),Vector2(511,lid),Color("d0d8d0"),20)
			var pivot:Vector2=c.LEVER_PIVOT-Vector2(0,125)
			var knob:Vector2=c.lever_knob()-Vector2(0,125)
			c.draw_line(pivot,knob,Color("34443b"),10,true)
			c.draw_circle(knob,22,Color("a4523b"))
			if not c.locked:
				c.draw_arc(pivot,166,-1.1,.18,32,Color("eadfc6",.65),1.5,true)
				words(c,Vector2(640,657),c.room.studio.t("拉住把手","Pull and hold"),16,Color("fff6dd"))
		5:
			paper_back(c,right); disc(c,moving); paper_front(c,right)
		6:
			jacket_back(c,left); paper(c,moving); jacket_front(c,left,c.texture)
		7:
			plastic_back(c,right); jacket(c,moving,c.texture); plastic_front(c,right)
		8:
			var fold: float=c.progress if c.locked else (clampf((moving.y-330)/58,0,1) if c.dragging else 0.0)
			packed(c,right,c.texture,c.serial,false,fold)
		9:
			packed(c,right,c.texture,c.serial,false)
			serial_label(c,moving,c.serial)
		10,11:
			c.draw_rect(Rect2(163,363,330,294),Color("695c4c"))
			c.draw_rect(Rect2(173,373,310,131),Color("443f35"))
			var titles: Array[String]=["海风经过","午后电台","小巷里的雨","旧车站","纸上的夏天","晚饭以前","灯还亮着","日落之后"]
			for i in 8:
				spine(c,Rect2(180+i*32,380,24,121),titles[i],i+1,Color("9c9e81") if i%2 else Color("b89a7e"))
			c.draw_rect(Rect2(171,540,314,109),Color("8f7a5e"))
			c.draw_line(Vector2(173,504),Vector2(483,504),Color("ae9778"),4)
			words(c,Vector2(191,528),c.room.studio.t("本店唱片","LOCAL RECORDINGS"),20,Color("f4ecda"))
			if c.step==11 or c.locked:
				var t: float=1 if c.step==11 else c.progress
				shelve(c,t,origin)
			else: packed(c,moving,c.texture,c.serial,true)
			if c.step==11:
				var payment: int = c.saved_record.get("payment",0)
				var balance: int = c.balance_after_shelving
				words(c,Vector2(190,582),c.room.studio.t("唱片已上架","Record shelved"),20,Color("fff4df"))
				var receipt: String = c.room.studio.t("收款 %d · 余额 %d","Paid %d · Balance %d") % [payment,balance]
				words(c,Vector2(190,615),fitted(c,receipt,16,270),16,Color("fff4df"))
				if c.inspecting_record:
					c.draw_set_transform(Vector2(790,633),0,Vector2.ONE*1.12)
					packed(c,Vector2.ZERO,c.texture,c.serial,true)
					c.draw_set_transform(Vector2(0,125))
	c.draw_set_transform(Vector2.ZERO)
	if c.step>=2 and c.step<=10:
		var action:String=c.room.studio.t(
			["","","印制封套","放好标签","压片","装入内袋","套上封套","装进保护袋","合上袋口","贴上编号","唱片入架"][c.step],
			["","","Print the jacket","Set the label","Press the record","Inner sleeve","Printed jacket","Protective sleeve","Fold the flap","Number the record","File the record"][c.step])
		c.draw_rect(Rect2(1093,365,420,168),Color(0.2,0.13,0.1,.15))
		c.draw_rect(Rect2(1090,360,420,168),Color("efe3c9"))
		c.draw_texture_rect(preload("res://scripts/ui/paper_fibre.gd").MASK,Rect2(1090,360,420,168),false,Color(1,1,1,.12))
		words(c,Vector2(1120,405),action,23,INK)
		words(c,Vector2(1120,445),fitted(c,c.title_input.text,21,350),21,INK)
		words(c,Vector2(1120,486),"33⅓ RPM   ·   %02d:%02d"%[int(c.audio.get_length())/60,int(c.audio.get_length())%60],17,Color("76614d"))

static func press_body(c:CanvasItem,rect:Rect2)->void:
	var art:=Bitmap.texture("res://assets/record_craft_20261215/press_body.png")
	# Render the actual frame parts, leaving its central opening fully clear.
	var full:=Vector2(1774,887)
	for region in [Rect2(182,31,1408,150),Rect2(120,181,290,375),Rect2(1378,181,276,375),Rect2(28,556,1718,315)]:
		var destination:=Rect2(rect.position+region.position/full*rect.size,region.size/full*rect.size)
		c.draw_texture_rect_region(art,destination,region)

static func printer(c:CanvasItem)->void:
	var art:=Bitmap.texture("res://assets/record_craft_20261215/jacket_printer.png")
	c.draw_texture_rect_region(art,Rect2(180,351,460,150),Rect2(30,92,2114,584))
