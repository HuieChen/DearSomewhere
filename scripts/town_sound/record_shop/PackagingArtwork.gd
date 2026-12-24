extends RefCounted
## Separate back/content/front passes, all in the same table coordinate system.
const UI = preload("res://scripts/ui/paper_ui.gd")
const Bitmap=preload("res://scripts/rebuild/authored_bitmap.gd")
const PAPER=Color("eee8d8")
const INK=Color("343a39")
const FINISHED:=Rect2(804,265,500,500)
const COUNTER:="res://assets/record_craft_20261215/counter.png"
const SHELF_ZOOM:=1.42
const MACHINES:="res://assets/record_craft_20261215/machines.png"
const RACK:=Rect2(65,0,702,310)
const SHELF_TAG:=Rect2(461,9,37,265)
const LEAN:=.295

static func fitted(c: CanvasItem, text: String, point: int, width: float) -> String:
	var font: Font=c.get_theme_default_font()
	if font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x<=width: return text
	while not text.is_empty():
		text=text.left(text.length()-1)
		if font.get_string_size(text+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,point).x<=width: return text+"…"
	return ""

static func shelf_contains(at:Vector2)->bool:
	return SHELF_TAG.grow(9).has_point(SHELF_TAG.get_center()+(at-SHELF_TAG.get_center()).rotated(-LEAN))

static func _rack(c:Control)->void:
	var t:=smoothstep(0,.44,c.guide_age) if c.step==10 else 1.0
	var scale:=lerpf(1.0,SHELF_ZOOM,t)
	c.draw_texture_rect(Bitmap.texture(COUNTER),Rect2(Vector2(-320*t,0),c.size*scale),false)
	var center:=SHELF_TAG.get_center()
	c.draw_set_transform(center,LEAN)
	c.draw_rect(Rect2(-SHELF_TAG.size*.5,SHELF_TAG.size),Color("352437",.58*t))
	c.draw_set_transform(Vector2.ZERO)

static func _file(c:Control)->void:
	_rack(c)
	var slip:=Rect2(112,588,585,155)
	shadow(c,slip,5)
	c.draw_rect(slip,PAPER)
	c.draw_texture_rect(preload("res://scripts/ui/paper_fibre.gd").MASK,slip,false,Color(1,1,1,.15))
	words(c,Vector2(144,642),c.room.studio.t("放进左上方的唱片架","Slide onto the upper left shelf"),26,Color("513f53"))
	words(c,Vector2(144,701),fitted(c,c.title_input.text,24,475),24)
	var progress:float=c.progress if c.locked else 0.0
	var at:Vector2=c.action_origin if c.locked else (c.drag_position if c.dragging or c.returning else FINISHED.get_center())
	var near:=clampf((495.0-at.y)/238.0,0,1)
	var approach:=smoothstep(.05,1,near)
	var t:=lerpf(approach*.32,1.0,smoothstep(0,.88,progress))
	var height:=lerpf(500,SHELF_TAG.size.y,t)
	var turn:=lerpf(approach*.48,PI*.5,smoothstep(.03,.86,progress))
	var width:=height*cos(turn)
	var depth:=SHELF_TAG.size.x*sin(turn)
	var centre:=at.lerp(SHELF_TAG.get_center(),smoothstep(0,1,progress))+Vector2(0,6*sin(progress*PI))
	centre.y=maxf(centre.y,height*.5+7)
	if progress>.8:centre.x+=7*sin((progress-.8)*PI*5)
	var tilt:=LEAN*smoothstep(.42,.96,progress)
	if width>1:
		c.draw_set_transform(centre+Vector2(depth*.5,0).rotated(tilt),tilt,Vector2(width/278,height/282))
		packed(c,Vector2.ZERO,c.texture,c.serial,true)
		c.draw_set_transform(Vector2.ZERO)
	if depth>1:
		_spine(c,centre-Vector2(width*.5,0).rotated(tilt),Vector2(depth,height),tilt)

static func _spine(c:Control,center:Vector2,extent:Vector2,tilt:float)->void:
	var corner:=center-(extent*.5).rotated(tilt)
	c.draw_set_transform(corner,tilt)
	c.draw_rect(Rect2(Vector2(minf(4,extent.x*.14),2),extent),Color("523d52",.72))
	c.draw_rect(Rect2(Vector2.ZERO,extent),Color("f6ddbb"))
	c.draw_rect(Rect2(Vector2.ZERO,extent*Vector2(.09,1)),Color("ffeccf"))
	c.draw_rect(Rect2(Vector2(0,12),Vector2(extent.x,5)),Color("c56865"))
	c.draw_set_transform(Vector2.ZERO)
	if extent.x<28:return
	c.draw_set_transform(corner+Vector2(13,27).rotated(tilt),PI/2+tilt)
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

# The die cut stays open at every position. Build the ring once, with
# explicit vertices at each paper corner, instead of triangulating 128
# polygons on every drag and playback frame.
static var _sleeve_mesh:ArrayMesh

static func _paper_mesh()->ArrayMesh:
	if _sleeve_mesh!=null:return _sleeve_mesh
	var vertices:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var corners:=[Vector2(123,121),Vector2(-123,121),Vector2(-123,-121),Vector2(123,-121)]
	for side in 4:
		var a:Vector2=corners[side]
		var b:Vector2=corners[(side+1)%4]
		for i in 32:
			var outer:=a.lerp(b,i/32.0)
			var index:=vertices.size()
			var next:=(index+2)%(4*32*2)
			vertices.append(outer.normalized()*43)
			vertices.append(outer)
			indices.append_array(PackedInt32Array([index,index+1,next+1,index,next+1,next]))
	var arrays:Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_INDEX]=indices
	_sleeve_mesh=ArrayMesh.new()
	_sleeve_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return _sleeve_mesh

static func paper_front(c: CanvasItem, center: Vector2) -> void:
	c.draw_mesh(_paper_mesh(),null,Transform2D(0.0,center),PAPER)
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

static func _mouth(c:Control)->void:
	if not c.dragging:return
	var lip:Vector2=c._target_rect().get_center()
	var direction:=Vector2.DOWN if c.step==6 else Vector2.RIGHT
	var width:=139.0 if c.step==7 else (126.0 if c.step==6 else 123.0)
	var ink:=Color("fff6df",.98 if c.contact else .55)
	for side in [-1,1]:
		var tip:Vector2=lip+direction*side*width
		c.draw_line(tip-direction*side*27,tip,ink,3,true)

static func paint(c: Control) -> void:
	if c.step<10:c.draw_texture_rect(Bitmap.texture(COUNTER),Rect2(Vector2.ZERO,c.size),false)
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
	var left:=Vector2(385,505); var right:=Vector2(695,505)
	var moving:Vector2=c.local_object(c.drag_position if c.dragging or c.returning else c.source_rect().get_center())
	var origin:Vector2=c.local_object(c.action_origin)
	if c.locked:
		if c.step in [5,6,7]:moving=c.packing_position()
		else:moving=origin.lerp(c._target_rect().get_center(),c.progress)
	c.draw_set_transform(c.object_offset(),0,Vector2.ONE*c.object_scale())
	match c.step:
		2:
			printer(c)
			if c.locked:
				var h:float=340*c.progress
				c.draw_rect(Rect2(385,462,340,h),PAPER)
				# Bottom edge first. The portion still in the machine stays hidden.
				var visible_height:=clampf(h-6,0,328)
				if c.texture!=null and visible_height>0:
					var tex:Vector2=c.texture.get_size()
					var fraction:=visible_height/328.0
					c.draw_texture_rect_region(c.texture,Rect2(391,462+maxf(h-334,0),328,visible_height),Rect2(0,tex.y*(1-fraction),tex.x,tex.y*fraction))
		3:
			disc(c,left,true,false)
			c.draw_circle(left,36,Color("706077"))
			c.draw_arc(left,37,0,TAU,64,Color("e2c2ac"),1,true)
			c.draw_circle(left,3,Color("f8d6bf"))
			var sheet:=Rect2(552,437,118,137)
			shadow(c,sheet,3)
			c.draw_rect(sheet,PAPER)
			c.draw_circle(sheet.get_center(),36,Color("d6cebf"))
			words(c,Vector2(576,561),c.room.studio.t("正面标签","SIDE A"),13)
			label(c,moving)
		4:
			var center:=Vector2(467,650)
			press_body(c,Rect2(36,261,862,535))
			# The bed runs from atlas y=503 to 620. Keep all ellipses on this plane.
			c.draw_set_transform(center,0,Vector2(1.61,.293))
			c.draw_circle(Vector2(0,15),124,Color("594b64"))
			c.draw_circle(Vector2.ZERO,124,Color("d9cad3"))
			disc(c,Vector2.ZERO,false)
			c.draw_set_transform(Vector2.ZERO)
			var pressure:float=c.lever_pull/150.0*.32
			if c.locked:pressure=lerpf(pressure,1.0,smoothstep(0,.43,c.progress))*(1.0-smoothstep(.58,1.0,c.progress))
			var lid:=lerpf(451,647,pressure)
			c.draw_line(Vector2(467,372),Vector2(467,lid-14),Color("80728b"),49)
			c.draw_line(Vector2(455,372),Vector2(455,lid-14),Color("e0d6da"),12)
			c.draw_set_transform(Vector2(center.x,lid),0,Vector2(1.61,.293))
			c.draw_circle(Vector2.ZERO,124,Color("61516c"))
			c.draw_rect(Rect2(-124,-111,248,111),Color("61516c"))
			c.draw_circle(Vector2(0,-111),124,Color("c8b7ca"))
			c.draw_arc(Vector2(0,-111),122,.12,PI-.12,64,Color("f4d8d1"),6,true)
			c.draw_set_transform(Vector2.ZERO)
			var pivot:Vector2=c.LEVER_PIVOT
			var knob:Vector2=c.lever_knob()
			c.draw_line(pivot,knob,Color("594762"),16,true)
			c.draw_line(pivot-Vector2(2,3),knob-Vector2(2,3),Color("aa91a2"),5,true)
			c.draw_circle(pivot,17,Color("644963"))
			c.draw_circle(pivot,10,Color("ead2c4"))
			c.draw_circle(knob+Vector2(2,5),30,Color("844053"))
			c.draw_circle(knob,29,Color("d66766"))
			c.draw_arc(knob,21,-2.8,-1.2,18,Color("ffc2b0"),4,true)
			if c.holding:c.draw_arc(knob,37,-PI/2,-PI/2+TAU*clampf(c.hold_seconds/.36,0,1),40,Color("fff1d1"),5,true)
			if not c.locked and not c.holding:
				var y:=knob.y+54+5*sin(c.guide_age*5)
				for i in 2:
					var tip:=Vector2(knob.x,y+i*13)
					c.draw_polyline(PackedVector2Array([tip+Vector2(-11,-8),tip,tip+Vector2(11,-8)]),Color("874e58",.77-i*.28),3,true)
		5,7:
			var bag:bool=c.step==5
			var inserted:bool=c.behind_lip()
			if bag:paper_back(c,right)
			else:plastic_back(c,right)
			if not inserted:
				if bag:paper_front(c,right)
				else:plastic_front(c,right)
				_mouth(c)
			if bag:disc(c,moving,not inserted)
			else:jacket(c,moving,c.texture)
			if inserted:
				if bag:paper_front(c,right)
				else:plastic_front(c,right)
		6:
			jacket_back(c,left)
			var aligned:bool=c.behind_lip()
			if not aligned:
				jacket_front(c,left,c.texture)
				_mouth(c)
			paper(c,moving)
			if aligned:jacket_front(c,left,c.texture)
		8:
			var fold: float=clampf((moving.y-344)/43,0,1) if c.dragging or c.returning or c.locked else 0.0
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
	_spine(c,SHELF_TAG.get_center(),SHELF_TAG.size,LEAN)
	var slip:=Rect2(112,588,585,155)
	shadow(c,slip,5)
	c.draw_rect(slip,PAPER)
	c.draw_texture_rect(preload("res://scripts/ui/paper_fibre.gd").MASK,slip,false,Color(1,1,1,.15))
	words(c,Vector2(144,637),studio.t("唱片已上架","Record shelved"),30,Color("513f53"))
	words(c,Vector2(550,636),"№  %04d"%c.serial,20,Color("914d59"))
	c.draw_dashed_line(Vector2(145,657),Vector2(665,657),Color("b9a599"),1,7)
	words(c,Vector2(144,704),studio.t("收款  %d","Paid  %d")%int(c.saved_record.get("payment",0)),24)
	words(c,Vector2(416,704),studio.t("余额  %d","Balance  %d")%c.balance_after_shelving,24)
	# Show the receipt proof only after the spine has seated. The master slides out on playback.
	var centre:=FINISHED.get_center()+Vector2(0,30*(1-eased))
	var spin:float=studio.player.get_playback_position()*TAU/1.8 if studio.player.playing else 0.0
	var slide:float=c.record_slide
	if slide>0:
		c.draw_set_transform(centre+Vector2(slide*185,0),spin,Vector2.ONE*1.96)
		disc(c,Vector2.ZERO)
		c.draw_set_transform(Vector2.ZERO)
	var sleeve:=Rect2(centre-FINISHED.size*.5,FINISHED.size)
	c.draw_texture_rect(c.texture,sleeve,false,Color(1,1,1,eased))

static func press_body(c:CanvasItem,rect:Rect2)->void:
	var art:=Bitmap.texture(MACHINES)
	# All five pieces retain their original atlas coordinates at the joint.
	var scale:=rect.size/Vector2(1254,750)
	for region:Rect2 in [Rect2(120,22,170,60),Rect2(958,22,170,60),Rect2(105,82,1040,79),Rect2(55,161,256,342),Rect2(933,161,260,342),Rect2(13,503,1225,201),Rect2(51,704,178,37),Rect2(1009,704,188,37)]:
		c.draw_texture_rect_region(art,Rect2(rect.position+region.position*scale,region.size*scale),region)

static func printer(c:CanvasItem)->void:
	var art:=Bitmap.texture(MACHINES)
	c.draw_texture_rect_region(art,Rect2(145,268,820,274),Rect2(12,833,1225,407))
