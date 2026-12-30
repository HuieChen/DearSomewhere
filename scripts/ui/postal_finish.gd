extends RefCounted
## Small pieces of printed stationery. No new controls or hit areas.
const IVORY := Color("fff1ce")
const INK := Color("254e50")
const BLUE := Color("336f76")
const RUST := Color("a44632")
const RULE := Color("98603e69")
const FIBRE := preload("res://assets/authoring/campaign_mail_20261204/cutouts/thanks_sheet.png")
const PRINT := preload("res://assets/authoring/town_paper_1229/maritime.png")

static func _layer(sheet:Control,id:String,over:Node=null)->Control:
	var marks:=Control.new()
	marks.name=id
	marks.mouse_filter=Control.MOUSE_FILTER_IGNORE
	marks.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sheet.add_child(marks)
	marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if over:sheet.move_child(marks,over.get_index()+1)
	return marks

static func _paper(c:Control,bounds:Rect2,tint:Color)->void:
	c.draw_texture_rect_region(FIBRE,bounds,Rect2(246,158,572,410),tint)

# The large nine-patch has clipped corners. Keep fibres within its edge.
static func _inlay(c:Control)->void:
	var w:=c.size.x
	var h:=c.size.y
	# Short single-line slips are narrower at both corners.
	if minf(w,h)<8.0:return
	var edge:=minf(48.0,minf(w,h)*.5-1.0)
	var pts:=PackedVector2Array([Vector2(edge,2),Vector2(w-edge,2),Vector2(w-2,edge),
		Vector2(w-2,h-edge),Vector2(w-edge,h-2),Vector2(edge,h-2),Vector2(2,h-edge),Vector2(2,edge)])
	var uv:=PackedVector2Array()
	for p in pts:
		uv.append((Vector2(246,158)+p/c.size*Vector2(572,410))/FIBRE.get_size())
	c.draw_polygon(pts,PackedColorArray([Color("ffffff9a")]),uv,FIBRE)

static func _stripe(c:Control,y:float)->void:
	for i in int((c.size.x-48.0)/36.0):
		var x:=30.0+36*i
		var tone:=RUST if i%2==0 else BLUE
		c.draw_colored_polygon(PackedVector2Array([Vector2(x,y+6),Vector2(x+5,y),Vector2(x+25,y),Vector2(x+20,y+6)]),tone)

# Leave the whole row in place as its ink changes. The line underneath the
# type is also a non-colour cue when crossing the page with a keyboard.
static func link(key:Button,tint:=BLUE,heavy:=false)->void:
	for mode in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		var skin:=StyleBoxFlat.new()
		skin.bg_color=Color.TRANSPARENT
		skin.content_margin_left=6
		skin.content_margin_right=6
		skin.content_margin_top=3
		skin.content_margin_bottom=3
		var chosen:bool=mode in ["pressed","hover_pressed"]
		var lit:bool=mode in ["hover","focus"]
		if chosen:skin.bg_color=Color(tint,.19)
		elif lit:skin.bg_color=Color(tint,.09)
		skin.border_color=tint if chosen or lit else Color(tint,.35 if heavy else .22)
		skin.border_width_bottom=3 if chosen or lit else 2
		skin.set_corner_radius_all(3)
		key.add_theme_stylebox_override(mode,skin)
		var ink:=Color("877559") if mode=="disabled" else (RUST if lit or chosen else tint)
		key.add_theme_color_override("font_color" if mode=="normal" else "font_"+mode+"_color",ink)

# A small seaside post card. The cancellation is dated with the current
# round, so there is no invented clock time when an older save is reopened.
static func postcard(sheet:Control,day:int,english:bool,face:Font)->void:
	var c:=_layer(sheet,"PostcardPrint",sheet.get_node("PaintedSheet"))
	# The swallow comes back on the last round.
	var motif:int=[1,0,2,3,1][clampi(day-1,0,4)]
	var src:=Rect2(Vector2(motif%2,motif/2)*640.0+Vector2(4,4),Vector2(632,632))
	c.draw.connect(func():
		var r:=Rect2(Vector2.ZERO,c.size)
		_paper(c,r.grow(-12),Color("ffffffa4"))
		_stripe(c,14)
		_stripe(c,c.size.y-20)
		c.draw_line(Vector2(250,42),Vector2(250,c.size.y-42),RULE,1.6,true)
		var y:=c.size.y*.5
		c.draw_set_transform(Vector2(126,y-21),-.055)
		c.draw_rect(Rect2(-83,-87,168,177),Color("80543749"))
		c.draw_rect(Rect2(-84,-91,168,177),Color("fffae6"))
		for i in 12:
			for edge in [-84,84]:
				c.draw_circle(Vector2(edge,-82+i*14.5),3.6,Color("efd9b6"),true,-1,true)
				c.draw_circle(Vector2(-77+i*14.0,-91 if edge<0 else 86),3.6,Color("efd9b6"),true,-1,true)
		c.draw_rect(Rect2(-74,-81,148,157),Color("c4dcca"))
		c.draw_rect(Rect2(-74,-81,148,157),BLUE,false,2.0,true)
		c.draw_texture_rect_region(PRINT,Rect2(-66,-77,132,132),src)
		c.draw_string(face,Vector2(-74,68),"S O L M E R E",HORIZONTAL_ALIGNMENT_CENTER,148,17,INK)
		c.draw_set_transform(Vector2(190,y+82),-.15)
		var stamp:=Color("8c3a2bd9")
		c.draw_arc(Vector2.ZERO,44,.12,TAU-.08,48,stamp,2.8,true)
		c.draw_arc(Vector2.ZERO,39,.28,TAU+.02,48,stamp,1.3,true)
		for side in [-1,1]:
			c.draw_line(Vector2(-35,16*side),Vector2(35,16*side),stamp,1.6,true)
		for row in [-1,0,1]:
			var pts:=PackedVector2Array()
			for k in 33:pts.append(Vector2(-130+k*2.6,row*11+3.8*sin(k*.32)))
			c.draw_polyline(pts,stamp,2.4,true)
		var mark:=("DAY %d" if english else "第%d天")%day
		c.draw_string(face,Vector2(-38,7),mark,HORIZONTAL_ALIGNMENT_CENTER,76,20,stamp)
		c.draw_set_transform(Vector2.ZERO))

static func journal(page:Control)->void:
	var c:=_layer(page,"SewnMargin",page.get_node("PaperStock"))
	c.draw.connect(func():
		var w:=c.size.x
		var h:=c.size.y
		_inlay(c)
		c.draw_rect(Rect2(12,37,11,h-74),Color("8f63402a"))
		for y in range(52,int(h-24),52):
			c.draw_circle(Vector2(17,y),5.3,Color("744931"),true,-1,true)
			c.draw_line(Vector2(-4,y-3),Vector2(17,y),Color("68432e"),6,true)
			c.draw_line(Vector2(-4,y-5),Vector2(16,y-2),Color("e0af69"),3,true)
		c.draw_line(Vector2(38,96),Vector2(w-36,96),RUST,2,true)
		c.draw_line(Vector2(38,101),Vector2(w-36,101),RULE,1,true)
		c.draw_line(Vector2(38,h-86),Vector2(w-36,h-86),RULE,1.5,true))

static func album(page:Control)->void:
	var c:=_layer(page,"AlbumCloth",page.get_node("PaintedStock"))
	c.draw.connect(func():
		var w:=c.size.x
		var h:=c.size.y
		c.draw_rect(Rect2(3,7,w,h),Color("39231445"))
		c.draw_rect(Rect2(0,0,w,h),Color("355f59"))
		c.draw_rect(Rect2(9,0,18,h),Color("264944"))
		c.draw_dashed_line(Vector2(18,7),Vector2(18,h-7),Color("d4b883"),2.3,7.0)
		_paper(c,Rect2(34,9,w-44,h-18),Color("fff8e9"))
		c.draw_rect(Rect2(34,9,6,h-18),Color("6640273b"))
		c.draw_line(Vector2(53,154),Vector2(w-36,154),RULE,1.6,true)
		for k in [0,1]:
			var x:=53.0 if k==0 else w-38.0
			var sign_x:=1 if k==0 else -1
			c.draw_colored_polygon(PackedVector2Array([Vector2(x,h-26),Vector2(x,h-55),Vector2(x+sign_x*29,h-26)]),Color("86634b")))

static func map_note(page:Control)->void:
	var c:=_layer(page,"NoteEdges",page.get_node("PaperStock"))
	c.draw.connect(func():
		_inlay(c)
		for left in [true,false]:
			var x:=19.0 if left else c.size.x-19
			var y:=c.size.y*.5
			c.draw_line(Vector2(x,y-12),Vector2(x,y+12),RUST,2.2,true)
			c.draw_circle(Vector2(x,y),3.5,RUST,true,-1,true))
