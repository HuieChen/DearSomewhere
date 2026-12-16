extends Control
## Cloth cases and sewn bindings. Each front plate is a separately credited museum image.
## The coordinates are in the closed volume's 510 × 710 local frame.
const TYPE=preload("res://modules/restaurant/assets/fonts/noto_serif_sc.ttf")
const FIBRE=preload("res://scripts/ui/paper_fibre.gd").MASK
const Plates=preload("res://scripts/bookshop/plates.gd")
const CREAM=Color("fff0ce")
const SOOT=Color("242728")
const STAMP=Color("9d3c2a")
# Cloth, hot foil, second ink, deep relief.
const INKS:=[
	["263f43","e8bc80","d57856","182b30"],["5b3238","edc580","d08362","351f2b"],
	["394766","e6c389","c8764b","1e263d"],["405a46","f1ce8c","d38b59","1c362d"],
	["8e3e2b","f4d99d","e7a568","492521"],["34415a","f4d3a6","76a298","172436"],
	["59394e","edc997","bc7272","302435"],["2d5659","f4d9a0","7eada1","1c383d"],
	["39312e","e3c08d","c45840","211f20"],["35556f","ffe0ad","d69552","1b3346"],
	["603226","f0cd8d","c68146","302020"],["284334","eac896","a0a964","1d2c25"]]
enum Art { ROOFS, GARDEN, THREAD, COLUMN, WATER, SHOUT, NOIR, PASTURE, ORBIT }
# Intentional groupings by subject. Variation within a family is keyed to the
# book, not to runtime randomness, so returning to a volume restores its print.
const FAMILIES:={
	Art.ROOFS:"001 002 004 006 010 021 022 024 026 035 036 040 046 051 052 081 099 100 R39 R40 R42 R52 R53 R59 R69 R70",
	Art.GARDEN:"003 005 020 025 032 033 034 037 038 043 044 045 049 053 086 088 089 095 097 R22 R28 R29 R30 R31 R34 R35 R54 R58",
	Art.THREAD:"008 009 014 015 076 084 093 R72",
	Art.COLUMN:"011 013 016 017 018 019 028 029 030 031 041 042 R23 R32 R33 R41 R43 R44 R45 R47 R48",
	Art.WATER:"012 023 039 047 050 054 080 091 096 R10 R36 R37 R38 R49 R57 R60 R63 R67",
	Art.SHOUT:"007 048 055 094 R21 R24 R25 R26 R27 R46 R50 R51 R55 R61 R62 R64 R65",
	Art.NOIR:"056 057 058 059 060 061 062 063 064 065 066 067 068 069 070 R01 R02 R03 R04 R05 R06 R07 R08 R09 R11 R12 R13 R14 R15 R16 R17 R18 R19 R20",
	Art.PASTURE:"072 073 074 077 079 085 087 R56 R66 R68 R71",
	Art.ORBIT:"027 071 075 078 082 083 090 092 098"}
const SPECIAL:={"001":1,"002":5,"003":3,"007":8,"008":7,"011":2,"012":3,"014":0,"023":9,"038":10,"044":9,"056":8,"079":10,"R05":9,"R08":2,"R30":6}
var plate:Texture2D
var top_title:=false
var image_rect:Rect2
var key:String
var art:int=Art.GARDEN
var cloth:Color
var foil:Color
var accent:Color
var dark:Color
var age:float
var stock:Color
var edition_seed:int
var rand:=RandomNumberGenerator.new()
var sold_out:bool

static func palette_for(id:String,title:String)->Array:
	return INKS[SPECIAL.get(id,(id+title).hash()%INKS.size())]

static func cloth_for(id:String,title:String,wear:float)->Color:
	return Color(palette_for(id,title)[0]).lightened(.045*wear)

func set_type(book:Dictionary,en:bool,year:int,language:String,sold:bool)->void:
	var title:String=book.title
	var author:String=book.get("author_en",book.author) if en else book.author
	key=book.get("id",title)
	edition_seed=(key+title).hash()
	sold_out=sold
	for family:int in FAMILIES:
		if key in FAMILIES[family].split(" "):
			art=family
			break
	var palette:Array=palette_for(key,title)
	age=clampf((2026-year)/230.0,0.0,1.0) if year>0 else (.78 if key=="014" else .08)
	cloth=cloth_for(key,title,age)
	foil=Color(palette[1])
	accent=Color(palette[2])
	dark=Color(palette[3])
	stock=CREAM.lerp(Color("ebce98"),age*.65)
	var parts:=title.split("（",false,1)
	var meta:=language
	if year>0:meta=str(year)+("    ·    "+language if language!="" else "")
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	plate=Plates.load_plate(key)
	assert(plate!=null,key)
	tooltip_text=Plates.caption(key) if en else "克利夫兰艺术博物馆 · 开放馆藏"
	top_title=art in [Art.GARDEN,Art.WATER,Art.ORBIT] or (edition_seed%6==0 and art!=Art.SHOUT)
	if art==Art.THREAD and en:art=Art.NOIR
	if art==Art.THREAD:
		image_rect=Rect2(9,11,445,688)
		_vertical("CoverTitle",title,386,77,48,335,SOOT)
		_vertical("CoverAuthor",author,297,82,23,292,CREAM)
	else:
		var top:=26 if top_title else 360
		image_rect=Rect2(60,239 if top_title else 31,420,329 if top_title else 315)
		if art==Art.NOIR:image_rect=Rect2(32,223 if top_title else 0,477,356 if top_title else 353)
		if art==Art.SHOUT:image_rect=Rect2(32,0,477,359)
		var ink:=SOOT if art==Art.SHOUT else CREAM
		var lines:=parts[0]
		if lines.length()>7:
			var pivot:=ceili(lines.length()*.5)
			if en:
				var best_break:=0
				var best:=lines.length()
				for i in lines.length():
					if lines[i]==" " and absi(i-pivot)<best:
						best=absi(i-pivot)
						best_break=i
				pivot=best_break if best_break>0 else lines.length()
			if pivot<lines.length():lines=lines.left(pivot)+"\n"+lines.substr(pivot).strip_edges()
		var subtitle:=parts.size()>1
		_type("CoverTitle",lines,Rect2(65,top,410,102 if subtitle else 137),57,ink)
		if subtitle:_type("Subtitle","（"+parts[1],Rect2(67,top+103,406,37),22,ink)
		_type("CoverAuthor",author,Rect2(66,top+145,408,47),25,STAMP if art==Art.SHOUT else foil)
	if sold:
		_type("SoldOut","SOLD OUT" if en else "已售罄",Rect2(174,604,192,57),29,STAMP).rotation=-.065
	elif meta!="":
		_type("Edition",meta,Rect2(85,603,370,48),20,SOOT if art==Art.SHOUT else foil)
	queue_redraw()

func _type(tag:String,copy:String,r:Rect2,pt:int,ink:Color)->Label:
	while pt>12:
		var extent:=TYPE.get_multiline_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,-1,pt)
		if extent.x<r.size.x-3 and extent.y<r.size.y-3:break
		pt-=1
	var l:=Label.new()
	l.name=tag
	l.mouse_filter=MOUSE_FILTER_IGNORE
	l.text=copy
	l.add_theme_font_override("font",TYPE)
	l.add_theme_font_size_override("font_size",pt)
	l.add_theme_color_override("font_color",ink)
	l.add_theme_constant_override("outline_size",0)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.position=r.position
	l.size=r.size
	l.pivot_offset=r.size*.5
	add_child(l)
	return l

func _vertical(tag:String,copy:String,x:int,y:int,pt:int,space:int,ink:Color)->void:
	var text:="\n".join(copy.split(""))
	_type(tag,text,Rect2(x-40,y,80,mini(space,ceili(TYPE.get_height(pt)*copy.length()+6))),pt,ink)

func _box(x:float,y:float,w:float,h:float,c:Color)->void:
	draw_rect(Rect2(x,y,w,h),c)

func _rule(x:float,y:float,w:float,h:float,c:Color,width:=1.5)->void:
	draw_rect(Rect2(x,y,w,h),c,false,width,true)

func _shape(coords:Array,c:Color)->void:
	var points:=PackedVector2Array()
	for i in range(0,coords.size(),2):
		points.append(Vector2(coords[i],coords[i+1]))
	draw_colored_polygon(points,c)

func _disk(p:Vector2,r:float,c:Color)->void:
	draw_circle(p,r,c,true,-1,true)

func _draw()->void:
	if key=="":return
	rand.seed=edition_seed
	# Back board, curved fore-edge and cloth case.
	for j in range(13,0,-1):
		_box(-j*.85,j*.75,513+j*1.8,715+j*.75,Color("2013110c"))
	_box(0,8,518,713,dark)
	for j in range(10,0,-1):
		_box(5,j,501+j,708,stock.darkened(rand.randf_range(.02,.24)))
	_box(0,0,510,710,cloth)
	if art==Art.SHOUT:
		_box(32,360,477,349,stock)
		_box(63,575,412,3,dark)
	elif art not in [Art.THREAD,Art.NOIR]:
		_rule(46,16,448,677,Color(foil,.7),1.4)
		_rule(51,21,438,667,Color(foil,.48),1.0)
		draw_rect(image_rect.grow(4),foil,false,1.5,true)
		draw_line(Vector2(84,585),Vector2(456,585),Color(foil,.62),1.6,true)
	if plate!=null:
		var detail:=Plates.crop(plate,image_rect.size,plate.get_width()<plate.get_height(),key)
		draw_texture_rect_region(plate,image_rect,detail)
		draw_rect(image_rect,Color("e3ad6612"))
		draw_rect(image_rect,Color(dark,.5),false,2)
	if art==Art.THREAD:
		_box(344,51,85,384,Color("281a1388"))
		_box(341,48,85,384,stock)
		_rule(346,53,75,374,cloth,2.0)
		_box(269,65,55,335,Color(dark,.87))
		_box(42,592,392,69,Color(dark,.91))
	elif art==Art.NOIR:
		_box(32,image_rect.end.y-2,477,4,foil)
		_box(60,584,420,1,Color(foil,.67))
	_binding()
	# Paper fibre from the letter stock. Sample a different piece per title.
	var corner:=Vector2(rand.randf_range(0,.32),rand.randf_range(0,.23))
	var tex:=FIBRE.get_size()
	draw_texture_rect_region(FIBRE,Rect2(0,0,510,710),Rect2(corner*tex,(Vector2.ONE-corner)*tex),Color(1,1,1,.42))
	if sold_out:
		draw_set_transform(Vector2(270,632.5),-.065)
		_box(-100,-32,204,70,Color("180c0a50"))
		_box(-102,-35,204,70,CREAM)
		_rule(-96,-29,192,58,STAMP,2.5)
		_rule(-91,-24,182,48,Color(STAMP,.67),1.0)
		draw_set_transform(Vector2.ZERO,0)


func _binding()->void:
	# Cloth hinge and raised bands. The sewn fascicles open from the right.
	if art==Art.THREAD:
		_box(462,0,48,710,Color(dark,.35))
		for i in 6:
			var y:=48+i*122
			_disk(Vector2(469,y),6,dark)
			draw_line(Vector2(469,y),Vector2(510,y-2),stock,3,true)
			draw_line(Vector2(467,y),Vector2(474,y),stock,2,true)
			if i<5:draw_line(Vector2(469,y),Vector2(469,y+122),stock,3,true)
	else:
		_box(0,0,28,710,dark)
		_box(3,1,4,705,Color(CREAM,.16))
		_box(8,1,9,705,Color(CREAM,.07))
		_box(26,1,4,706,Color(SOOT,.42))
		_box(30,1,2,706,Color(CREAM,.36))
		if art not in [Art.SHOUT,Art.NOIR]:
			for y in [50,59,646,655]:
				_box(1,y+2,24,4,Color(SOOT,.6))
				_box(2,y,23,3,Color(foil,.73))
	_rule(1,1,508,708,Color(dark,.42),2)
	_box(2,2,505,2,Color(CREAM,.25))
	_box(505,2,3,704,Color(SOOT,.2))
	# Tiny exposed flecks stay on outer edges, not the illustration.
	for i in floori(age*21):
		var x:=rand.randf_range(2,477)
		var w:=rand.randf_range(3,24)
		var y:=710 if rand.randi()%2 else 0
		var h:=rand.randf_range(1,3)*(-1 if y>0 else 1)
		_shape([x,y,x+w*.28,y+h,x+w,y],Color(stock,.56))
	if age>.42:
		var n:=22*age
		_shape([510-n,710,510-n*.42,705,510,710-n,510,710],Color(stock,.74))
		_shape([510-n*.7,0,510,0,510,n*.45],Color(stock,.52))
