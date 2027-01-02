extends RefCounted
## Printed matter and binding furniture have the same geometry as their live controls.
const UI=preload("res://scripts/ui/paper_ui.gd")
const Cuts=preload("res://scripts/bookshop/engravings.gd")
const Fibre=preload("res://scripts/ui/paper_fibre.gd")
const STOCK=Color("fff2d5")
const INK=Color("323c37")
const RED=Color("a24f39")
const GREEN=Color("356355")
const PARCEL=preload("res://assets/authoring/sharing_0102/tray.png")
const Jacket=preload("res://scripts/bookshop/press_jacket.gd")
const MARKS=["building-lighthouse","bike","building-store","lemon","paw","feather","dog","pig","leaf","flower","plant","tree","geometry","wave-sine","droplet","scribble","ticket","mail","rubber-stamp","ticket"]
const ROWS={"Desk0":"search","Desk1":"books","Desk2":"bookmarks","Desk3":"writing","Desk4":"mail","My0":"library","My1":"notes","My2":"bookmark","My3":"notebook","My4":"history","My5":"book-2","CatVolume":"volume","ReadingList":"heart","Resume":"book","Press":"books","Classic":"building-bank","Picks":"quote","Zine":"file-text","All":"search","Blind":"gift","Mood":"dice","Catalogue":"search","Search":"search","Reset":"refresh","OpenSolmere":"book","ToIndex":"search","ToPress":"books","NewWork":"writing","Make":"scissors","SaveMessage":"mail","Stamp":"rubber-stamp","Genre":"stack","Keep":"archive","Preview":"eye","Export":"file-export","Bind":"book","Add101":"plus","Revisions":"history","ViewNotes":"notes","Marknote":"writing","Markunderline":"underline","Markquote":"quote","Markhighlight":"highlight","Spacing":"line-dashed","Simple":"typography","Reduce":"settings","Sea":"beach","Timer":"clock","Wish":"heart","Recommend":"quote","Finish":"check","Place":"bookmark-plus","Copy":"copy"}
const TOOLS={"paper":"stack","pen":"pencil","ink":"palette","stamp":"rubber-stamp","hole":"circle","thread":"link","cut":"scissors","eraser":"eraser"}

static func stock_leaf(parent:Control,box:Rect2)->TextureRect:
	var paper:=AtlasTexture.new()
	paper.atlas=preload("res://assets/authoring/campaign_mail_20261204/cutouts/thanks_sheet.png")
	paper.region=Rect2(215,46,650,824)
	paper.filter_clip=true
	var sheet:=UI.texture(parent,"",box)
	sheet.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	sheet.texture=paper
	sheet.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sheet.stretch_mode=TextureRect.STRETCH_SCALE
	sheet.mouse_filter=Control.MOUSE_FILTER_IGNORE
	grain(sheet,Rect2(Vector2.ZERO,box.size),.26)
	return sheet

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
		icon(b,"chevron-right",Rect2(417,13,20,20),Color("72503b9a"))
		b.text=b.text.trim_prefix("•  ").strip_edges()
		b.add_theme_font_size_override("font_size",20)

static func tab(b:Button,color:=STOCK)->void:
	var style:=UI.label_stock(color/UI.LABEL_FACE,Vector2.ZERO)
	b.add_theme_stylebox_override("normal",style)
	var active:=style.duplicate() as StyleBoxTexture
	active.modulate_color=style.modulate_color*Color(1.08,1.08,1.08)
	b.add_theme_stylebox_override("hover",active)
	b.add_theme_stylebox_override("pressed",active)
	b.add_theme_stylebox_override("focus",UI.ink_focus())
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(key,INK if color.get_luminance()>.47 else STOCK)

static func cover(parent:Control,n:int,title:String,author:String,back:String,en:bool)->void:
	var front:=Jacket.frame(n)
	var board:=Jacket.new()
	board.imprint(n,title,author,en,back)
	UI.place(board,parent,front)

static func sample(parent:Control,n:int,title:String,author:String,en:bool,scale:float)->void:
	var mini:=Control.new()
	mini.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(mini,parent,Rect2(parent.size*.5-Vector2(795,415)*scale,Vector2(1600,900)))
	mini.scale=Vector2.ONE*scale
	cover(mini,n,title,author,"",en)


# The same wrapped parcel as the town's outgoing box. Its note stays in
# place when the twine and the paper tape come off.
static func wrapper(parcel:Button,variant:int,step:int,credit:String,message:String,caption:String,en:bool,number:int)->void:
	var paper:=stock_leaf(parcel,Rect2(0,0,366,457))
	paper.self_modulate=Color(["ddb683","ceaa7e","efd49e"][variant])
	if step==0:
		var tied:=AtlasTexture.new()
		tied.atlas=PARCEL
		tied.region=Rect2(895,607,472,145)
		tied.filter_clip=true
		var gift:=UI.texture(parcel,"",Rect2(0,-5,366,116))
		gift.texture=tied
		gift.stretch_mode=TextureRect.STRETCH_SCALE
		gift.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stock_leaf(parcel,Rect2(28,102,310,243))
	if step<2:
		var tape:=UI.texture(parcel,"",Rect2(123,89,120,40))
		var strip:=AtlasTexture.new()
		strip.atlas=preload("res://modules/letter_office/desk_tape.png")
		strip.region=Rect2(188,94,119,50)
		tape.texture=strip
		tape.self_modulate=Color(1,1,1,.7)
		tape.stretch_mode=TextureRect.STRETCH_SCALE
		tape.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var tint:=Color(["89412b","355449","643329"][variant])
	var header:=print_on(parcel,credit,Rect2(45,134,187,36),18,tint,false)
	header.name="ResidentCredit"
	header.add_theme_constant_override("outline_size",0)
	print_on(parcel,("No. %d" if en else "第%d张")%number,Rect2(239,134,82,36),16,tint)
	var quote:=print_on(parcel,message,Rect2(47,171,274,159),16 if en else 21,INK,false)
	quote.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	quote.name="ShopNote"
	quote.add_theme_constant_override("line_spacing",1)
	var pt:=quote.get_theme_font_size("font_size")
	while quote.get_line_count()>quote.get_visible_line_count() and pt>14:
		pt-=1
		quote.add_theme_font_size_override("font_size",pt)
	print_on(parcel,caption,Rect2(20,368,326,51),20,INK)

static func edition_cover(host:Control,book:Dictionary,en:bool,year:int,language:String,sold:bool)->void:
	var jacket:=preload("res://scripts/bookshop/jackets.gd").new()
	jacket.mouse_filter=Control.MOUSE_FILTER_IGNORE
	jacket.name="EditionJacket"
	UI.place(jacket,host,Rect2(540,60,510,710))
	jacket.set_type(book,en,year,language,sold)

