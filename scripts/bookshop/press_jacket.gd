extends Control
## One printing surface per copy, also projected onto the upper boards in the pile.
const Plates=preload("res://scripts/bookshop/plates.gd")
const SERIF=preload("res://modules/restaurant/assets/fonts/noto_serif_sc.ttf")
const PEN=preload("res://modules/restaurant/assets/fonts/lxgw_wenkai_lite.ttf")
const Binding=preload("res://scripts/bookshop/jackets.gd")
const STOCK:=[3,1,5,4,5,3,0,4,1,5]
const FORMATS:=[Vector2(482,588),Vector2(468,676),Vector2(510,635),Vector2(510,682),Vector2(464,614),
	Vector2(510,710),Vector2(458,596),Vector2(478,566),Vector2(510,552),Vector2(396,700)]
const GOLD=Color("efd194")
const IVORY=Color("fff3d6")
const SOOT=Color("342a23")
const LEATHER=Color("664337")
var number:int
var en:bool
var back:bool
var art:Texture2D
var stock:Color

static func paper(n:int)->Color:
	return Color(Binding.DYES[STOCK[n-1]])

static func frame(n:int)->Rect2:
	var extent:Vector2=FORMATS[n-1]
	return Rect2(Vector2(795,415)-extent*.5,extent)

func imprint(n:int,title:String,author:String,english:bool,blurb:="")->void:
	number=n
	en=english
	name="PressJacket"
	mouse_filter=MOUSE_FILTER_IGNORE
	size=FORMATS[n-1]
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
		_type("BackCopy",verse+row,Rect2(72,112,size.x-144,size.y-224),30,IVORY,PEN)
		return
	art=Plates.load_plate("S%02d"%n)
	match n:
		1:
			var parts:=title.split(" with " if en else "：",true,1)
			_type("CoverTitle",parts[0],Rect2(62,48,386,99),62,IVORY)
			if parts.size()>1:_type("Subtitle",("with " if en else "")+parts[1],Rect2(65,153,382,62),32,GOLD,PEN)
			_type("Series","Small Business   ·   I" if en else "民 间 创 业 丛 书    ·    一",Rect2(63,514,405,50),21,IVORY)
		2:
			_type("CoverTitle",_wrap(title,"a Smug","自以为是"),Rect2(52,48,393,185),49,IVORY,PEN,HORIZONTAL_ALIGNMENT_LEFT)
			_type("Credit","An anonymous seabird" if en else "匿名海鸟来稿",Rect2(48,561,377,44),24,GOLD,PEN,HORIZONTAL_ALIGNMENT_RIGHT)
		3:
			_type("Field","FIELD NOTES   /   03" if en else "海 岸 调 查 记 录    /    03",Rect2(57,28,406,45),22,GOLD,SERIF,HORIZONTAL_ALIGNMENT_LEFT)
			_type("CoverTitle",_wrap(title,"Gulls","的长期").replace("\n的","的\n"),Rect2(55,91,430,149),47,IVORY,SERIF,HORIZONTAL_ALIGNMENT_LEFT)
		4:
			var parts:=title.split("101")
			if not en:_type("Prefix",parts[0],Rect2(56,31,415,64),43,IVORY)
			_type("CoverTitle","101",Rect2(40,24 if en else 103,440,182 if en else 151),147,GOLD)
			_type("Subtitle",_wrap(parts[1].strip_edges(),"a Sandwich",""),Rect2(40,215 if en else 265,440,126 if en else 78),46,IVORY)
		6:
			_type("CoverTitle",_wrap(title,"a Classic","读过"),Rect2(52,42,427,132),49,IVORY)
			_type("CoverAuthor",author,Rect2(60,181,410,46),25,GOLD,PEN)
			_type("Boast","An intellectual bestseller" if en else "知识界畅销读物",Rect2(55,609,292,48),19,IVORY)
			_type("Sales","Copies sold: 3" if en else "销量：3",Rect2(351,609,126,48),19,GOLD)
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

func _print(r:Rect2,focus:=Vector2(.5,.5),wash:=Color.WHITE)->void:
	var source:=art.get_size()
	var cut:=r.size*minf(source.x/r.size.x,source.y/r.size.y)
	draw_texture_rect_region(art,r,Rect2((source-cut)*focus,cut),wash)

func _draw()->void:
	if back:
		draw_set_transform(Vector2(size.x,0),0,Vector2(-1,1))
	var board:int=STOCK[number-1]
	draw_texture_rect_region(Binding.COVERS[board],Rect2(Vector2.ZERO,size),Binding.BOARDS[board],Color(Binding.TINT[board]))
	if back or not art:return
	match number:
		1:_print(Rect2(78,243,355,239),Vector2(.5,.23))
		2:_print(Rect2(79,245,328,303),Vector2(.5,.96))
		3:_print(Rect2(74,265,382,311))
		4:_print(Rect2(79,361,365,229),Vector2(.5,.45))
		6:_print(Rect2(116,248,314,329))
		10:_print(Rect2(171,64,188,534),Vector2(.62,.56))
