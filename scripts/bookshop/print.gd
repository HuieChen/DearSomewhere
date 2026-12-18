extends RefCounted
## Printed matter and binding furniture have the same geometry as their live controls.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Cuts=preload("res://scripts/bookshop/engravings.gd")
const Fibre=preload("res://scripts/ui/paper_fibre.gd")
const STOCK=Color("fff2d5")
const INK=Color("323c37")
const RED=Color("a24f39")
const GREEN=Color("356355")
# Muted cloth colours shared by each spine, proof, catalogue and jacket.
const PALETTE=["59624d","7d5747","51666b","79623f","615657",
	"465953","676342","815952","505e66","675344"]
const PRESS_PAPER=Color("faf1db")
const PRESS_INK=Color("3d362d")
const MOTIFS=["pig","paw","feather","bread","chess-knight","building-bank","lemon","mail-opened","map","coffee"]
const MARKS=["building-lighthouse","bike","building-store","lemon","paw","feather","dog","pig","leaf","flower","plant","tree","geometry","wave-sine","droplet","scribble","ticket","mail","rubber-stamp","ticket"]
const ROWS={"Desk0":"search","Desk1":"books","Desk2":"bookmarks","Desk3":"writing","Desk4":"mail","My0":"library","My1":"notes","My2":"bookmark","My3":"notebook","My4":"history","My5":"book-2","CatVolume":"volume","ReadingList":"heart","Resume":"book","Press":"books","Classic":"building-bank","Picks":"quote","Zine":"file-text","All":"search","Blind":"gift","Mood":"dice","Catalogue":"search","Search":"search","Reset":"refresh","OpenSolmere":"book","ToIndex":"search","ToPress":"books","NewWork":"writing","Make":"scissors","SaveMessage":"mail","Stamp":"rubber-stamp","Genre":"stack","Keep":"archive","Preview":"eye","Export":"file-export","Bind":"book","Add101":"plus","Revisions":"history","ViewNotes":"notes","Marknote":"writing","Markunderline":"underline","Markquote":"quote","Markhighlight":"highlight","Spacing":"line-dashed","Simple":"typography","Reduce":"settings","Sea":"beach","Timer":"clock","Wish":"heart","Recommend":"quote","Finish":"check","Place":"bookmark-plus","Copy":"copy"}
const TOOLS={"paper":"stack","pen":"pencil","ink":"palette","stamp":"rubber-stamp","hole":"circle","thread":"link","cut":"scissors","eraser":"eraser"}

static func card(parent:Control,r:Rect2,c:Color,radius:=3,depth:=0)->Panel:
	var sheet:=Panel.new()
	var style:=StyleBoxFlat.new()
	style.bg_color=c
	style.set_corner_radius_all(radius)
	if depth:
		style.shadow_color=Color("23190f3a")
		style.shadow_size=depth
		style.shadow_offset=Vector2(1,depth)
	sheet.add_theme_stylebox_override("panel",style)
	sheet.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(sheet,parent,r)
	return sheet

static func print_on(parent:Control,text:String,r:Rect2,sz:int,c:Color,center:=true)->Label:
	var l:=UI.label(parent,text,r,sz,c)
	l.clip_text=true
	l.size=r.size
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	if center:l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	return l

static func grain(parent:Control,r:Rect2,strength:=.35)->void:
	var relief:=UI.texture(parent,"",r)
	relief.texture=Fibre.MASK
	relief.stretch_mode=TextureRect.STRETCH_SCALE
	relief.modulate.a=strength

static func icon(parent:Control,id:String,rect:Rect2,color:Color)->void:
	var mark:=UI.texture(parent,"",rect)
	mark.texture=Cuts.icon(id)
	mark.modulate=color
	mark.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

static func spine(parent:Button,n:int,title:String)->void:
	var c:=Color(PALETTE[n])
	var label_paper:=PRESS_PAPER.lerp(c,.14)
	var line:=Color(PRESS_PAPER,.56)
	card(parent,Rect2(0,1,449,57),c,5,2)
	card(parent,Rect2(4,4,440,2),Color("fff8db32"))
	card(parent,Rect2(4,53,440,2),Color("24190f33"))
	for x:int in [47,399]:card(parent,Rect2(x,3,1,52),line,0)
	card(parent,Rect2(55,8,337,42),label_paper,1)
	grain(parent,Rect2(1,2,447,54),.63)
	icon(parent,MOTIFS[n],Rect2(10,15,27,27),PRESS_PAPER)
	print_on(parent,"%02d"%(n+1),Rect2(400,1,47,55),18,PRESS_PAPER)
	var nameplate:=print_on(parent,title,Rect2(58,8,331,42),19,PRESS_INK)
	nameplate.name="SpineTitle"
	var face:=nameplate.get_theme_font("font")
	var pt:=19
	while pt>14 and face.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>329:pt-=1
	nameplate.add_theme_font_size_override("font_size",pt)
	nameplate.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

static func dress_row(b:Button,id:String)->void:
	var motif:String=ROWS.get(id,"")
	if id.begins_with("Design"):
		var index:=int(id.trim_prefix("Design"))
		if index<20:motif=MARKS[index]
	if id.begins_with("Group"):motif="bookmark" if b.text.begins_with("•") else "book"
	if motif!="":
		var normal:=StyleBoxFlat.new()
		normal.bg_color=Color.TRANSPARENT
		normal.content_margin_left=48
		b.add_theme_stylebox_override("normal",normal)
		var hover:=normal.duplicate() as StyleBoxFlat
		hover.bg_color=Color("ac704819")
		b.add_theme_stylebox_override("hover",hover)
		b.add_theme_stylebox_override("pressed",hover)
		icon(b,motif,Rect2(5,9,28,28),RED)
		card(b,Rect2(2,46,445,1),Color("8e593c41"))
		icon(b,"chevron-right",Rect2(417,13,20,20),Color("72503b9a"))
		b.text=b.text.trim_prefix("•  ").strip_edges()
		b.add_theme_font_size_override("font_size",20)

static func tab(b:Button,color:=STOCK)->void:
	var style:=StyleBoxFlat.new()
	style.bg_color=color
	style.set_corner_radius_all(5)
	style.corner_radius_top_left=2
	style.shadow_color=Color("26180942")
	style.shadow_size=3
	style.shadow_offset=Vector2(1,3)
	style.border_width_bottom=3
	style.border_color=color.darkened(.18)
	b.add_theme_stylebox_override("normal",style)
	var active:=style.duplicate() as StyleBoxFlat
	active.bg_color=color.lightened(.16)
	b.add_theme_stylebox_override("hover",active)
	b.add_theme_stylebox_override("pressed",active)
	b.add_theme_stylebox_override("focus",UI.ink_focus())
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(key,INK if color.get_luminance()>.47 else STOCK)

static func cover(parent:Control,n:int,title:String,author:String,back:String,en:bool)->void:
	var size:=Vector2(510,710)
	var front:=Rect2(Vector2(540,60),size)
	var c:=Color(PALETTE[n])
	card(parent,front.grow(3),c.darkened(.24),8,14)
	for j in 4:card(parent,Rect2(546-j,66-j,510,703),Color("f9dea7").darkened(.04*j),5)
	var board:=card(parent,front,c,5,2)
	card(board,Rect2(21,0,6,710),Color("160e0b30"))
	card(board,Rect2(28,0,2,710),Color("ffeece53"))
	card(board,Rect2(51,81,430,2),Color(PRESS_PAPER,.58))
	print_on(board,"SOLMERE PRESS" if en else "小镇出版社",Rect2(53,22,322,53),17,PRESS_PAPER,false)
	print_on(board,("No. %02d" if en else "第 %02d 册")%(n+1),Rect2(390,22,95,53),19,PRESS_PAPER)
	if back!="":
		print_on(board,back,Rect2(74,165,392,348),25,PRESS_PAPER,false)
		icon(board,MOTIFS[n],Rect2(222,560,88,88),PRESS_PAPER)
	elif n==5:
		print_on(board,title,Rect2(44,89,445,65),30 if en else 40,PRESS_PAPER)
		print_on(board,author,Rect2(55,153,424,43),21,PRESS_PAPER).name="CoverAuthor"
		var photo:=AtlasTexture.new()
		photo.atlas=preload("res://assets/bookshop/rodin_1979_138.jpg")
		photo.region=Rect2(12,48,576,558)
		var plate:=UI.texture(board,"",Rect2(66,208,402,390))
		plate.texture=photo
		plate.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
		var ink:=ShaderMaterial.new()
		ink.shader=preload("res://scripts/bookshop/plate.gdshader")
		plate.material=ink
		print_on(board,"An intellectual bestseller" if en else "知识界畅销读物",Rect2(55,618,321,51),19,PRESS_PAPER,false)
		print_on(board,"Copies sold: 3" if en else "销量：3",Rect2(352,618,130,51),17,PRESS_PAPER)
	else:
		var plates=preload("res://scripts/bookshop/plates.gd")
		var original:Texture2D=plates.load_plate("S%02d"%(n+1))
		print_on(board,title,Rect2(58,93,420,167),30 if en else (35 if title.length()>17 else 39),PRESS_PAPER)
		var picture:=AtlasTexture.new()
		picture.atlas=original
		picture.region=plates.crop(original,Vector2(420,314),original.get_width()<original.get_height(),"S%02d"%(n+1))
		card(board,Rect2(54,271,426,320),PRESS_PAPER)
		var print_art:=UI.texture(board,"",Rect2(57,274,420,314))
		print_art.texture=picture
		print_art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		print_on(board,"SOLMERE PRESS" if en else "小镇印本",Rect2(63,600,406,60),18,PRESS_PAPER)
	card(board,Rect2(51,677,430,1),Color(PRESS_PAPER,.5))
	grain(board,Rect2(Vector2.ZERO,size),.72)


# The string sits above the loose reading slip. It can disappear independently
# of both the folded wrapper and the strip that seals its top flap.
static func crease(parent:Control,points:Array,c:Color)->void:
	var fold:=Polygon2D.new()
	fold.polygon=PackedVector2Array(points)
	fold.color=c
	fold.antialiased=true
	parent.add_child(fold)

static func strand(parent:Control,coords:Array,dye:Color,weight:float)->void:
	for part in 3:
		var line:=Line2D.new()
		line.points=PackedVector2Array(coords)
		line.position=[Vector2(1,3),Vector2.ZERO,Vector2(-.5,-1.15)][part]
		line.width=[weight+1.0,weight,weight*.27][part]
		line.antialiased=true
		line.joint_mode=Line2D.LINE_JOINT_ROUND
		line.begin_cap_mode=Line2D.LINE_CAP_ROUND
		line.end_cap_mode=Line2D.LINE_CAP_ROUND
		line.default_color=[Color("482c1840"),dye,dye.lightened(.36)][part]
		parent.add_child(line)

static func tie(parent:Control,x:int,y:int,tint:Color,variant:int)->void:
	strand(parent,[Vector2(0,y+3),Vector2(x,y),Vector2(220,y-1),Vector2(366,y-5)],tint,6)
	strand(parent,[Vector2(x-3,0),Vector2(x,y),Vector2(x+2,457)],tint,6)
	var knot:=Control.new()
	knot.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(knot,parent,Rect2(x,y,0,0))
	knot.rotation=[-.24,.18,-.1][variant]
	knot.scale=Vector2([1.0,.86,1.08][variant],1)
	strand(knot,[Vector2(-1,2),Vector2(-12,16),Vector2(-18,38),Vector2(-34,54)],tint,5)
	strand(knot,[Vector2(1,1),Vector2(17,17),Vector2(20,41),Vector2(29,62)],tint,5)
	strand(knot,[Vector2(0,0),Vector2(-12,-16),Vector2(-27,-29),Vector2(-38,-31),Vector2(-45,-29),Vector2(-48,-20),Vector2(-44,-12),Vector2(-31,-6),Vector2(-14,-5),Vector2(1,1)],tint,5)
	strand(knot,[Vector2(0,0),Vector2(18,-15),Vector2(39,-24),Vector2(50,-23),Vector2(55,-16),Vector2(52,-8),Vector2(41,-2),Vector2(29,0),Vector2(9,0),Vector2(-2,-2)],tint,5)
	strand(knot,[Vector2(-5,-6),Vector2(1,6)],tint.darkened(.12),11)

static func wrapper(parcel:Button,variant:int,step:int,credit:String,message:String,caption:String,en:bool,number:int)->void:
	var paper:=Color(["dbad73","c99868","eac38a"][variant])
	var tint:=Color(["994830","446458","885735"][variant])
	var left:bool=variant!=1
	card(parcel,Rect2(-3,-1,371,464),paper.darkened(.33),5,12)
	card(parcel,Rect2(0,0,366,457),paper,3)
	card(parcel,Rect2(3,4,6,448),Color("ffe6a645"))
	card(parcel,Rect2(352,4,12,447),Color("74452228"))
	crease(parcel,[Vector2(0,1),Vector2(71,68),Vector2(298,68),Vector2(366,1)],paper.darkened(.12))
	crease(parcel,[Vector2(0,0),Vector2(70,63),Vector2(297,64),Vector2(366,0)],paper.lightened(.12))
	crease(parcel,[Vector2(0,457),Vector2(62,403),Vector2(310,403),Vector2(366,457)],paper.darkened(.09))
	crease(parcel,[Vector2(0,457),Vector2(65,406),Vector2(309,406),Vector2(366,457)],paper.lightened(.06))
	grain(parcel,Rect2(0,0,366,457),.49)
	if step<2:
		var tape:=card(parcel,Rect2([156,182,147][variant],24,63,82),Color("ffefb990"),1)
		tape.rotation=[.085,-.12,.035][variant]
		card(tape,Rect2(2,0,2,82),Color("fff3d777"))
	var tag:=card(parcel,Rect2(16,67,334,282),Color(["fff4d9","f3efda","fff0ce"][variant]),1,3)
	tag.pivot_offset=Vector2(167,141)
	tag.rotation=[-.052,.035,-.018][variant]
	grain(tag,Rect2(0,0,334,282),.24)
	var x:=41 if left else 12
	var header:=print_on(tag,credit,Rect2(x,13,200,36),18,tint,false)
	header.name="ResidentCredit"
	header.add_theme_constant_override("outline_size",0)
	print_on(tag,("No. %d" if en else "第%d张")%number,Rect2(x+203,12,68,36),16,tint)
	card(tag,Rect2(x,52,270,1),Color(tint,.55))
	var quote:=print_on(tag,message,Rect2(x-2,57,282,158),16 if en else 21,INK,false)
	quote.name="ShopNote"
	quote.add_theme_constant_override("line_spacing",1)
	if step==0:tie(parcel,41 if left else 325,328,tint,variant)
	print_on(parcel,caption,Rect2(86 if left else 10,351,268,51),21,INK)


static func edition_cover(host:Control,book:Dictionary,en:bool,year:int,language:String,sold:bool)->void:
	var jacket:=preload("res://scripts/bookshop/jackets.gd").new()
	jacket.mouse_filter=Control.MOUSE_FILTER_IGNORE
	jacket.name="EditionJacket"
	UI.place(jacket,host,Rect2(540,60,510,710))
	jacket.set_type(book,en,year,language,sold)

