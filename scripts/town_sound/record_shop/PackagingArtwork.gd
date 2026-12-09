extends RefCounted
## Separate back/content/front passes, all in the same table coordinate system.
const UI = preload("res://scripts/ui/paper_ui.gd")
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
	c.draw_rect(Rect2(Vector2.ZERO,c.size),Color(.21,.14,.17,.35))
	var edge:=PackedVector2Array([Vector2(67,322),Vector2(1008,324),Vector2(1126,878),Vector2(-30,877)])
	c.draw_colored_polygon(edge,Color("bf9479"))
	c.draw_colored_polygon(PackedVector2Array([edge[3],edge[2],Vector2(1126,901),Vector2(-30,901)]),Color("956c56"))
	for y in [345.0, 479.0, 664.0, 839.0]:
		var inset:=lerpf(67,-30,(y-322.0)/556.0)+20.0
		var end:=lerpf(1008,1126,(y-322.0)/556.0)-25.0
		c.draw_polyline(PackedVector2Array([Vector2(inset,y+3),Vector2((inset+end)*.48,y),Vector2(end,y+2)]),Color(.43,.23,.16,.13),1.7,true)
	if c.step==0:
		var note:=Rect2(126,370,758,395)
		shadow(c,note)
		var grain := UI.NOTEBOOK_GRAIN
		grain.size.x = grain.size.y * note.size.aspect()
		grain.position.x = UI.NOTEBOOK_GRAIN.get_center().x - grain.size.x * .5
		c.draw_texture_rect_region(UI.NOTEBOOK_PAPER,note,grain,Color("fff6e5"))
		preload("res://scripts/ui/paper_fibre.gd").rect(c,note)
		c.draw_colored_polygon(PackedVector2Array([Vector2(390,358),Vector2(593,356),Vector2(596,384),Vector2(388,382)]),Color("c6b77f",.75))
		words(c,Vector2(170,420),c.room.studio.t("留给这段声音的话","A note for this recording"),26)
		return
	if c.step==1:
		return
	var left:=Vector2(320,505); var right:=Vector2(760,505)
	var moving: Vector2=(c.drag_position if c.dragging else c.source_rect().get_center())-Vector2(0,125)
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
			c.draw_rect(Rect2(180,366,460,120),Color("53645d"))
			c.draw_rect(Rect2(206,465,405,14),Color("202e29"))
			c.draw_circle(Vector2(576,416),23,Color("b4ca8d"))
			words(c,Vector2(220,414),c.room.studio.t("印制封套","Jacket press"),23,Color("f5ecdb"))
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
			c.draw_rect(Rect2(225,354,645,322),Color("65746d"))
			c.draw_rect(Rect2(269,583,470,54),Color("3a4b45"))
			var center:=Vector2(510,522)
			c.draw_circle(center,124,Color("939e95"))
			if c.progress>.38: disc(c,center,false)
			else: c.draw_circle(center,64,Color("151c19")); label(c,center)
			var lid: float=384.0+sin(c.progress*PI)*118
			c.draw_rect(Rect2(370,lid,282,32),Color("adb9b3"))
			c.draw_line(Vector2(511,354),Vector2(511,lid),Color("d0d8d0"),20)
			var pull: float=c.lever_pull if not c.locked else 120.0
			c.draw_line(Vector2(744,450),Vector2(813,388+pull),Color("34443b"),10)
			c.draw_circle(Vector2(813,388+pull),22,Color("a4523b"))
			if not c.locked:
				c.draw_line(Vector2(858,400),Vector2(858,535),Color("eadfc6"),2)
				c.draw_line(Vector2(850,526),Vector2(858,535),Color("eadfc6"),2)
				c.draw_line(Vector2(866,526),Vector2(858,535),Color("eadfc6"),2)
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
	# The sidebar explains construction while keeping the work surface unobstructed.
	var notes: Array = ["","","先制作印刷封套。\n唱片与包装分别加工。","标签不是贴纸。\n纸标签随 PVC 一起压制。","母版刻录、电铸制成的\n压模已经装入机器。\n冷却后修边，检查唱片。","只握边缘与标签区。\n唱片音槽面不接触手指。","纸内袋保护音槽；\n硬纸封套保护整体。","外袋有独立的透明前片、\n背片、焊缝与翻盖。\n封面在塑料膜下面。","本店使用可重复封口外袋。\n收好翻盖，轻轻抹平。","作品编号与封面分离，\n贴在透明保护袋上。","音频、封面和包装信息\n一起保存在本地唱片架。","唱片已入库。"]
	if c.assisted and c.room.studio.locale=="zh":
		var note:=Rect2(1110,367,409,222)
		shadow(c,note)
		c.draw_rect(note,Color("f4e6ca"))
		words(c,Vector2(1140,409),"12-inch / 33⅓ RPM",25)
		words(c,Vector2(1140,441),"180 g · 黑胶 · 单张封套",18)
		var y:=487
		for line in str(notes[c.step]).split("\n"):
			words(c,Vector2(1140,y),line,18); y+=28
