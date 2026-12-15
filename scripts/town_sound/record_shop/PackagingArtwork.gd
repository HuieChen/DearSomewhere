extends RefCounted
## Separate back/content/front passes, all in the same table coordinate system.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")
const PAPER=Color("eee8d8")
const INK=Color("343a39")
const FINISHED:=Rect2(804,265,500,500)
const COUNTER:="res://assets/record_craft_20261215/counter.png"
const SHOP:="res://assets/authoring/coastal_shop_interiors_20261206/record_store.webp"
const MACHINES:="res://assets/record_craft_20261215/machines.png"
const RACK:=Rect2(112,293,585,264)
const SHELF_TAG:=Rect2(623,323,39,204)

static func fitted(c: CanvasItem, text: String, point: int, width: float) -> String:
	var font: Font=c.get_theme_default_font()
	if font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x<=width: return text
	while not text.is_empty():
		text=text.left(text.length()-1)
		if font.get_string_size(text+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,point).x<=width: return text+"…"
	return ""

static func shelf_hit_rect() -> Rect2:
	return SHELF_TAG.grow(9)

static func _rack(c:Control)->void:
	shadow(c,RACK,9)
	c.draw_rect(RACK.grow(13),Color("b87870"))
	c.draw_texture_rect_region(Bitmap.texture(SHOP),RACK,Rect2(335,219,910,417))
	c.draw_rect(SHELF_TAG.grow(5),Color("402e44",.82))

static func _file(c:Control)->void:
	_rack(c)
	var progress:float=c.progress if c.locked else 0.0
	var at:Vector2=c.action_origin if c.locked else (c.drag_position if c.dragging or c.returning else FINISHED.get_center())
	var t:=smoothstep(0,1,progress)
	var height:=lerpf(500,SHELF_TAG.size.y,t)
	var turn:=smoothstep(.08,.84,progress)*PI*.5
	var width:=height*cos(turn)
	var depth:=SHELF_TAG.size.x*sin(turn)
	var centre:=at.lerp(SHELF_TAG.get_center(),t)-Vector2(0,38*sin(t*PI))
	if width>1:
		c.draw_set_transform(centre+Vector2(depth*.5,0),0,Vector2(width/278,height/282))
		packed(c,Vector2.ZERO,c.texture,c.serial,true)
		c.draw_set_transform(Vector2.ZERO)
	if depth>1:
		var spine:=Rect2(centre-Vector2((width+depth)*.5,height*.5),Vector2(depth,height))
		c.draw_rect(spine,Color("fff1d7"))
		if depth>28:_spine_title(c,spine)
	var slip:=Rect2(112,588,585,155)
	shadow(c,slip,5)
	c.draw_rect(slip,PAPER)
	c.draw_texture_rect(preload("res://scripts/ui/paper_fibre.gd").MASK,slip,false,Color(1,1,1,.15))
	words(c,Vector2(144,642),c.room.studio.t("唱片入架","File the record"),29,Color("513f53"))
	words(c,Vector2(144,701),fitted(c,c.title_input.text,24,475),24)

static func _spine_title(c:Control,tag:Rect2)->void:
	c.draw_rect(Rect2(tag.position+Vector2(0,12),Vector2(tag.size.x,5)),Color("c56865"))
	c.draw_set_transform(tag.position+Vector2(13,27),PI/2)
	words(c,Vector2.ZERO,fitted(c,c.title_input.text,18,156),18,Color("533e55"))
	c.draw_set_transform(Vector2.ZERO)

static func words(c: CanvasItem, at: Vector2, value: String, font_size:=16, color:=INK) -> void:
	c.draw_string(c.get_theme_default_font(),at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

static func shadow(c: CanvasItem, rect: Rect2, depth:=6.0) -> void:
	for i in range(5,0,-1):
		c.draw_rect(Rect2(rect.position+Vector2(depth*.6,depth)+Vector2(-i,-i),rect.size+Vector2(i*2,i*2)),Color(0.09,0.10,0.10,.016))

static func label(c: CanvasItem, center: Vector2, radius:=36.0) -> void:
	c.draw_circle(center,radius,Color("bc6e70"))
	c.draw_arc(center,radius-3,0,TAU,96,Color("ebc7ac"),.8,true)
	var record: Dictionary=c.get_meta("album_record",{})
	var title:=fitted(c,str(record.get("title","")),9,58)
	var by:=fitted(c,str(record.get("artist","FIELD RECORDINGS")),7,52)
	var font: Font=c.get_theme_default_font()
	words(c,center+Vector2(-font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x*.5,-13),title,9,Color("fff3dd"))
	words(c,center+Vector2(-18,21),"SIDE A",9,Color("fff3dd"))
	words(c,center+Vector2(-font.get_string_size(by,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x*.5,10),by,7,Color("f1d8c3"))
	c.draw_circle(center,2.6,Color("c2ad91"))

# Draw the preview lettering at its final size. Scaling the tiny type on the
# physical label made longer names illegible while they were being entered.
static func _name_preview(c:Control)->void:
	var center:=Vector2(1192,554)
	const SCALE:=2.17
	c.draw_set_transform(center,0,Vector2(SCALE,SCALE))
	disc(c,Vector2.ZERO,true,false)
	c.draw_set_transform(Vector2.ZERO)
	c.draw_circle(center,78,Color("bc6e70"),true,-1,true)
	c.draw_arc(center,72,0,TAU,128,Color("ebc7ac"),1.6,true)
	var record:Dictionary=c.get_meta("album_record")
	var font:Font=c.get_theme_default_font()
	var title:String=record.title
	var point:=21
	while point>16 and font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x>116:point-=1
	var ink:=Color("fff3dd")
	if font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x<=116:
		c.draw_string(font,center+Vector2(-58,-18),title,HORIZONTAL_ALIGNMENT_CENTER,116,point,ink)
	else:
		var cut:=title.length()/2
		while cut>1 and font.get_string_size(title.left(cut),HORIZONTAL_ALIGNMENT_LEFT,-1,point).x>104:cut-=1
		var split:=title.rfind(" ",cut)
		if split>=cut-3 and split>0:cut=split
		var top:=title.left(cut).strip_edges()
		var bottom:=fitted(c,title.substr(cut).strip_edges(),point,124)
		c.draw_string(font,center+Vector2(-52,-36),top,HORIZONTAL_ALIGNMENT_CENTER,104,point,ink)
		c.draw_string(font,center+Vector2(-62,-14),bottom,HORIZONTAL_ALIGNMENT_CENTER,124,point,ink)
	c.draw_circle(center,5.6,Color("c2ad91"),true,-1,true)
	c.draw_string(font,center+Vector2(-60,28),fitted(c,record.artist,16,120),HORIZONTAL_ALIGNMENT_CENTER,120,16,ink)
	c.draw_string(font,center+Vector2(-42,50),"SIDE A",HORIZONTAL_ALIGNMENT_CENTER,84,14,ink)

static func disc(c: CanvasItem, center: Vector2, shade:=true, with_label:=true) -> void:
	if shade:
		for i in 5: c.draw_circle(center+Vector2(2,5),114+i,Color(0,0,0,.018))
	c.draw_circle(center,113,Color("3e3348"))
	c.draw_arc(center,111,0,TAU,96,Color("4d5851"),1.3,true)
	for radius in [48.0, 58.0, 70.0, 83.0, 97.0]:
		c.draw_arc(center,radius,0,TAU,80,Color("56495f"),.9,true)
		c.draw_arc(center,radius+.6,-1.25,-.75,18,Color("879381",.22),1.2,true)
	c.draw_arc(center,39,0,TAU,64,Color("525d55"),.9,true)
	if with_label:label(c,center)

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
	if numbered: serial_label(c,center+Vector2(72,115),serial)

static func serial_label(c: CanvasItem, center: Vector2, serial: int) -> void:
	var r:=Rect2(center-Vector2(52,10),Vector2(104,20))
	shadow(c,r,1); c.draw_rect(r,Color("f6efdb"))
	words(c,center+Vector2(-42,4),"LOCAL-%04d"%serial,12)

static func paint(c: Control) -> void:
	c.draw_texture_rect(Bitmap.texture(COUNTER),Rect2(Vector2.ZERO,c.size),false)
	if c.step==0:
		var note:=Rect2(126,370,758,395)
		shadow(c,note)
		var grain := UI.NOTEBOOK_GRAIN
		grain.size.x = grain.size.y * note.size.aspect()
		grain.position.x = UI.NOTEBOOK_GRAIN.get_center().x - grain.size.x * .5
		c.draw_texture_rect_region(UI.NOTEBOOK_PAPER,note,grain,Color("fff6e5"))
		c.draw_texture_rect(preload("res://scripts/ui/paper_fibre.gd").MASK,note,false,Color(1,1,1,.10))
		c.draw_colored_polygon(PackedVector2Array([Vector2(390,358),Vector2(593,356),Vector2(596,384),Vector2(388,382)]),Color("c6b77f",.75))
		words(c,Vector2(170,420),c.room.studio.t("给唱片起个名字","Name your record"),29)
		if c.missing_title:
			words(c,Vector2(546,706),c.room.studio.t("先写下唱片名","Enter a title first"),21,Color("8b4136"))
		_name_preview(c)
		return
	if c.step==1:
		if c.missing_title:
			words(c,Vector2(174,856),c.room.studio.t("先写下唱片名","Enter a title first"),21,Color("8b4136"))
		return
	if c.step==10:
		_file(c)
		return
	if c.step==11:
		finish(c)
		return
	var left:=Vector2(320,505); var right:=Vector2(760,505)
	var moving:Vector2=c.local_object(c.drag_position if c.dragging or c.returning else c.source_rect().get_center())
	var origin:Vector2=c.local_object(c.action_origin)
	if c.locked:
		if c.step in [5,7]:
			var entry:=right-Vector2(0,clampf(right.y-origin.y,0,154))
			moving=origin.lerp(entry,smoothstep(0,.4,c.progress)) if c.progress<.4 else entry.lerp(right,smoothstep(.4,1,c.progress))
		elif c.step==6: moving=origin.lerp(left,c.progress)
		else: moving=origin.lerp(c._target_rect().get_center(),c.progress)
	c.draw_set_transform(c.object_offset(),0,Vector2.ONE*c.object_scale())
	match c.step:
		2:
			printer(c)
			if c.locked:
				var h: float=228*c.progress
				c.draw_rect(Rect2(260,432,250,h),PAPER)
				if c.texture!=null and h>1:
					c.draw_texture_rect_region(c.texture,Rect2(263,432,244,h),Rect2(0,0,512,512*c.progress))
			jacket(c,Vector2(803,498),c.texture)
		3:
			c.draw_circle(left+Vector2(0,8),67,Color("74576a"))
			c.draw_circle(left,64,Color("42344b"))
			c.draw_arc(left,64,0,TAU,90,Color("56625a"),2,true)
			c.draw_circle(left,4,Color("bfb8a5"))
			label(c,moving)
			words(c,Vector2(204,648),c.room.studio.t("B 面已经放好","Side B is in place"),16)
		4:
			press_body(c,Rect2(112,180,735,441))
			var center:=Vector2(478,514)
			c.draw_set_transform(center+Vector2(0,125),0,Vector2(1,.32))
			c.draw_circle(Vector2.ZERO,124,Color("83768a"))
			if c.progress>.70:disc(c,Vector2.ZERO,false)
			else:
				c.draw_circle(Vector2.ZERO,64,Color("42344b"))
				label(c,Vector2.ZERO)
			c.draw_set_transform(Vector2(0,125))
			var pressure:float=c.lever_pull/150.0*.19
			if c.locked:pressure=lerpf(pressure,1.0,smoothstep(0,.43,c.progress))*(1.0-smoothstep(.58,1.0,c.progress))
			var lid:=320.0+pressure*164.0
			c.draw_line(Vector2(478,265),Vector2(478,lid+2),Color("80728b"),38)
			c.draw_line(Vector2(468,265),Vector2(468,lid+2),Color("e0d6da"),9)
			c.draw_rect(Rect2(330,lid,296,34),Color("766782"))
			c.draw_rect(Rect2(330,lid,296,10),Color("e5ced3"))
			var pivot:Vector2=c.LEVER_PIVOT-Vector2(0,125)
			var knob:Vector2=c.lever_knob()-Vector2(0,125)
			c.draw_line(pivot,knob,Color("594762"),10,true)
			c.draw_circle(knob+Vector2(2,5),25,Color("844053"))
			c.draw_circle(knob,24,Color("d66766"))
			c.draw_arc(knob,18,-2.8,-1.2,18,Color("ffc2b0"),3,true)
			if c.holding:c.draw_arc(knob,31,-PI/2,-PI/2+TAU*clampf(c.hold_seconds/.36,0,1),30,Color("fffae5"),4,true)
			if not c.locked:
				c.draw_arc(pivot,166,-1.1,.18,32,Color("795265",.49),1.5,true)
				words(c,Vector2(640,657),c.room.studio.t("拉住把手","Pull and hold"),19,Color("66485c"))
		5:
			paper_back(c,right); disc(c,moving); paper_front(c,right)
		6:
			jacket_back(c,left); paper(c,moving); jacket_front(c,left,c.texture)
		7:
			plastic_back(c,right); jacket(c,moving,c.texture); plastic_front(c,right)
		8:
			var fold: float=c.progress if c.locked else (clampf((moving.y-330)/58,0,1) if c.dragging or c.returning else 0.0)
			packed(c,right,c.texture,c.serial,false,fold)
		9:
			packed(c,right,c.texture,c.serial,false)
			serial_label(c,moving,c.serial)
	c.draw_set_transform(Vector2.ZERO)
	if c.step>=2 and c.step<=9:
		var action:String=c.room.studio.t(
			["","","印制封套","放好标签","压片","装入内袋","套上封套","装进保护袋","合上袋口","贴上编号","唱片入架"][c.step],
			["","","Print the jacket","Set the label","Press the record","Inner sleeve","Printed jacket","Protective sleeve","Fold the flap","Number the record","File the record"][c.step])
		c.draw_rect(Rect2(1093,365,420,168),Color(0.2,0.13,0.1,.15))
		c.draw_rect(Rect2(1090,360,420,168),Color("fff4dc"))
		c.draw_texture_rect(preload("res://scripts/ui/paper_fibre.gd").MASK,Rect2(1090,360,420,168),false,Color(1,1,1,.12))
		words(c,Vector2(1120,405),action,23,INK)
		words(c,Vector2(1120,445),fitted(c,c.title_input.text,21,350),21,INK)
		words(c,Vector2(1120,486),"33⅓ RPM   ·   %02d:%02d"%[int(c.audio.get_length())/60,int(c.audio.get_length())%60],17,Color("76614d"))

static func finish(c:Control)->void:
	var studio=c.room.studio
	var eased:=smoothstep(0,.42,c.guide_age)
	_rack(c)
	var tag:=SHELF_TAG
	tag.position.y-=eased*3
	c.draw_rect(Rect2(tag.position+Vector2(6,2),tag.size),Color("5b435a"))
	c.draw_rect(tag,Color("fff1d7"))
	_spine_title(c,tag)
	var slip:=Rect2(112,588,585,155)
	shadow(c,slip,5)
	c.draw_rect(slip,PAPER)
	c.draw_texture_rect(preload("res://scripts/ui/paper_fibre.gd").MASK,slip,false,Color(1,1,1,.15))
	words(c,Vector2(144,637),studio.t("唱片已上架","Record shelved"),30,Color("513f53"))
	words(c,Vector2(550,636),"№  %04d"%c.serial,20,Color("914d59"))
	c.draw_dashed_line(Vector2(145,657),Vector2(665,657),Color("b9a599"),1,7)
	words(c,Vector2(144,704),studio.t("收款  %d","Paid  %d")%int(c.saved_record.get("payment",0)),24)
	words(c,Vector2(416,704),studio.t("余额  %d","Balance  %d")%c.balance_after_shelving,24)
	var centre:=FINISHED.get_center()+Vector2(0,18*(1-eased))
	var spin:float=studio.player.get_playback_position()*TAU/1.8 if studio.player.playing else 0.0
	var slide:float=c.record_slide
	c.draw_set_transform(centre+Vector2(146+slide*39,0),spin,Vector2.ONE*1.96)
	disc(c,Vector2.ZERO)
	c.draw_set_transform(Vector2.ZERO)
	var sleeve:=Rect2(centre-FINISHED.size*.5,FINISHED.size)
	shadow(c,sleeve,9)
	c.draw_rect(Rect2(sleeve.position+Vector2(-6,4),sleeve.size),Color("a07778"))
	c.draw_texture_rect(c.texture,sleeve,false)
	c.draw_line(sleeve.position+Vector2(4,0),sleeve.position+Vector2(4,500),Color("ddc5b8"),3)

static func press_body(c:CanvasItem,rect:Rect2)->void:
	var art:=Bitmap.texture(MACHINES)
	# All five pieces retain their original atlas coordinates at the joint.
	var scale:=rect.size/Vector2(1254,750)
	for region:Rect2 in [Rect2(120,22,170,60),Rect2(958,22,170,60),Rect2(105,82,1040,79),Rect2(55,161,256,342),Rect2(933,161,260,342),Rect2(13,503,1225,201),Rect2(51,704,178,37),Rect2(1009,704,188,37)]:
		c.draw_texture_rect_region(art,Rect2(rect.position+region.position*scale,region.size*scale),region)

static func printer(c:CanvasItem)->void:
	var art:=Bitmap.texture(MACHINES)
	c.draw_texture_rect_region(art,Rect2(180,286,475,166),Rect2(12,833,1225,407))
