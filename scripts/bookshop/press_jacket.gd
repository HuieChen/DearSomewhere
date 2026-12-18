extends Control
## One printing surface per copy, also projected onto the upper boards in the pile.
const Plates=preload("res://scripts/bookshop/plates.gd")
const SERIF=preload("res://modules/restaurant/assets/fonts/noto_serif_sc.ttf")
const PEN=preload("res://modules/restaurant/assets/fonts/lxgw_wenkai_lite.ttf")
const FIBRE=preload("res://scripts/ui/paper_fibre.gd").MASK
const CLOTH=["59624d","7d5747","51666b","79623f","615657",
	"465953","676342","815952","505e66","675344"]
const FORMATS:=[Vector2(482,588),Vector2(468,676),Vector2(510,635),Vector2(510,682),Vector2(464,614),
	Vector2(510,710),Vector2(458,596),Vector2(478,566),Vector2(510,552),Vector2(396,700)]
const GOLD=Color("efd194")
const IVORY=Color("fff3d6")
const SOOT=Color("342a23")
const LEATHER=Color("664337")
const POST_RED=Color("855047")
const POST_BLUE=Color("536772")
var number:int
var en:bool
var back:bool
var cloth:Color
var art:Texture2D
var stock:Color

static func paper(n:int)->Color:
	var c:=Color(CLOTH[n-1])
	return Color("efe3c6").lerp(c,.16) if n in [3,8] else c

static func frame(n:int)->Rect2:
	var extent:Vector2=FORMATS[n-1]
	return Rect2(Vector2(795,415)-extent*.5,extent)

func imprint(n:int,title:String,author:String,english:bool,blurb:="")->void:
	number=n
	en=english
	name="PressJacket"
	mouse_filter=MOUSE_FILTER_IGNORE
	size=FORMATS[n-1]
	cloth=Color(CLOTH[n-1])
	stock=paper(n)
	back=not blurb.is_empty()
	texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if back:
		var verse:=""
		var row:=""
		var sep:=" " if en else ""
		for word:String in blurb.split(sep):
			var trial:=word if row.is_empty() else row+sep+word
			if PEN.get_string_size(trial,HORIZONTAL_ALIGNMENT_LEFT,-1,30).x>size.x-152:
				verse+=row+"\n"
				row=word
			else:row=trial
		_type("BackCopy",verse+row,Rect2(72,112,size.x-144,size.y-224),30,SOOT if n in [3,8] else IVORY,PEN)
		return
	art=Plates.load_plate("S%02d"%n)
	match n:
		1:
			var parts:=title.split(" with " if en else "：",true,1)
			_type("CoverTitle",parts[0],Rect2(62,48,404,102),62,IVORY)
			if parts.size()>1:_type("Subtitle",("with " if en else "")+parts[1],Rect2(65,153,398,62),32,GOLD,PEN)
			_type("Series","Small Business   ·   I" if en else "民 间 创 业 丛 书    ·    一",Rect2(63,514,405,50),21,IVORY)
		2:
			_type("CoverTitle",_wrap(title,"a Smug","自以为是"),Rect2(52,48,393,185),49,IVORY,PEN,HORIZONTAL_ALIGNMENT_LEFT)
			_type("Credit","An anonymous seabird" if en else "匿名海鸟来稿",Rect2(36,584,389,56),24,GOLD,PEN,HORIZONTAL_ALIGNMENT_RIGHT)
		3:
			_type("Field","FIELD NOTES   /   03" if en else "海 岸 调 查 记 录    /    03",Rect2(57,28,406,45),22,cloth,SERIF,HORIZONTAL_ALIGNMENT_LEFT)
			_type("CoverTitle",_wrap(title,"Gulls","的长期").replace("\n的","的\n"),Rect2(55,91,430,149),47,Color("243f45"),SERIF,HORIZONTAL_ALIGNMENT_LEFT)
		4:
			var parts:=title.split("101")
			if not en:_type("Prefix",parts[0],Rect2(40,31,439,75),43,IVORY)
			_type("CoverTitle","101",Rect2(40,4 if en else 70,440,232),174,GOLD)
			_type("Subtitle",_wrap(parts[1].strip_edges(),"a Sandwich",""),Rect2(40,215 if en else 265,440,126 if en else 78),46,IVORY)
		5:
			_type("CoverTitle",_wrap(title,"at Chess","输掉"),Rect2(45,266,395,189),53,IVORY)
			_type("Imprint",author,Rect2(38,505,402,51),21,GOLD)
		6:
			_arch()
			_type("CoverTitle",_wrap(title,"a Classic","读过"),Rect2(52,42,427,142),49,IVORY)
			_type("CoverAuthor",author,Rect2(60,181,410,46),25,GOLD,PEN)
			_type("Boast","An intellectual bestseller" if en else "知识界畅销读物",Rect2(55,609,292,48),19,IVORY)
			_type("Sales","Copies sold: 3" if en else "销量：3",Rect2(340,609,138,48),19,GOLD)
		7:
			if en:_type("CoverTitle",_wrap(title,"a Lemon",""),Rect2(29,450,421,126),38,IVORY,PEN)
			else:_type("CoverTitle","\n".join(title.split("")),Rect2(356,37,71,518),36,IVORY,PEN)
		8:
			_type("Imprint",author,Rect2(55,61,208,48),25,POST_RED,SERIF,HORIZONTAL_ALIGNMENT_LEFT)
			_type("CoverTitle",_wrap(title,"from","不会"),Rect2(53,204,385,146),43,SOOT,PEN)
		9:
			_type("CoverTitle",_wrap(title,"of Solmere",""),Rect2(90,43,370,112),46,GOLD)
		10:
			var lines:="\n".join(title.split("")) if not en else _wrap(title,"Doing","").replace("Doing ","Doing\n")
			_type("CoverTitle",lines,Rect2(36,57,116,490),44 if not en else 34,IVORY)
			_type("Imprint",author,Rect2(35,593,118,56),18,GOLD,PEN)

func _wrap(text:String,latin:String,han:String)->String:
	var start:=latin if en else han
	if start.is_empty():return text
	return text.replace((" " if en else "")+start,"\n"+start)

func _type(tag:String,copy:String,r:Rect2,pt:int,ink:Color,font:Font=SERIF,align:=HORIZONTAL_ALIGNMENT_CENTER)->void:
	var face:=FontVariation.new()
	face.base_font=font
	face.variation_embolden=.5 if pt>28 else .28
	while pt>12:
		var extent:=face.get_multiline_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,-1,pt)
		if extent.x<r.size.x-4 and extent.y<r.size.y-4:break
		pt-=1
	var label:=Label.new()
	label.name=tag
	label.mouse_filter=MOUSE_FILTER_IGNORE
	label.text=copy
	label.position=r.position
	label.size=r.size
	label.add_theme_font_override("font",face)
	label.add_theme_font_size_override("font_size",pt)
	label.add_theme_constant_override("line_spacing",0)
	label.add_theme_color_override("font_color",ink)
	label.horizontal_alignment=align
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	add_child(label)

func _arch()->void:
	# A die-cut window over the Rodin photograph. Keep the original duotone ink.
	var arch:=Polygon2D.new()
	var points:=PackedVector2Array([Vector2(100,586)])
	var uv:=PackedVector2Array()
	for i in 49:
		points.append(Vector2(265,409)+Vector2.from_angle(PI+i*PI/48.)*165)
	points.append(Vector2(430,586))
	for p in points:uv.append(Vector2(12,48)+(p-Vector2(100,244))*Vector2(576,597)/Vector2(330,342))
	arch.polygon=points
	arch.uv=uv
	arch.texture=art
	var bronze:=ShaderMaterial.new()
	bronze.shader=preload("res://scripts/bookshop/plate.gdshader")
	arch.material=bronze
	add_child(arch)

func _print(r:Rect2,focus:=Vector2(.5,.5),wash:=Color.WHITE)->void:
	var source:=art.get_size()
	var cut:=r.size*minf(source.x/r.size.x,source.y/r.size.y)
	draw_texture_rect_region(art,r,Rect2((source-cut)*focus,cut),wash)

func _line(a:Vector2,b:Vector2,c:Color,width:=2.)->void:
	draw_line(a,b,c,width,true)

func _diamond(p:Vector2,r:float,c:Color)->void:
	draw_colored_polygon([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r],c)

func _draw()->void:
	var w:=size.x
	var h:=size.y
	draw_rect(Rect2(Vector2.ZERO,size),stock)
	if back:
		_reverse()
	else:
		match number:
			1: # A folding agricultural screen mounted on half calf.
				draw_rect(Rect2(62,243,400,251),GOLD,false,2)
				_print(Rect2(68,249,388,239),Vector2(.5,.23))
				_line(Vector2(147,153),Vector2(381,153),GOLD,1.5)
			2: # Theatre poster with a low, dark stage.
				draw_rect(Rect2(0,0,w,254),Color("55352c"))
				_print(Rect2(0,250,w,316),Vector2(.5,.96))
				for i in 5:
					var p:=Vector2(17+i*12,261)
					_line(p,p+Vector2(25,-27),GOLD,3)
					_line(size-p+Vector2(0,148),size-p+Vector2(-25,175),GOLD,3)
				_line(Vector2(93,565),Vector2(400,565),GOLD)
			3: # Flecked field report, stitched at the fold.
				_print(Rect2(0,256,w,379))
				_line(Vector2(56,83),Vector2(471,83),cloth,2)
				for i in 3:draw_rect(Rect2(439+i*12,35,6,32),cloth)
			4:
				_print(Rect2(0,371,w,311),Vector2(.5,.45))
				for x:int in [70,445]:
					for i in 3:_diamond(Vector2(x,149+i*22),7,GOLD)
				_line(Vector2(0,367),Vector2(w,367),GOLD,5)
			5:
				_print(Rect2(0,0,464,222),Vector2(.5,.35),Color("fff3db"))
				_checks(219)
				_line(Vector2(114,478),Vector2(365,478),GOLD)
				_diamond(Vector2(240,478),8,GOLD)
			6:
				draw_arc(Vector2(265,409),172,PI,TAU,48,GOLD,2,true)
				for x:int in [93,437]:_line(Vector2(x,409),Vector2(x,593),GOLD)
				_line(Vector2(92,593),Vector2(438,593),GOLD)
				for x:int in [133,398]:_diamond(Vector2(x,204),6,GOLD)
			7:
				_print(Rect2(26,0,432,432 if en else 596),Vector2(.5,.27))
				if not en:
					draw_rect(Rect2(349,0,85,h),cloth)
					for x:int in [356,427]:_line(Vector2(x,0),Vector2(x,h),GOLD,1.5)
				else:_line(Vector2(21,436),Vector2(w,436),GOLD,3)
				var fruit:=Vector2(55,459) if en else Vector2(391,567)
				draw_circle(fruit,10,GOLD)
				_line(fruit+Vector2(0,-12),fruit+Vector2(10,-17),IVORY,4)
			8:_post()
			9:_atlas()
			10:
				_print(Rect2(167,0,229,700),Vector2(.62,.56))
				for x:int in [157,162]:_line(Vector2(x,0),Vector2(x,h),GOLD,1.5)
				_diamond(Vector2(91,559),6,GOLD)
	_binding()
	draw_texture_rect(FIBRE,Rect2(Vector2.ZERO,size),false,Color(1,1,1,.78))

func _checks(y:float)->void:
	for i in 16:
		for j in 2:
			draw_rect(Rect2(i*29,y+j*29,29,29),stock if (i+j)%2==0 else IVORY)

func _reverse()->void:
	var w:=size.x
	var h:=size.y
	match number:
		1,9:
			for y:float in [71.,h-71]:
				_line(Vector2(76,y),Vector2(w-89,y),GOLD)
				_diamond(Vector2(w*.5,y),8,GOLD)
		2:
			for i in 6:
				var p:=Vector2(28+i*12,h-45)
				_line(p,p+Vector2(22,-26),GOLD,3)
		3:
			for i in 3:draw_rect(Rect2(50+i*12,55,6,39),cloth)
			_line(Vector2(50,h-67),Vector2(w-64,h-67),cloth,2)
		4:
			for i in 3:_diamond(Vector2(w*.5+(i-1)*26,h-80),7,GOLD)
		5:_checks(h-91)
		7:
			draw_circle(Vector2(w*.5,h-78),17,GOLD)
			_line(Vector2(w*.5,h-100),Vector2(w*.5+14,h-110),IVORY,6)
		8:
			_line(Vector2(0,38),Vector2(w*.5,158),Color(POST_RED,.45))
			_line(Vector2(w*.5,158),Vector2(w,38),Color(POST_RED,.45))
			for i in 6:draw_rect(Rect2(50+i*39,h-95,31,38),POST_RED,false,1.8,true)
		10:
			for x:int in [41,46]:_line(Vector2(x,0),Vector2(x,h),GOLD,1.5)

func _binding()->void:
	var w:=size.x
	var h:=size.y
	var x:=w-30 if back else 30.
	if number in [1,9]:
		draw_rect(Rect2(w-49 if back else 0.,0,49,h),LEATHER)
		for offset:int in [-19,8,13]:_line(Vector2(x+offset,0),Vector2(x+offset,h),GOLD,1.7)
		if number==9:
			for y:float in [0.,h]:
				var corner:=Vector2(0 if back else w,y)
				var a:=Vector2(69 if back else -69,0)
				var b:=Vector2(0,69 if y==0 else -69)
				draw_colored_polygon([corner,corner+a,corner+b],LEATHER)
				_line(corner+a*.88,corner+b*.88,GOLD)
	elif number==6:
		for pad:int in [22,29]:
			draw_rect(Rect2(pad if back else 18+pad,pad,w-18-2*pad,h-2*pad),GOLD,false,1.6,true)
		for xx:int in ([29,463] if back else [47,481]):
			for yy:int in [29,681]:_diamond(Vector2(xx,yy),8,GOLD)
		for y:int in [28,44,666,682]:_line(Vector2(w-29 if back else 0.,y),Vector2(w if back else 29.,y),GOLD,3)
	elif number==8:
		for side:float in [0.,h-16]:
			for i in 18:
				var p:=Vector2(11+i*26,side)
				draw_colored_polygon([p,p+Vector2(13,0),p+Vector2(4,16),p+Vector2(-9,16)],POST_RED if i%2 else POST_BLUE)
	elif number==3:
		for y:int in [76,310,541]:
			_line(Vector2(x-7,y),Vector2(x-7,y+37),Color("353d39"),4)
			_line(Vector2(x-8,y),Vector2(x-8,y+35),IVORY,1.7)
	_line(Vector2(x,0),Vector2(x,h),Color("24150b38"),6)
	_line(Vector2(x+4,0),Vector2(x+4,h),Color("ffedca60"),2)
	_line(Vector2(2,1),Vector2(w-2,1),Color("fff5cc5c"),2)

func _post()->void:
	for y:int in [277,340,403]:_line(Vector2(53,y),Vector2(437,y),Color("77564187"),1.8)
	draw_rect(Rect2(329,48,103,122),IVORY)
	for y in 11:
		for x:int in [329,432]:draw_circle(Vector2(x,53+y*11),3.4,stock)
	_print(Rect2(338,57,85,104),Vector2(1,.5))
	for r:int in [44,38]:draw_arc(Vector2(320,130),r,0,TAU,40,Color(POST_BLUE,.8),2,true)
	for j in 3:
		var wave:=PackedVector2Array()
		for i in 66:wave.append(Vector2(200+i*2,116+j*12+sin(i*.15)*5))
		draw_polyline(wave,Color(POST_BLUE,.7),2,true)
	for i in 6:draw_rect(Rect2(204+i*39,463,31,38),POST_RED,false,1.8,true)

func _atlas()->void:
	_print(Rect2(64,166,446,386),Vector2(.5,.61),Color("f4dfba"))
	var p:=Vector2(398,271)
	for r:int in [41,52]:draw_arc(p,r,0,TAU,56,IVORY,1.5,true)
	for i in 8:
		var axis:=Vector2.from_angle(i*PI/4)
		draw_colored_polygon([p,p+axis.orthogonal()*8,p+axis*(74 if i%2==0 else 36)],IVORY)
		draw_colored_polygon([p,p-axis.orthogonal()*8,p+axis*(74 if i%2==0 else 36)],SOOT)

