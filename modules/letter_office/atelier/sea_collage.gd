extends Control
## A letter unrolls under a moving paper lip. All ink stays on the same sheet.
const Stock=preload("../desk_view.gd")
const Coast=preload("tide.gd")
const Folio=preload("folio.gd")
const Post=preload("postage.gd")
const UI=preload("res://scripts/ui/paper_ui.gd")
const Hand=preload("res://assets/fonts/Caveat.ttf")
const Pen=preload("res://assets/fonts/handwriting/LXGWWenKaiTC-Regular.ttf")
const Bold=preload("res://assets/fonts/LilitaOne.ttf")
const Type=preload("res://assets/fonts/SolmereSans.ttf")
const PAPER:=Vector2(850,622)
# Same resting corners whether the sheet is unrolled or taken from the shelf.
const READ_SCALE:=1.07
const READ_CENTER:=Vector2(720,357)
const INK:=Color("25474a")
const CREAM:=Color("fffae8")
# IDs point at the same open access prints and perforated stamps as the folio.
# Print, stamp, ink, backing, emphasis, print on right.
const EDITIONS:=[
	["cma_157334","post_226","275762","c97957",1,false],
	["cma_522626","aic_76033","354767","ce8944",2,true],
	["aic_59927","aic_121377","236263","c26348",1,false],
	["cma_172755","aic_20534","a74f46","77a58f",3,true],
	["cma_681922","aic_20545","306572","e89b66",1,true],
	["cma_114751","post_2","6c4b3b","c29751",1,false],
	["cma_112650","aic_81539","54546a","cb8f80",1,true],
	["cma_150043","aic_16571","98482f","cca052",2,false],
	["aic_25825","aic_102142","714357","c98855",1,false],
	["cma_130457","aic_87088","3a624c","da936d",1,true],
	["aic_16568","aic_16568","476456","c77f8d",0,false],
	["cma_157333","aic_59927","34565b","ce794b",1,true]]
# Each back strip and line break follows the particular letter.
const STRIPS:=["cma_517624","cma_152809","aic_8496","cma_122875",
	"cma_517624","cma_106526","aic_18642","cma_132853",
	"cma_517624","cma_127079","cma_114509","cma_152809"]
# Centre lines for cuts that read together on a single row, in reading order.
const GROUPS:={
	1:[[151,200],[308,202],[171,306],[345,319],[233,429]],
	3:[[152,158],[259,241],[154,329],[326,329],[216,437]],
	6:[[147,173],[231,257],[321,333],[155,405],[297,476]],
	8:[[552,177],[652,263],[530,350],[696,350],[632,449]],
	10:[[612,188],[521,273],[690,279],[580,400],[723,406]]}
const TRANSLATIONS:=[
	"我总是在一个地方成为家之前，就先离开了。",
	"今天，我给自己留了一盏灯。",
	"最后一班渡船，特意多等了一分钟。",
	"我在学着，轻声说不。",
	"有些日子，有海就够了。",
	"爸爸把我的画藏在他的工作服里。",
	"我想念那个还不知情的自己。",
	"清晨六点，面包店的人都认识我。",
	"我的旧收音机，还是能找到一首歌。",
	"我们就那么坐着，什么也没去解决。",
	"花园有它自己的时节。我也可以慢慢来。",
	"我给明天留了一个座位。"]

var data:Dictionary
var en:=false
var page:=Control.new()
var lip:Node2D
var scraps:Array[Button]=[]
var clippings:Array[String]=[]

# The bottle is being raised. Prepare the print roll and the postage
# while it moves, without marking the letter read or retaining a scene.
static var raising:Dictionary={}

static func prime(id:int)->void:
	var key:String=EDITIONS[id][1]
	if Post.cache.has(key) or raising.has(key) or not Post.stock.has(key):return
	var job:=Folio.PrintJob.new()
	job.id=key
	job.done=stamp_ready
	raising[key]=job
	job.task=WorkerThreadPool.add_task(job.run.bind(open_roll.bind(key,Post.stock[key].duplicate())))

static func open_roll(key:String,info:Dictionary)->Image:
	Post.print_roll()
	return Post.stamp_pixels(key,info)

static func stamp_ready(job:Folio.PrintJob)->void:
	raising.erase(job.id)
	if job.pixels and not Post.cache.has(job.id):
		Post.cache[job.id]=ImageTexture.create_from_image(job.pixels)

func prepare(id:int,english:bool,rolled:=true)->void:
	name="SeaLetter"
	en=english
	data=Coast.Letters.sea_letters[id]
	mouse_filter=MOUSE_FILTER_IGNORE
	page.size=PAPER
	page.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(page)
	var edition:Array=EDITIONS[id]
	print_texture(edition[0])
	print_texture(STRIPS[id])
	Post.texture(edition[1])
	page.draw.connect(paint.bind(id))
	build_words(id)
	if rolled:
		# A sibling of the clip so the curved edge can cover the paper cut.
		lip=Node2D.new()
		get_parent().add_child(lip)
		lip.name="RolledEdge"
		lip.draw.connect(func():Coast.Art.scroll(lip,0,0,38))
		expose(0)
	else:
		size=PAPER

func expose(f:float)->void:
	visible=f>0
	clip_contents=f<1
	lip.visible=f>0 and f<1
	var arrive:=smoothstep(0,.83,f)
	var width:=lerpf(325.0,PAPER.x*READ_SCALE,arrive)
	scale=Vector2.ONE*(width/PAPER.x)
	size=Vector2(PAPER.x,PAPER.y*f)
	# The rolled edge follows a single downward path while the head rises.
	# Interpolating the head alone made the paper roll away from the hand.
	var center_x:=lerpf(1032.5,720.0,arrive)
	var bottom:=READ_CENTER.y+PAPER.y*READ_SCALE*.5
	# The roll follows the 340-unit pull. Only the last part settles into reading position.
	lip.position=Vector2(center_x-width*.5,338+340*f+(bottom-678)*smoothstep(.78,1,f))
	position=lip.position-Vector2(0,size.y*scale.y)
	lip.scale=Vector2(width/325.0,sqrt(1-f))

# Stable, fine paper fibres at cut edges. Geometry is drawn once per opening.
static func torn(r:Rect2,seed_id:int)->PackedVector2Array:
	var edge:=PackedVector2Array()
	var corners:=[r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_id
	for side in 4:
		var start:Vector2=corners[side]
		var delta:Vector2=corners[(side+1)%4]-start
		var n:=ceili(delta.length()/6.0)
		var normal:=delta.orthogonal().normalized()
		for i in n:
			edge.append(start+delta*float(i)/n+normal*rng.randf_range(-1.6,1.6))
	return edge

static var prints:Dictionary={}

static func print_texture(key:String)->Texture2D:
	if prints.has(key):return prints[key]
	var item:Dictionary=Folio.library[key]
	var im:=Image.new()
	var bytes:=Post.bytes(item)
	var error:=im.load_webp_from_buffer(bytes) if item.has("offset") else im.load_jpg_from_buffer(bytes)
	if error!=OK:return null
	if prints.size()>=6:prints.erase(prints.keys()[0])
	prints[key]=ImageTexture.create_from_image(im)
	return prints[key]

static func paste(c:Control,key:String,r:Rect2,tint:=Color.WHITE)->void:
	var tex:=print_texture(key)
	if not tex:return
	var crop:=r.size*minf(tex.get_width()/r.size.x,tex.get_height()/r.size.y)
	c.draw_texture_rect_region(tex,r,Rect2((tex.get_size()-crop)*.5,crop),tint)

func paint(id:int)->void:
	var r:=Rect2(Vector2.ZERO,PAPER)
	page.draw_texture_rect_region(Stock.STOCK,Rect2(Vector2(-5,9),PAPER),Stock.STOCK_REGION,Color("19445066"))
	Stock.sheet(page,r)
	var edition:Array=EDITIONS[id]
	var right:bool=edition[5]
	var ink:=Color(edition[2])
	var spice:=Color(edition[3])
	var x:=620.0 if right else 230.0
	var dir:float=-1.0 if right else 1.0
	var header:=("Sea mail" if en else "海上来信")+"   /   %02d"%(id+1)
	page.draw_string(UI.ACTION_FONT,Vector2(54,63),header,HORIZONTAL_ALIGNMENT_LEFT,-1,24,INK)
	page.draw_dashed_line(Vector2(54,83),Vector2(786,83),Color("9668496b"),1.6,6)
	# Torn colour stock and a strip of actual manuscript underneath the print.
	page.draw_set_transform(Vector2(x,321),dir*.052)
	page.draw_colored_polygon(torn(Rect2(-176,-181,353,366),id),spice.lightened(.22))
	page.draw_set_transform(Vector2(x+dir*4,425),dir*.115)
	page.draw_colored_polygon(torn(Rect2(-192,-56,394,124),id+39),CREAM)
	paste(page,STRIPS[id],Rect2(-188,-52,386,116),Color("fff5db"))
	page.draw_set_transform(Vector2(x-dir*5,293),-dir*(.053+.011*(id%3)))
	var print_box:=Rect2(-162,-163,324,326)
	if id in [2,4,7,9,10]:print_box=Rect2(-173,-142,346,278)
	page.draw_rect(Rect2(print_box.position+Vector2(2,6),print_box.size),Color("6c402c47"))
	page.draw_rect(print_box,CREAM)
	paste(page,edition[0],print_box.grow(-10))
	page.draw_set_transform(Vector2(x-dir*22,293+print_box.position.y),dir*.11)
	page.draw_colored_polygon(torn(Rect2(-63,-14,126,29),3+id),Color("e5cb8cba"))
	# The postmark crosses the perforations and the sheet.
	page.draw_set_transform(Vector2(752,68),.105)
	Post.paint(page,Rect2(-45,-50,90,100),edition[1])
	var seal:=Color(ink,.67)
	page.draw_set_transform(Vector2(690,62),-.21)
	page.draw_arc(Vector2.ZERO,38,0,TAU,64,seal,2.1,true)
	page.draw_arc(Vector2.ZERO,33,0,TAU,64,seal,1.1,true)
	page.draw_string(Type,Vector2(-33,5),"SOLMERE",HORIZONTAL_ALIGNMENT_CENTER,66,13,seal)
	for j in 3:
		var wave:=PackedVector2Array()
		for k in 54:wave.append(Vector2(35+k*1.6,-9+9*j+sin(k*.20)*3))
		page.draw_polyline(wave,seal,1.9,true)
	page.draw_set_transform(Vector2.ZERO)
	page.draw_line(Vector2(54,532),Vector2(796,532),Color("9b775a78"),1.5)
	var caption:String=TRANSLATIONS[id]
	if en:
		var words:=PackedStringArray()
		for part in data.fragment_list:words.append(part.word)
		caption=" ".join(words).to_lower()
		caption=caption.left(1).to_upper()+caption.substr(1).replace(" i "," I ")+"."
		if id==10:caption=caption.replace("time so can i.","time. So can I.")
	page.draw_string(Hand if en else Pen,Vector2(43,583),caption,HORIZONTAL_ALIGNMENT_CENTER,764,32 if en else 27,Color("533f32"))

func build_words(id:int)->void:
	var edition:Array=EDITIONS[id]
	var ink:=Color(edition[2])
	var spice:=Color(edition[3])
	var right:bool=edition[5]
	var bits:Array=data.fragment_list
	var center:=235.0 if right else 615.0
	var spacing:=minf(85.0,338.0/(bits.size()-1))
	var top:=321.0-spacing*(bits.size()-1)*.5
	for i in bits.size():
		var text:String=bits[i].word
		var hit:bool=i==int(edition[4])
		var script:bool=(i==bits.size()-1 or text=="before") and not hit
		var font:Font=Bold if hit else (Hand if script else (Type if i%2==0 else UI.ACTION_FONT))
		var point:=51 if hit else (48 if script else (35 if i%2==0 else 34))
		var max_width:=325.0 if hit else 311.0
		if id==1 and i==2:max_width=196
		if id==10 and i==2:max_width=131
		while font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x>max_width:point-=1
		var w:=ceilf(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,point).x)+35
		var h:=60.0 if hit else (58.0 if script else 49.0)
		var shift:float=[-42,24,-12,32,-30,38][i]
		shift=clampf(shift,-182+w*.5,182-w*.5)
		var pos:=Vector2(center+shift,top+spacing*i)
		if GROUPS.has(id) and GROUPS[id].size()==bits.size():
			var xy:Array=GROUPS[id][i]
			pos=Vector2(xy[0],xy[1])
		var tilt:float=([-3,2,-4,1,-2,3][i] if id%2==0 else [1,-3,3,-2,1,-4][i])
		var fill:=ink if hit else (spice.lightened(.48) if i%3==0 and not script else CREAM)
		var pen:=CREAM if hit else (ink if script else Color("353432"))
		if script and id in [1,3,4,8,9]:
			fill=Color.TRANSPARENT
		var piece:=Button.new()
		piece.flat=true
		piece.pivot_offset=Vector2(w,h)*.5
		piece.size=piece.pivot_offset*2
		piece.position=pos-piece.pivot_offset
		piece.rotation_degrees=tilt
		piece.mouse_filter=MOUSE_FILTER_IGNORE
		piece.focus_mode=FOCUS_NONE
		for style in ["normal","focus","hover","pressed","hover_pressed"]:piece.add_theme_stylebox_override(style,StyleBoxEmpty.new())
		page.add_child(piece)
		piece.draw.connect(draw_word.bind(piece,text,font,point,fill,pen,i+id))
		for word:String in data.shareable_fragments:
			if word in text.split(" ") and not word in clippings:
				piece.name="SeaScrap"+str(data.shareable_fragments.find(word))
				clippings.append(word)
				scraps.append(piece)
				break

func draw_word(b:Button,text:String,font:Font,pt:int,fill:Color,pen:Color,index:int)->void:
	var raised:=b.is_hovered() or b.has_focus()
	var r:=Rect2(Vector2(0,-4 if raised else 0),b.size)
	if fill.a>0:
		b.draw_rect(Rect2(Vector2(1,3),r.size),Color("603f2c37"))
		b.draw_colored_polygon(torn(r,index),fill)
	else:
		var y:=r.end.y-1
		var stroke:=PackedVector2Array()
		for j in 17:
			stroke.append(Vector2(12+(r.size.x-23)*j/16.0,y-3*sin(j*.19)))
		b.draw_polyline(stroke,Color(pen,.58),2.5,true)
	var baseline:=r.get_center().y+(font.get_ascent(pt)-font.get_descent(pt))*.5
	b.draw_string(font,Vector2(0,baseline),text,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,pt,pen)

func enable_scraps(take:Callable,allowed:String)->void:
	for i in scraps.size():
		if allowed not in ["*",clippings[i]]:continue
		var b:=scraps[i]
		b.mouse_filter=MOUSE_FILTER_STOP
		b.focus_mode=FOCUS_ALL
		b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		b.tooltip_text=("Keep “%s” and write back" if en else "留下「%s」并回信")%clippings[i]
		b.accessibility_name=b.tooltip_text
		b.pressed.connect(take.bind(data.letter_id,clippings[i]))
