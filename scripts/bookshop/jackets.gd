extends Control
## Reuse the town's own volumes. Type and museum plates sit on the board
## between the cloth hinge and the visible page block.
const TYPE=preload("res://modules/restaurant/assets/fonts/noto_serif_sc.ttf")
const TOWN=preload("res://assets/authoring/sharing_0102/binding.png")
const STACK=preload("res://assets/authoring/sharing_0102/bookstack.png")
const BLUE=preload("res://assets/authoring/sharing_0102/parcel.png")
const COVERS=[TOWN,TOWN,STACK,BLUE,TOWN,BLUE]
const BOARDS:=[Rect2(40,26,258,290),Rect2(343,26,272,293),Rect2(37,345,231,303),
	Rect2(694,30,173,281),Rect2(343,26,272,293),Rect2(694,30,173,281)]
const TINT:=["f7f7ee","bca8ac","fffef3","97aaa9","aaab9e","779f83"]
const DYES:=["3b4e3b","853c2b","3d4163","324e68","783d28","27494f"]
const Plates=preload("res://scripts/bookshop/plates.gd")
const CREAM=Color("fff0ce")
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
var board:int
var plate:Texture2D
var top_title:=false
var image_rect:Rect2
var key:String
var art:int=Art.GARDEN
static func family_for(id:String)->int:
	if id=="040":return Art.COLUMN
	for family:int in FAMILIES:
		if id in FAMILIES[family].split(" "):return family
	return Art.GARDEN

static func binding_for(id:String)->int:
	if id=="090":return 1
	return (family_for(id)*3+id.hash())%BOARDS.size()

static func cloth_for(id:String,_title:String,wear:float)->Color:
	return Color(DYES[binding_for(id)]).lightened(.045*wear)

func set_type(book:Dictionary,en:bool,year:int,language:String,sold:bool)->void:
	var title:String=book.title
	var author:String=book.get("author_en",book.author) if en else book.author
	key=book.get("id",title)
	board=binding_for(key)
	art=family_for(key)
	var foil:=Color("f1d196")
	var parts:=title.split("（",false,1)
	var meta:=language
	if year>0:meta=str(year)+("    ·    "+language if language!="" else "")
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	plate=Plates.load_plate(key)
	tooltip_text=Plates.caption(key) if en else "克利夫兰艺术博物馆 · 开放馆藏"
	top_title=art not in [Art.PASTURE,Art.COLUMN,Art.SHOUT]
	pivot_offset=Vector2(510,355)
	match art:
		Art.WATER:scale=Vector2(.87,.88)
		Art.COLUMN:scale=Vector2(.92,1.06)
		Art.NOIR:scale=Vector2(.82,.91)
		Art.THREAD:scale=Vector2(1.08,.95)
		Art.PASTURE:scale=Vector2(1.12,.89)
		Art.ORBIT:scale=Vector2(.96,1.03)
		Art.SHOUT:scale=Vector2(.92,.92)
	var top:=42 if top_title else 359
	image_rect=Rect2(92,266 if top_title else 52,355,284)
	if art in [Art.COLUMN,Art.GARDEN,Art.ORBIT,Art.NOIR]:
		image_rect=Rect2(122,258 if top_title else 47,295,297)
	if art==Art.THREAD and not en and title.length()<=10 and author.length()<=12 and parts.size()==1:
		image_rect=Rect2(83,82,178,456)
		_vertical("CoverTitle",title,407,64,46,465,CREAM)
		_vertical("CoverAuthor",author,317,86,23,425,foil)
	else:
		var ink:=CREAM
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
		_type("CoverTitle",lines,Rect2(79,top,369,102 if subtitle else 137),52,ink)
		if subtitle:_type("Subtitle","（"+parts[1],Rect2(79,top+103,369,37),22,ink)
		_type("CoverAuthor",author,Rect2(79,top+145,369,47),25,foil)
	if sold:
		_type("SoldOut","SOLD OUT" if en else "已售罄",Rect2(167,563,192,47),29,CREAM)
	elif meta!="":
		_type("Edition",meta,Rect2(97,561,326,41),20,foil)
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
	l.add_theme_color_override("font_shadow_color",Color("3219089a"))
	l.add_theme_constant_override("shadow_offset_x",0)
	l.add_theme_constant_override("shadow_offset_y",1)
	l.add_theme_font_size_override("font_size",pt)
	l.add_theme_color_override("font_color",ink)
	l.add_theme_constant_override("outline_size",0)
	l.add_theme_constant_override("line_spacing",0)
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

func _draw()->void:
	if key.is_empty():return
	draw_texture_rect_region(COVERS[board],Rect2(0,0,510,710),BOARDS[board],Color(TINT[board]))
	if plate:
		var detail:=Plates.crop(plate,image_rect.size,plate.get_width()<plate.get_height(),key)
		draw_texture_rect_region(plate,image_rect,detail)
