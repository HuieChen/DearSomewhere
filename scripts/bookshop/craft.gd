extends Control
## One gesture commits one reversible, serializable layer. Use the same
## geometry for the two faces, the live preview and the export viewport.
signal edited
signal invalid(kind:String)
const TYPES=["灯塔","自行车","邮局","车站柠檬树","小浣熊","海鸥","金毛","小猪","银杏","干花","蕨类","树叶","几何","线条","墨迹","手绘","邮票","信封","邮戳","旧车票","空白","格纹","条纹","纯文字"]
const NAMES=["Lighthouse","Bicycle","Post office","Lemon tree","Raccoon","Seagull","Retriever","Pig","Ginkgo","Flowers","Fern","Leaf","Geometry","Lines","Ink","Doodle","Stamp","Envelope","Postmark","Ticket","Blank","Checks","Stripes","Type"]
const STOCK=["dbae72","fae8c3","e1d8c4","e6f1db99","f7d9ca","c8ddd5"]
const INKS=["89432e","34665b","64526b","3f3941"]
const ART=["045","099","077","039","073","R50"]
const BLOCKS=["flower","feather","building-lighthouse","mail"]
const Plates=preload("res://scripts/bookshop/plates.gd")
const Fibre=preload("res://scripts/ui/paper_fibre.gd")
const Cuts=preload("res://scripts/bookshop/engravings.gd")
const Type=preload("res://scripts/bookshop/editions.gd")
var prints:Dictionary={}
var block:=0
var hover:=Vector2(-99,-99)
var missed:=0.0
var english:=false
var design:Dictionary
var face:=0
var tool:=""
var ink:=1
var path:Array=[]
var before:Array=[]
var after:Array=[]
var freeze:=false
var typing:=false
var last_input:=-1000
const SUMMER:="bl-add-ms-46700:summer"
const WINTER:="bl-add-ms-46700:winter"

static func line_from(part:String,en:bool)->String:
	if part==SUMMER:return "in Memory of a Summer Day" if en else "纪念夏天的那一天"
	if part==WINTER:return "A Christmas Gift to a Dear Child" if en else "送给亲爱的孩子的圣诞礼物"
	return ""

func plate(id:String)->Texture2D:
	if id not in ART:return null
	if not prints.has(id):prints[id]=Plates.load_plate(id)
	return prints[id]

func mount_print(id:String)->void:
	if not plate(id):return
	var next:=design.duplicate(true)
	if next.get("plate","")==id:next.erase("plate")
	else:next.plate=id
	change(next)

func stock(n:int)->void:
	if n==int(design.paper):return
	var next:=design.duplicate(true)
	next.paper=n
	change(next)

func remove_imprint()->void:
	if not design.has("imprint"):return
	var next:=design.duplicate(true)
	next.erase("imprint")
	next.erase("inscription")
	change(next)

func write_words(words:String)->void:
	if words==design.words[face]:return
	typing=true
	var now:=Time.get_ticks_msec()
	var next:=design.duplicate(true)
	next.words[face]=words
	if now-last_input<650 and not before.is_empty() and after.is_empty():
		design=next
		queue_redraw()
		edited.emit()
	else:change(next)
	last_input=now
	typing=false

static func make(index:int)->Dictionary:
	return {"style":index,"paper":index%6,"hole":[],"thread":false,"faces":[[],[]],"words":["",""],"cut":0.0}

func cancel()->bool:
	if path.is_empty():return false
	path=[]
	queue_redraw()
	return true

func _ready()->void:
	mouse_exited.connect(func():
		hover=Vector2(-99,-99)
		queue_redraw())

func _gui_input(event:InputEvent)->void:
	if event is InputEventMouseMotion and not freeze:
		hover=event.position*180.0/size.x
		if tool!="":queue_redraw()
	if freeze or tool=="":return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		if event.canceled:
			cancel()
			return
		if event.pressed:
			if event.position.y*180.0/size.x>540-float(design.cut):return
			path=[pair(event.position)]
			queue_redraw()
		elif not path.is_empty():
			if Rect2(Vector2.ZERO,size).has_point(event.position) or (tool=="cut" and event.position.y>=0 and event.position.y<size.y):
				path.append(pair(event.position))
				apply()
			cancel()
	elif event is InputEventMouseMotion and not path.is_empty():
		var point:=pair(event.position)
		if path[-1]==point:return
		path.append(point)
		queue_redraw()

func pair(pos:Vector2)->Array:
	var p:=pos*180.0/size.x
	return [roundi(clampf(p.x,2,178)),roundi(clampf(p.y,2,538))]

func touch_mark(mark:Dictionary,at:Vector2)->bool:
	var points:Array=mark.points
	if points.is_empty():return false
	var prev:=Vector2(points[0][0],points[0][1])
	if mark.tool=="stamp":return prev.distance_to(at)<=27
	if prev.distance_to(at)<10:return true
	for q:Array in points:
		var end:=Vector2(q[0],q[1])
		if prev!=end and Geometry2D.get_closest_point_to_segment(at,prev,end).distance_to(at)<=10:return true
		prev=end
	return false

func apply()->void:
	var point:Array=path[-1]
	var next:=design.duplicate(true)
	if point[1]>540-float(next.cut) or (tool=="pen" and path.any(func(q):return q[1]>540-float(next.cut))):return
	match tool:
		"hole":
			if point[0]<18 or point[0]>162 or point[1]<18 or point[1]>512-next.cut:
				invalid.emit("craft.hole_error")
				return
			next.hole=point
			next.thread=false
		"thread":
			if next.hole.is_empty():
				invalid.emit("craft.no_hole")
				return
			if Vector2(next.hole[0],next.hole[1]).distance_to(Vector2(point[0],point[1]))>31:
				missed=1
				create_tween().tween_method(func(v:float):missed=v;queue_redraw(),1.0,0.0,.44)
				return
			next.thread=not next.thread
			if next.thread:next.cord=ink
		"cut":
			if absf(path[0][0]-point[0])<126 or point[1]<390 or point[1]>533 or point[1]>=540-next.cut or (not next.hole.is_empty() and next.hole[1]>point[1]-20):
				invalid.emit("craft.cut_error")
				return
			next.cut=540-point[1]
		"eraser":
			var found:=-1
			for i in range(next.faces[face].size()-1,-1,-1):
				if touch_mark(next.faces[face][i],Vector2(point[0],point[1])):
					found=i
					break
			if found<0:return
			next.faces[face].remove_at(found)
		"pen","stamp":
			if tool=="stamp":
				point=[clampi(point[0],25,155),clampi(point[1],25,515-int(next.cut))]
			next.faces[face].append({"tool":tool,"block":block,"ink":ink,"points":path.duplicate(true) if tool=="pen" else [point]})
		_:return
	change(next)

func change(next:Dictionary)->void:
	if not typing:last_input=-1000
	before.append(design)
	if before.size()>64:before.pop_front()
	design=next
	after.clear()
	queue_redraw()
	edited.emit()

func cycle_paper()->void:
	var next:=design.duplicate(true)
	next.paper=(int(next.paper)+1)%6
	change(next)

func undo(redo:=false)->void:
	last_input=-1000
	var source:=after if redo else before
	if source.is_empty():return
	var dest:=before if redo else after
	dest.append(design)
	design=source.pop_back()
	edited.emit()
	queue_redraw()

func line(points:Array,color:Color,width:=3.0)->void:
	var vertices:=PackedVector2Array()
	for v:Array in points:vertices.append(Vector2(v[0],v[1]))
	if vertices.size()>1:draw_polyline(vertices,color,width,true)
	if not vertices.is_empty():draw_circle(vertices[0],width*.5,color)

# Every layer uses paper coordinates, also when printing a high-resolution copy.
func lettering(copy:String,box:Rect2,pt:int,c:Color)->void:
	if copy.is_empty():return
	var face_font:=Type.FACE
	var flags:=TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
	var extent:=face_font.get_multiline_string_size(copy,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,pt,-1,flags)
	while pt>10 and (extent.y>box.size.y or extent.x>box.size.x+1):
		pt-=1
		extent=face_font.get_multiline_string_size(copy,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,pt,-1,flags)
	var base:=box.position+Vector2(0,face_font.get_ascent(pt)+(box.size.y-extent.y)*.5)
	draw_multiline_string(face_font,base,copy,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,pt,-1,c,flags)

func print_block(p:Vector2,index:int,c:Color)->void:
	draw_arc(p,22,-1.3,4.77,44,c,1.8,true)
	if index<0:
		# Preserve impressions made before the four new blocks were available.
		draw_line(p-Vector2(18,0),p+Vector2(18,0),c,4,true)
		return
	draw_arc(p,19,.5,5.22,40,Color(c,c.a*.76),1.1,true)
	draw_texture_rect(Cuts.icon(BLOCKS[index%4]),Rect2(p-Vector2(15,15),Vector2(30,30)),false,c)

func print_stroke(mark:Dictionary,h:float)->void:
	var color:=Color(INKS[int(mark.ink)])
	var points:Array=mark.points
	if points.is_empty():return
	if mark.tool=="stamp":
		var p:=Vector2(points[0][0],points[0][1])
		if p.y+22<=h:print_block(p,int(mark.get("block",-1)),color)
	else:
		var run:Array=[]
		for point:Array in points:
			if point[1]<h-1:run.append(point)
			elif not run.is_empty():
				line(run,color)
				run.clear()
		if not run.is_empty():line(run,color)

func _draw()->void:
	if design.is_empty():return
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*size.x/180.0)
	var idx:=int(design.style)
	var c:=Color(INKS[idx%4]).darkened(.20)
	var h:=540.0-float(design.cut)
	var leaf:=Rect2(0,0,180,h)
	if not freeze:
		for i in range(6,0,-1):
			draw_rect(Rect2(1+i*.55,i,180,h).grow(i*.6),Color("4831240e"))
	draw_rect(leaf,Color(STOCK[int(design.paper)]))
	Fibre.rect(self,leaf,Rect2(0,0,.49,h/540.0))
	draw_rect(Rect2(7,7,166,h-14),Color(c,.54),false,1.25)
	for p in [Vector2(13,13),Vector2(167,13),Vector2(13,h-13),Vector2(167,h-13)]:
		draw_circle(p,1.85,c,true,-1,true)
	if idx in [21,22]:
		for y in range(30,int(h)-9,20):draw_line(Vector2(9,y),Vector2(171,y),Color(c,.2),1)
		if idx==21:
			for x in range(30,170,20):draw_line(Vector2(x,8),Vector2(x,h-8),Color(c,.2),1)
	var credit:String=design.get("imprint","")
	var picture:=plate(design.get("plate","")) if face==0 else null
	if picture:
		var mount:=Rect2(16,49,148,124 if credit!="" else 173)
		draw_rect(mount.grow(3),Color("fff5de"))
		draw_texture_rect_region(picture,mount,Plates.crop(picture,mount.size,false,design.plate))
		draw_rect(mount.grow(3),Color(c,.55),false,.8)
	if credit in [SUMMER,WINTER]:
		if face==0:
			var original:=line_from(credit,true)
			var words:String=original if design.get("inscription")==original else line_from(credit,false)
			if words!=original and credit==WINTER:words="送给亲爱的孩子\n的圣诞礼物"
			lettering(words,Rect2(12,182 if picture else 55,156,76 if picture else 184),19 if words!=original else 20,c)
		else:
			lettering("Lewis Carroll\nAlice's Adventures\nUnder Ground",Rect2(12,70,156,90),17,c)
			lettering("1864\nBritish Library\nAdd MS 46700",Rect2(12,169,156,84),15,c)
	elif face==0 and not picture and idx<20:
		draw_arc(Vector2(90,135),54,0,TAU,60,c,1.6,true)
		var motif:String=preload("res://scripts/bookshop/print.gd").MARKS[idx]
		draw_texture_rect(Cuts.icon(motif),Rect2(54,99,72,72),false,c)
		lettering(NAMES[idx] if english else TYPES[idx],Rect2(12,201,156,43),18,c)
	elif idx==23 and not picture:
		lettering(("READ MORE" if face==0 else "TALK LESS") if english else ("多读书" if face==0 else "少说话"),Rect2(12,120,156,60),22,c)
	if not design.words[face].is_empty() or not credit.is_empty():
		draw_line(Vector2(51,265),Vector2(129,265),Color(c,.55),1.2)
		draw_circle(Vector2(90,265),3,c)
	lettering(design.words[face],Rect2(12,272,156,minf(125,h-291)),20,c)
	for mark:Dictionary in design.faces[face]:print_stroke(mark,h)
	if not freeze and hover.y>=0 and hover.y<h:
		if tool=="stamp":
			print_block(hover.clamp(Vector2(25,25),Vector2(155,h-25)),block,Color(Color(INKS[ink]),.42))
		elif tool=="hole" or tool=="eraser":
			draw_arc(hover,10,0,TAU,32,Color(c,.68),1.6,true)
		elif tool=="cut" and hover.y>=390:
			draw_dashed_line(Vector2(0,hover.y),Vector2(180,hover.y),c,1.5,6)
	if not path.is_empty() and tool=="pen":
		print_stroke({"tool":"pen","points":path,"ink":ink},h)
	if not design.hole.is_empty():
		var p:=Vector2(design.hole[0],design.hole[1])
		draw_circle(p,11.5,Color("b88545"),true,-1,true)
		draw_circle(p,9.5,Color("f5ce85"),true,-1,true)
		draw_circle(p,8,Color("604e3d"),true,-1,true)
		if not freeze and tool=="thread":
			draw_arc(p,15+missed*10,0,TAU,32,Color("a24e35"),1.8,true)
		if design.thread:
			var cord:=Color(INKS[int(design.get("cord",0))])
			var top:=Vector2(clampf(p.x+16,14,154),2)
			var loop:=PackedVector2Array([top-Vector2(11,0),p-Vector2(7,15),p+Vector2(-4,-3),p+Vector2(4,-3),p+Vector2(7,-16),top+Vector2(6,0)])
			draw_polyline(loop,cord.darkened(.17),6,true)
			draw_polyline(loop,cord.lightened(.24),2,true)
			draw_line(p+Vector2(-7,-13),p+Vector2(7,-15),cord,6,true)
